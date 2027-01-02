class_name Panels
extends Control
## What is printed round the picture: his portrait, both purses, the number generator, his clock,
## the receipt that prints while you watch, and the report.

signal let_in
signal walk_it
signal next_pressed
signal speed_chosen(n: int)

const CHIP := 40.0
const MINI := Vector2(58, 36)
const COLUMN := Rect2(5, 236, 238, 178)      # what's known about him, under his face
const PURSE := 98.0               # as far down it as his money goes. The ten men have the rest
const Clock := preload("res://scripts/view/life_clock.gd")
const Gen := preload("res://scripts/view/generator.gd")
const Slip := preload("res://scripts/view/payslip.gd")
const PLAY := Rect2(1000, 598, 256, 96)         # the button that opens the door
const SLIP := Rect2(872, 110, 388, 592)         # the report

var game: Node
var gen := Gen.new()              # the shop
var play_btn: Ticket
var walk_btn: Ticket              # have a go at your own floor
var clock := Clock.new()
var men := TenMen.new()
var _men_strip := Control.new()   # only as long as the paper they're printed on
var payslip := Slip.new()
var next_btn: Ticket
var speed_btns: Array[Ticket] = []
var portrait := Portrait.new()
var used := {}                    # move or power-up -> flash
var _shown_coins := 0.0
var _shown_money := 0.0
var _hit := 0.0                   # his total jumps when he loses coins
var _tip := ""                    # the power-up under the mouse
var _tip_at := Vector2.ZERO
var _notice_floor := -1
var _notice_run: RunState
var _notice_t := 0.0
var _notice_heard := false
var _news := ""
var _news_in := 0.0
var _roll := 0.0                  # how much of the receipt has printed
var _chips: Array[Rect2] = []     # the small notes up there you can lean on, for a controller
var _last_taken := 0              # the number you last took, and the room you last put something in
var _last_slot := Vector2i(0, 0)

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_to_group("pad")
	portrait.position = Vector2(26, 12)
	add_child(portrait)
	_men_strip.position = COLUMN.position + Vector2(0, PURSE)
	_men_strip.clip_contents = true
	_men_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_men_strip.draw.connect(func(): men.draw(_men_strip, Vector2(COLUMN.size.x * 0.5, 40)))
	add_child(_men_strip)
	play_btn = Ticket.new(Story.UI.let_in, PLAY)
	play_btn.heavy = true
	play_btn.size_big = 26
	play_btn.size_line = 17
	play_btn.pressed.connect(func(): let_in.emit())
	add_child(play_btn)
	walk_btn = Ticket.new(Story.UI.walk_it, Rect2(PLAY.position.x - 206, PLAY.position.y + 26, 190, 70))
	walk_btn.size_big = 17
	walk_btn.size_line = 14
	walk_btn.line = Story.UI.walk_it_more
	walk_btn.pressed.connect(func(): walk_it.emit())
	add_child(walk_btn)
	next_btn = Ticket.new("", Rect2(SLIP.position.x + 24, SLIP.end.y - 74, SLIP.size.x - 48, 54))
	next_btn.heavy = true
	next_btn.size_big = 22
	next_btn.pressed.connect(func(): next_pressed.emit())
	add_child(next_btn)
	for i in 4:
		var b := Ticket.new(["Pause", "1x", "2x", "4x"][i], Rect2(972 + i * 72, 656, 72, 44))
		b.flat_style = true
		b.size_big = 20
		b.pressed.connect(func(): speed_chosen.emit([0, 1, 2, 4][i]))
		add_child(b)
		speed_btns.append(b)
	gen.game = game
	add_child(gen)

func start_report() -> void:
	_roll = 0.0

# --- With a controller -----------------------------------------------------------

func _carrying() -> bool: return game.view.ghost != ""
func _busy() -> bool: return gen.running or gen.waiting

func pad_page() -> String: return "%d %s" % [game.phase, "busy" if _busy() else ("carrying" if _carrying() else "")]

func pad_spots() -> Array[Rect2]:
	var out: Array[Rect2] = []
	var run: RunState = game.run
	match game.phase:
		game.Phase.BUILD:
			if _busy(): return out
			if _carrying():
				for s in _room_for(): out.append(_slot_spot(s))
				if game.carried_from >= 0: out.append(gen.key_rect())
				return out
			if not run.staged:
				for i in run.stock.size(): if gen.can_take(i): out.append(gen.ticket_rect(i))
				if gen._can_run(): out.append(gen.key_rect())
				for t in run.layout: out.append(_slot_spot(Vector2i(t.room, t.slot)))
				if run.locks_left > 0: for d in game.view.building.doors: if run.plan.can_lock(d): out.append(_spot(game.view.door_point(d)))
			for b in [walk_btn, play_btn]: if b.visible: out.append(Pad.place(b))
			out.append_array(_chips)
		game.Phase.WATCH:
			for b in speed_btns: if b.visible: out.append(Pad.place(b))
			out.append_array(_chips)
		game.Phase.REPORT: if next_btn.visible and _roll > 0.5: out.append(Pad.place(next_btn))
	return out

func _spot(p: Vector2) -> Rect2: return Rect2(p - Vector2(25, 25), Vector2(50, 50))
func _slot_spot(s: Vector2i) -> Rect2: return _spot(game.view.slot_point(s.x, s.y))

## Where what you're carrying could go. Something off the floor can also swap with what's there.
func _room_for() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for r in 9: for s in game.run.plan.slots[r]: if game.carried_from >= 0 or game.run.placed_at(Vector2i(r, s)) < 0: out.append(Vector2i(r, s))
	return out

func pad_first() -> Vector2:
	var run: RunState = game.run
	if game.phase == game.Phase.WATCH and not _chips.is_empty() and not speed_btns[0].visible: return _chips[0].get_center()
	if game.phase == game.Phase.WATCH: return Pad.place(speed_btns[0]).get_center()
	if game.phase != game.Phase.BUILD or run.staged: return Pad.place(play_btn).get_center()
	if game.carried_from >= 0: return game.pad.at
	if _carrying():
		_last_taken = game.carried_stock
		return game.view.slot_point(_last_slot.x, _last_slot.y)
	if run.locks_left > 0: return pad_spots()[-1 - _chips.size() - int(walk_btn.visible) - 1].get_center()
	for k in run.stock.size():
		var i: int = (_last_taken + k) % run.stock.size()
		if gen.can_take(i): return gen.ticket_rect(i).get_center()
	return Pad.place(play_btn).get_center()

func pad_button(b: int) -> bool:
	var run: RunState = game.run
	if game.phase == game.Phase.WATCH and b in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]:
		var all := [0, 1, 2, 4]
		var now: int = 0 if game.paused else all.find(game.speed)
		var to: int = all[clampi(now + (1 if b == JOY_BUTTON_RIGHT_SHOULDER else -1), 0, 3)]
		if to != 0 or not game.paused: speed_chosen.emit(to)
		return true
	if game.phase == game.Phase.BUILD and gen.waiting and b == JOY_BUTTON_Y:
		game.pad.click()
		return true
	if game.phase != game.Phase.BUILD or run.staged or _busy(): return false
	match b:
		JOY_BUTTON_A:
			if _carrying(): _last_slot = game.view.slot_at(game.pad.at) if game.view.slot_at(game.pad.at).x >= 0 else _last_slot
			return false
		JOY_BUTTON_B:
			if not _carrying(): return false
			game._let_go()
			game.sound.play("note_slide", -8.0)
		JOY_BUTTON_X:
			var i: int = game.carried_from if _carrying() else run.placed_at(game.view.slot_at(game.pad.at))
			if i < 0: return false
			game._let_go()
			game._sell(i)
		JOY_BUTTON_Y:
			if _carrying() or not gen._can_run(): return false
			game.pad.click(gen.key_rect().get_center())
		JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER: _hop(1 if b == JOY_BUTTON_RIGHT_SHOULDER else -1)
		_: return false
	return true

## The shoulders go further than a push does: a room at a time with something in your hand, and otherwise
## between today's numbers, what's on the floor, and the button that lets him in.
func _hop(way: int) -> void:
	var at: Vector2 = game.pad.at
	if _carrying():
		var rooms := {}
		for s in _room_for(): if not rooms.has(s.x): rooms[s.x] = s
		var here: int = game.view.slot_at(at).x
		for k in range(1, 10):
			var r := posmod(maxi(here, 0) + way * k, 9)
			if rooms.has(r):
				game.pad.go_to(_slot_spot(rooms[r]).get_center())
				return
		return
	var stops := []
	for i in game.run.stock.size(): if stops.is_empty() and gen.can_take(i): stops.append(gen.ticket_rect(i).get_center())
	if stops.is_empty() and gen._can_run(): stops.append(gen.key_rect().get_center())
	if not game.run.layout.is_empty(): stops.append(_slot_spot(Vector2i(game.run.layout[0].room, game.run.layout[0].slot)).get_center())
	stops.append(Pad.place(play_btn).get_center())
	var now := stops.size() - 1
	if Gen.HOME.has_point(at): now = 0
	elif game.view.slot_at(at).x >= 0 and not PLAY.has_point(at): now = stops.size() - 2
	game.pad.go_to(stops[posmod(now + way, stops.size())])

func pad_hints() -> Array:
	var ui := Story.UI
	match game.phase:
		game.Phase.REPORT: return [["A", ui.pad_on]]
		game.Phase.WATCH: return [["A", ui.pad_choose], ["LB", ""], ["RB", ui.pad_speed], ["Start", ui.pad_pause]]
	if gen.running: return [["A", ui.pad_on]]
	if _busy() or game.run.staged: return [["A", ui.pad_choose]]
	if _carrying(): return [["A", ui.pad_put], ["B", ui.pad_put_back]] + [["X", ui.pad_sell] if game.carried_from >= 0 else ["RB", ui.pad_room]]
	var on_trap: bool = game.run.placed_at(game.view.slot_at(game.pad.at)) >= 0 and not Gen.HOME.has_point(game.pad.at) and not PLAY.has_point(game.pad.at)
	var out := [["A", ui.pad_pick if on_trap or Gen.HOME.has_point(game.pad.at) and not gen.key_rect().has_point(game.pad.at) else ui.pad_choose]]
	if on_trap: out.append(["X", ui.pad_sell])
	elif gen._can_run(): out.append(["Y", ui.pad_numbers])
	if not PLAY.has_point(game.pad.at): out.append(["RB", ui.pad_hop])
	return out

func pad_hints_at() -> Vector2: return Vector2(540, 693)

## What a sentence says when there's no mouse to do it with.
func _said(words: String) -> String:
	if game.pad.active: for s in Story.WITH_A_PAD: words = words.replace(s, Story.WITH_A_PAD[s])
	return words

func knock(n: int) -> void: _hit = minf(1.0, _hit + 0.25 + n * 0.08)

func _process(delta: float) -> void:
	var run: RunState = game.run
	var build: bool = game.phase == game.Phase.BUILD
	var watch: bool = game.phase == game.Phase.WATCH
	delta = minf(delta, 0.05)
	visible = game.phase in [game.Phase.BUILD, game.Phase.WATCH, game.Phase.REPORT]
	if not visible: return
	gen.visible = build and not run.staged
	play_btn.visible = build
	play_btn.big = Story.UI.go_in if run.staged else Story.UI.let_in
	play_btn.line = Story.to_go(run.end_age - run.age(), run.end_age)
	walk_btn.visible = build and not run.staged and not run.layout.is_empty()
	if build: men.settle(delta, true)
	if build and not game.front.visible: payslip.advance(delta, game.sound, not game.run.staged and (_carrying() or game.run.layout.any(func(t): return t.room == 0)), game._mouse)
	if watch:
		if not game.playing_him(): men.advance(delta, run, game.sim, game.sound)
		if not game.front.visible and not game.at_fork() and (not game.paused or game.sim.over): clock.advance(delta, game.sim, game.sound)
	next_btn.visible = game.phase == game.Phase.REPORT
	next_btn.big = game.next_word()
	for i in 4:
		speed_btns[i].visible = watch and not game.playing_him()
		speed_btns[i].on = (i == 0 and game.paused) or (i > 0 and not game.paused and game.speed == [0, 1, 2, 4][i])
	for k in used: used[k] = maxf(0.0, used[k] - delta * 1.2)
	_hit = maxf(0.0, _hit - delta * 4.0)
	_roll += delta
	_men_strip.visible = (build or watch) and men.open > 0.0 and not game.playing_him()
	_men_strip.size = Vector2(COLUMN.size.x, (COLUMN.size.y - PURSE) * _men_open())
	_men_strip.queue_redraw()
	if game.phase == game.Phase.BUILD and not game.front.visible and not gen.running and not gen.waiting: _notice_t += delta
	portrait.until = run.end_age
	# His first letter's what tells you his name, so not before you've opened it.
	var sealed: bool = game.phase == game.Phase.REPORT and not run.result.get("letter", {}).is_empty() and Records.letters.size() == 1 and not Records.told.has("name")
	portrait.name_of = Story.NO_NAME if sealed else run.subject()
	portrait.ink = Look.NOTES[game.view.floor_no].ink
	var target: float = game.sim.coins if game.sim else (payslip.so_far() if build else run.coins())
	_shown_coins = lerpf(_shown_coins, target, minf(1.0, delta * 14.0))
	var money: float = run.money + (game.view.vault if watch else 0)
	_shown_money = lerpf(_shown_money, money, minf(1.0, delta * 10.0))
	queue_redraw()

func _draw() -> void:
	_tip = ""
	_chips.clear()
	_draw_frame()
	if game.phase != game.Phase.WATCH: _draw_floor_name()
	if game.phase != game.Phase.REPORT: _draw_column()
	_draw_till(1258.0)
	match game.phase:
		game.Phase.BUILD: _draw_build()
		game.Phase.WATCH: _draw_watch()
		game.Phase.REPORT: _draw_report()
	if _tip != "": _draw_tip()

## The edge of the note: a thin border, and the floor's own weave along the bottom.
func _draw_frame() -> void:
	var ink := Look.pale(game.view.floor_no)
	Deco.frame(self, Rect2(7, 7, 1266, 706), Color(ink, 0.7), 7.0, 0.8)

## Which note this floor is, whose it is, and how well off you are if you live on it. You're reading him by the time he's walking, so it goes then.
func _draw_floor_name() -> void:
	var worth: String = Look.NOTES[game.view.floor_no].worth
	var at := Vector2(238, 62)
	var big := _worth_size()
	_halo(Look.title, at, worth, big, Look.pale(game.view.floor_no))
	var x := Look.wide(Look.title, worth, big) + 14
	_halo(Look.sign, at + Vector2(x, -12), Defs.DEPTS[game.view.dept].name, 28, Look.PAPER_LIGHT)
	_halo(Look.hand, at + Vector2(x + 1, 8), Defs.STAKES[game.view.floor_no].rung, 17, Look.PAPER)

func _worth_size() -> int: return 46 if game.view.floor_no < 4 else 34

## Everything about him hangs under his face, in the same place while you build and while he walks: what
## he's got, which is his health, what the gate still wants, and the ten men on their line.
func _draw_column() -> void:
	var mid := COLUMN.get_center().x
	_paper_strip(COLUMN.position.y + PURSE + (COLUMN.size.y - PURSE) * _men_open())
	var size := int(52 + 12 * _hit)
	var words := str(roundi(_shown_coins))
	var wide := Look.wide(Look.number, words, size)
	var low: bool = game.sim != null and game.sim.coins <= Defs.DESPERATE_AT
	Look.text(self, Look.hand, Vector2(mid, 262), Story.who(game.run), 15, Look.INK, 1)
	Look.coin(self, Vector2(mid - wide * 0.5 - 4, 288), 17 + 4 * _hit, cos(_roll * 5.0) if low else 1.0)
	Look.text(self, Look.number, Vector2(mid + 18, 307), words, size, Look.INK, 1)
	var more: int = maxi(0, game.view.gate_total - game.view.gate_paid)
	if more > 0: Look.text(self, Look.hand, Vector2(mid, 327), Story.UI.gate_wants % more, 16 if more < 100 else 15, Look.INK, 1)

func _men_open() -> float: return 0.0 if game.playing_him() else smoothstep(0.0, 1.0, men.open)

## A strip of till roll that comes out from under his name, torn off at `foot`.
func _paper_strip(foot: float) -> void:
	var r := COLUMN
	var strip := PackedVector2Array([Vector2(r.position.x, r.position.y), Vector2(r.end.x, r.position.y), Vector2(r.end.x, foot)])
	for i in 24: strip.append(Vector2(r.end.x - (i + 1) * r.size.x / 25.0, foot + (6 if i % 2 == 0 else 0)))
	strip.append(Vector2(r.position.x, foot))
	Look.fill(self, strip, Look.PAPER_LIGHT)
	Look.outline(self, strip, Look.INK, 1.5)

## Words straight on the picture, with a little of the dark left round them.
func _halo(font: Font, at: Vector2, s: String, size: int, color: Color, align := 0) -> void:
	var w := Look.wide(font, s, size)
	draw_string_outline(font, at - Vector2(w * align * 0.5, 0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 10, Look.dark(game.view.floor_no))
	Look.text(self, font, at, s, size, color, align)

## Your money: the flags in the window of an old till. A flag drops when its number changes.
func _draw_till(right: float) -> void:
	var words := str(roundi(_shown_money))
	var cell := Vector2(31, 46)
	var case := Rect2(right - words.length() * (cell.x + 3) - 47, 16, words.length() * (cell.x + 3) + 47, cell.y + 14)
	draw_rect(case, Look.INK)
	draw_rect(case.grow(-3.0), Color(Look.PAPER, 0.5), false, 1.0)
	game.view.vault_at = Vector2(case.position.x + 24, case.get_center().y)
	Look.coin(self, game.view.vault_at, 12)
	var moving := absf(_shown_money - roundf(_shown_money)) * 2.0
	for i in words.length():
		var r := Rect2(Vector2(case.position.x + 44 + i * (cell.x + 3), case.position.y + 7), cell)
		draw_rect(r, Look.PAPER_LIGHT)
		var last := i == words.length() - 1
		Look.text(self, Look.number, Vector2(r.get_center().x, r.end.y - 11 + (moving * 5.0 if last else 0.0)), words[i], 34, Look.INK, 1)
		draw_line(Vector2(r.position.x, r.get_center().y), Vector2(r.end.x, r.get_center().y), Color(Look.INK, 0.25), 1.0)
	var whose: String = Story.UI.its_money if game.playing_him() else Story.UI.your_money
	var tag := Look.wide(Look.hand, whose, 17)
	if game.phase == game.Phase.WATCH:
		draw_rect(Rect2(right - tag - 12, case.end.y, tag + 12, 26), Look.PAPER_LIGHT)
		draw_rect(Rect2(right - tag - 12, case.end.y, tag + 12, 26), Look.INK, false, 1.2)
	Look.text(self, Look.hand, Vector2(right - 6 if game.phase == game.Phase.WATCH else right, case.end.y + 19), whose, 17, Look.INK if game.phase == game.Phase.WATCH else Look.PAPER, 2)

func _draw_build() -> void:
	var run: RunState = game.run
	var about: Array = game.pointing_at()
	# One sentence at the top of the page: the trap you're pointing at, or whatever you need to know next.
	if about.size() > 0: _say_at_top(Defs.tool_does(about[0], about[1]), Defs.TOOLS[about[0]].tip)
	elif _men_strip.visible and Rect2(Vector2.ZERO, _men_strip.size).has_point(_men_strip.get_local_mouse_position()): _say_at_top(Story.UI.men)
	elif not gen.running and not gen.waiting:
		var hint: String = _said(game.said if game.said != "" else Story.hint(run))
		if run.attempt == 1 and run.layout.is_empty(): _say_on_the_floor(hint)
		else: _say_at_top(hint if hint != "" else run.here().rule_text)
	_draw_notice(run)
	payslip.draw(self)
	_draw_policies(Vector2(1252, 110))
	_draw_moves(PLAY.position + Vector2(PLAY.size.x, -26), true)

## The very first thing anyone's told, in the middle of the empty building it's about.
func _say_on_the_floor(words: String) -> void:
	if game.view.ghost != "": return
	var lines := words.split(". ")
	var wide := 64.0
	for l in lines: wide = maxf(wide, Look.wide(Look.hand, l, 24) + 64.0)
	Look.slip(self, Rect2(640 - wide * 0.5, 272, wide, 34 + lines.size() * 36), Look.INK, Color("fffaf0"))
	for i in lines.size(): Look.text(self, Look.hand, Vector2(640, 315 + i * 36), lines[i].trim_suffix(".") + ".", 24, Look.INK, 1)

## In the space between the floor's name and your money, on two lines if it needs them.
func _say_at_top(words: String, small := "") -> void:
	if words == "": return
	var left := 278.0 + Look.wide(Look.title, Look.NOTES[game.view.floor_no].worth, _worth_size()) + Look.wide(Look.sign, Defs.DEPTS[game.view.dept].name, 28)
	var right: float = game.view.vault_at.x - 44.0
	if game.playing_him(): right = minf(right, 1240.0 - Look.wide(Look.hand, Story.UI.its_money, 17))      # whose money it is stays readable
	var size := 20 if Look.wide(Look.hand, words, 20) < 2.0 * (right - left - 40.0) else 18
	var lines := Look.lines(Look.hand, words, size, right - left - 40.0)
	var mid := (left + right) * 0.5
	var wide := 0.0
	for l in lines: wide = maxf(wide, Look.wide(Look.hand, l, size))
	if small != "": wide = maxf(wide, Look.wide(Look.head, small, 16))
	var high := lines.size() * (size + 5.0) + (22.0 if small != "" else 0.0) + 15.0
	Look.slip(self, Rect2(mid - wide * 0.5 - 18.0, 20, wide + 36.0, high), Look.INK, Look.PAPER_LIGHT, 4.0)
	for i in lines.size(): Look.text(self, Look.hand, Vector2(mid, 24.0 + size + i * (size + 5.0)), lines[i], size, Look.INK, 1)
	if small != "": Look.text(self, Look.head, Vector2(mid, 20.0 + high - 13.0), small, 16, Look.INK, 1)

## What somebody who works here has pinned up on this floor. It drops into place when the floor opens.
func _draw_notice(run: RunState) -> void:
	var n := Story.notice(run)
	if _notice_floor != run.floor_no or _notice_run != run:
		_notice_floor = run.floor_no
		_notice_run = run
		_notice_t = -0.6
		_notice_heard = false
	if _notice_t > 0.0 and not _notice_heard:
		_notice_heard = true
		game.sound.play("notice", -4.0)
	var k := clampf(_notice_t * 3.0, 0.0, 1.0)
	if k <= 0.0: return
	var wide := 222.0 if Look.body.get_multiline_string_size(n.text, HORIZONTAL_ALIGNMENT_LEFT, 222, 16).y < 80.0 else 256.0      # a long one's on wider paper, so it never reaches up to a room's name
	var high := 48.0 + Look.body.get_multiline_string_size(n.text, HORIZONTAL_ALIGNMENT_LEFT, wide, 16).y
	draw_set_transform(Vector2(308, 704.0 - high + 60.0 * pow(1.0 - k, 2.0)), -0.03 + 0.12 * pow(1.0 - k, 2.0))
	var r := Rect2(0, 0, wide + 26.0, high)
	Look.hatch(self, Look.shape_of(Rect2(r.position + Vector2(4, 5), r.size)), 0.5, Color(Look.INK, 0.7), 3.0, -0.5)
	draw_rect(r, Color("fffaf0"))
	draw_rect(r, Look.INK, false, 1.2)
	Look.block(self, Look.body, Vector2(13, 28), n.text, wide, 16, Look.INK)
	Look.text(self, Look.hand, Vector2(wide + 14.0, high - 9), n.from, 17, Look.INK, 2)
	for x in [9.0, wide + 17.0]:
		Look.disc(self, Vector2(x, 8), 3.6, Look.INK)
		Look.disc(self, Vector2(x, 7), 2.4, Look.FADED)
	draw_set_transform(Vector2.ZERO)

func _draw_watch() -> void:
	clock.draw(self, game.sim, game.run.age(), game.run.end_age)
	if not game.playing_him(): _draw_news()
	_draw_policies(Vector2(1252, 110))
	_draw_moves(Vector2(1256, 636), false)
	_draw_receipt()
	if game.playing_him():
		if not game.sim.deciding(): _draw_keys()      # a parcel has its own two answers
		return
	# the speed, on a strip torn off the till roll
	var strip := PackedVector2Array([Vector2(966, 654), Vector2(1262, 652)])
	for i in 7: strip.append(Vector2(1262 + (5 if i % 2 else 0), 652 + i * 8))
	strip.append_array([Vector2(1262, 702), Vector2(966, 703)])
	for i in 6: strip.append(Vector2(966 - (5 if i % 2 == 0 else 0), 698 - i * 8))
	Look.fill(self, strip, Look.PAPER_LIGHT)
	Look.outline(self, strip, Look.INK, 1.5)

## What to press when you're him. Only the moves he's got.
func _draw_keys() -> void:
	var with: bool = game.pad.active
	var keys := [["up down", Story.UI.key_door], ["left", Story.UI.key_back], ["A" if with else "Space", Defs.MOVES.dash.name]]
	for m in [["X" if with else "Q", "hustle"], ["Y" if with else "E", "strike"]]: if game.sim.moves.has(m[1]): keys.append([m[0], Defs.MOVES[m[1]].name])
	if with:
		Pad.hints(self, keys, Vector2(1256, 680), 2)
		return
	var cap := func(name: String) -> float: return 24.0 * Pad.ARMS[name].size() + 4.0 * (Pad.ARMS[name].size() - 1) if Pad.ARMS.has(name) else Look.wide(Look.head, name, 16) + 14.0
	var wide := 24.0
	for k in keys: wide += cap.call(k[0]) + Look.wide(Look.hand, k[1], 18) + 34.0
	var x := 1256.0 - wide
	Look.slip(self, Rect2(x, 658, wide, 42), Look.INK, Look.PAPER_LIGHT, 4.0)
	x += 18.0
	for k in keys:
		var w: float = cap.call(k[0])
		if Pad.ARMS.has(k[0]):
			for i in Pad.ARMS[k[0]].size():
				draw_rect(Rect2(x + i * 28.0, 667, 24, 24), Look.INK)
				ForkSign.arrow(self, Vector2(x + i * 28.0 + 12.0, 679), 7.5, Pad.ARMS[k[0]][i], Look.PAPER_LIGHT)
		else:
			draw_rect(Rect2(x, 667, w, 24), Look.INK)
			Look.text(self, Look.head, Vector2(x + w * 0.5, 685), k[0], 16, Look.PAPER_LIGHT, 1)
		Look.text(self, Look.hand, Vector2(x + w + 8, 685), k[1], 18, Look.INK)
		x += w + Look.wide(Look.hand, k[1], 18) + 34.0

## Once ever for each thing: a sentence on a slip at the bottom, while it's happening. He's never down there, and nor are
## his money, his traps or anything he says.
func _draw_news() -> void:
	var words := Story.watch_news(game.run, game.sim)
	if words != "": _news = words
	var label: Variant = game.get("label")       # a parcel's label goes where this does
	_news_in = move_toward(_news_in, 1.0 if words != "" and not (label and label.visible) else 0.0, get_process_delta_time() * 4.0)
	if _news_in <= 0.0: return
	var lines := Look.lines(Look.hand, _news, 20, 440.0)
	var w := 40.0
	for line in lines: w = maxf(w, Look.wide(Look.hand, line, 20) + 40.0)
	var mid := 560.0                          # between the receipt and the speed
	var high := 16.0 + 26.0 * lines.size()
	var y := 702.0 - high + (high + 40.0) * pow(1.0 - _news_in, 2.0)
	Look.slip(self, Rect2(mid - w * 0.5, y, w, high), Look.INK, Look.PAPER_LIGHT, 4.0)
	for i in lines.size(): Look.text(self, Look.hand, Vector2(mid, y + 28 + i * 26), lines[i], 20, Look.INK, 1)

# --- What each side has --------------------------------------------------------

## Your policies, as a row of small notes in the top right. Hover one to read it.
func _draw_policies(right: Vector2) -> void:
	var ups: Dictionary = game.run.yours
	var ids := ups.keys()
	ids.sort_custom(func(a, b): return PowerUps.info(a).rarity > PowerUps.info(b).rarity)
	for i in ids.size():
		@warning_ignore("integer_division")
		var r := Rect2(right + Vector2(-(i % 4 + 1) * (MINI.x + 7), i / 4 * (MINI.y + 8)), MINI)
		var info := PowerUps.info(ids[i])
		var f: float = used.get(ids[i], 0.0)
		if f > 0.0: r = r.grow(6.0 * f)
		var gold: bool = info.rarity == PowerUps.LEGENDARY
		Look.hatch(self, Look.shape_of(Rect2(r.position + Vector2(3, 3), r.size)), 0.5, Color(Look.INK, 0.75), 3.0, -0.5)
		draw_rect(r, Look.GOLD if gold else Look.PAPER_LIGHT)
		draw_rect(r, Look.INK, false, 1.5)
		if info.rarity > 0: draw_rect(r.grow(-3.0), Color(Look.GOLD_DARK if gold else Look.NOTES[game.view.floor_no].ink, 0.8), false, 1.5)
		if info.get("on_him", false): draw_rect(r.grow(-3.0), Look.COURIER, false, 2.0)
		if info.rarity == PowerUps.EPIC: draw_rect(Rect2(r.end.x - 11, r.position.y, 4, r.size.y), Color("aab4ba"))
		Vignettes.small(self, ids[i], r.get_center(), 27.0)
		if ups[ids[i]] > 1:
			Look.disc(self, r.end - Vector2(3, 3), 9.0, Look.INK)
			Look.text(self, Look.head, r.end - Vector2(3, -2), str(ups[ids[i]]), 14, Look.PAPER_LIGHT, 1)
		_hover(ids[i], r)

## What he can do, and what stops it. His things are in color.
func _draw_moves(at: Vector2, detail: bool) -> void:
	var run: RunState = game.run
	if Records.runs == 0 and run.attempt == 1: return      # one new thing at a time
	var ids: Array = FloorSim.moves_of(run.theirs)
	for id in run.theirs: if not ids.has(id): ids.append(id)
	for i in ids.size():
		var id: String = ids[i]
		@warning_ignore("integer_division")
		var r := Rect2(at - Vector2((i % 5 + 1) * (CHIP + 7.0) - 7.0, (i / 5) * (CHIP + 7.0) + CHIP), Vector2(CHIP, CHIP))
		var f: float = used.get(id, 0.0)
		var ready_now: bool = game.sim == null or not Defs.MOVES.has(id) or game.sim.cooldowns[id] <= 0.0
		var locked: bool = game.sim != null and game.sim.muted and run.theirs.has(id)      # he's signed a Non-Compete
		GiftCard.scrap(self, r.grow(6.0 * f), id, 0.0 if ready_now and not locked else 0.55)
		Vignettes.his(self, id, r.get_center(), 26.0)
		if locked: Look.padlock(self, r.get_center(), 30.0, Look.INK)
		if run.theirs.get(id, 0) > 1:
			Look.disc(self, r.end - Vector2(3, 3), 9.0, Look.COURIER)
			Look.text(self, Look.head, r.end - Vector2(3, -2), str(run.theirs[id]), 14, Look.PAPER_LIGHT, 1)
		_hover(id, r)
	@warning_ignore("integer_division")
	if detail and ids.size() > 0: Look.text(self, Look.hand, Vector2(at.x, at.y - ((ids.size() - 1) / 5 + 1) * (CHIP + 7.0) - 3.0), Story.UI.your_cards if run.staged else Story.UI.his_cards, 17, Look.PAPER, 2)

func _hover(id: String, r: Rect2) -> void:
	_chips.append(r)
	if not r.has_point(get_local_mouse_position()): return
	_tip = id
	_tip_at = Vector2(clampf(r.position.x - 120, 24, 1280 - 306), r.end.y + 10 if r.position.y < 400 else r.position.y - 128)

func _draw_tip() -> void:
	var mine := PowerUps.YOURS.has(_tip)
	var move: bool = Defs.MOVES.has(_tip) and not PowerUps.THEIRS.has(_tip)
	var info: Dictionary = Defs.MOVES[_tip] if move else PowerUps.info(_tip)
	var held: int = game.run.yours.get(_tip, 0) + game.run.theirs.get(_tip, 0)
	var words: String = info.does if move else PowerUps.words(_tip, held - 1)
	if info.has("small"): words += " " + info.small
	if game.run.staged: words = words.replace("Your traps", "Its traps")      # you're him, so they aren't yours
	if not mine and Defs.MOVES.has(_tip): words = "%s %s" % [Defs.MOVES[_tip].does, Defs.MOVES[_tip].but]
	var r := Rect2(_tip_at, Vector2(286, (88 if info.has("rarity") else 66) + Look.body.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, 260, 16).y))
	Look.slip(self, r, Look.INK if mine else Look.COURIER)
	Look.text(self, Look.head, r.position + Vector2(14, 30), info.name + (" x%d" % held if held > 1 else ""), 19, Look.INK)
	if info.has("rarity"): Look.text(self, Look.hand, Vector2(r.end.x - 12, r.end.y - 10), PowerUps.RARITY[info.rarity].name, 16, Look.INK, 2)
	Look.block(self, Look.body, r.position + Vector2(14, 54), words, 260, 16, Look.INK)

# --- The receipt ---------------------------------------------------------------

## What each trap has taken so far, as rows of [icon, label, amount].
func _rows() -> Array:
	var sum := {}
	var lent := 0.0
	for tool in game.sim.tools:
		if tool.taken > 0: sum[tool.kind] = sum.get(tool.kind, 0.0) + tool.taken - tool.lent
		lent += tool.lent
	if lent >= 0.5: sum["loan"] = sum.get("loan", 0.0) + lent      # it never takes a coin itself. It makes everything else take more
	var out := []
	var over := 0.0                # rounding, carried on to the next line so they always add up
	for kind in Defs.TOOL_ORDER + Defs.SPECIALS: if sum.has(kind):
		var n := roundi(sum[kind] + over)
		over += sum[kind] - n
		if n > 0: out.append([kind, Defs.TOOLS[kind].name, n])
	for fee in game.run._fees(game.sim): if fee[1] != 0: out.append([fee[0], Story.fee_name(fee[0]), fee[1]])
	if game.sim.postage > 0: out.append(["postage", Story.fee_name("postage"), game.sim.postage])
	return out

## A till roll that grows out of the bottom of the screen while you watch.
func _draw_receipt() -> void:
	var rows := _rows()
	if rows.is_empty(): return
	var step := minf(27.0, 216.0 / rows.size())          # it stops short of his name
	var h := rows.size() * step + 56.0
	var r := Rect2(20, 713.0 - h, 246, h + 10)
	_till_roll(r)
	var y := r.position.y + 34.0
	for row in rows:
		_receipt_line(row, r.position.x + 14, r.end.x - 14, y)
		y += step
	draw_rect(Rect2(r.position.x + 14, y - 17, r.size.x - 28, 1.5), Look.INK)

func _till_roll(r: Rect2) -> void:
	Look.hatch(self, Look.shape_of(Rect2(r.position + Vector2(6, 8), r.size)), 0.5, Color(Look.INK, 0.7), 3.0, -0.5)
	var edge := PackedVector2Array([r.end, Vector2(r.position.x, r.end.y)])
	var n := int(r.size.x / 9.0)
	for i in n + 1: edge.append(Vector2(r.position.x + r.size.x * i / n, r.position.y + (6.0 if i % 2 else 0.0)))
	Look.fill(self, edge, Look.PAPER_LIGHT)
	Look.outline(self, edge, Look.INK, 1.5)

func _receipt_line(row: Array, x0: float, x1: float, y: float) -> void:
	if Defs.TOOLS.has(row[0]): Look.tool_icon(self, row[0], Vector2(x0 + 9, y - 6), 18, Look.INK)
	elif PowerUps.YOURS.has(row[0]): Vignettes.small(self, row[0], Vector2(x0 + 9, y - 6), 20.0)
	elif row[0] == "parcels":                # one of theirs, frown and all
		draw_rect(Rect2(x0 + 1, y - 13, 17, 13), Look.INK, false, 1.6)
		draw_arc(Vector2(x0 + 9.5, y - 1.5), 4.6, PI * 1.18, PI * 1.82, 8, Look.INK, 1.6, true)
	var size := 16
	var bare: bool = not (Defs.TOOLS.has(row[0]) or PowerUps.YOURS.has(row[0]) or row[0] == "parcels")
	if bare and Look.wide(Look.body, row[1], 12) > x1 - x0 - 34.0 - Look.wide(Look.number, str(row[2]), 17): x0 -= 26.0      # a long one with no picture starts where the picture would
	while Look.wide(Look.body, row[1], size) > x1 - x0 - 34.0 - Look.wide(Look.number, str(row[2]), 17) and size > 11: size -= 1
	Look.text(self, Look.body, Vector2(x0 + 26, y), row[1], size, Look.INK)
	Look.text(self, Look.number, Vector2(x1, y), str(row[2]), 17, Look.INK, 2)

## His pay as one strip of it, cut up into what you took, what he put in the paywall and what he's still got. Returns how far down it goes.
func _draw_where_it_went(out: Dictionary, x: float, right: float, y: float) -> float:
	var ui := Story.UI
	Look.text(self, Look.head, Vector2(x, y), ui.went % out.paid, 17, Look.INK)
	var more: int = out.took + out.put_in + out.left - out.paid
	if more != 0: Look.text(self, Look.hand, Vector2(x + Look.wide(Look.head, ui.went % out.paid, 17) + 7.0, y), (ui.went_more if more > 0 else ui.went_less) % absi(more), 16, Look.INK)
	if out.put_in <= 0 and out.left <= 0: return y - 2.0          # you've had it all, and the receipt says how
	var parts := [[ui.went_it if game.run.staged else ui.went_you, out.took, Look.INK], [ui.went_gate, out.put_in, Look.GOLD], [ui.went_left, out.left, Look.COURIER]].filter(func(p): return p[1] > 0)
	var all := maxf(1.0, parts.reduce(func(sum, p): return sum + p[1], 0))
	var bar := Rect2(x, y + 9.0, (right - x) * clampf((_roll - 0.3) * 1.8, 0.0, 1.0), 16.0)
	var left := x
	for i in parts.size():
		var p: Array = parts[i]
		var wide: float = (right - x) * p[1] / all
		var piece := Rect2(left, bar.position.y, wide, bar.size.y).intersection(bar)
		if piece.size.x > 0.0: draw_rect(piece, p[2])
		left += wide
		var words := "%s %d" % [p[0], p[1]]
		var long := Look.wide(Look.hand, words, 15) + 11.0
		var at := lerpf(x, right - long, i / maxf(1.0, parts.size() - 1))
		draw_rect(Rect2(at, bar.end.y + 8.0, 7, 7), p[2])
		draw_rect(Rect2(at, bar.end.y + 8.0, 7, 7), Look.INK, false, 1.0)
		Look.text(self, Look.hand, Vector2(at + 11.0, bar.end.y + 16.0), words, 15, Look.INK)
	draw_rect(Rect2(x, bar.position.y, right - x, bar.size.y), Look.INK, false, 1.5)
	return bar.end.y + 22.0

# --- The report ------------------------------------------------------------------

func _draw_report() -> void:
	var out: Dictionary = game.run.result
	if out.is_empty(): return
	var drop := (1.0 - pow(1.0 - clampf(_roll * 2.6, 0.0, 1.0), 3.0) - 1.0) * 660.0
	next_btn.position.y = SLIP.end.y - 74 + drop
	var r := Rect2(SLIP.position + Vector2(0, drop), SLIP.size)
	_till_roll(r)
	var x := r.position.x + 24.0
	var right := r.end.x - 24.0
	var wide := r.size.x - 48.0
	Look.text(self, Look.head, Vector2(x, r.position.y + 48), out.headline, 26, Look.INK)
	var y: float = r.position.y + 62.0
	if out.years > 0:
		# What it cost him, bigger than anything it made you. It counts up as it prints.
		var n := mini(out.years, 1 + int(maxf(0.0, _roll - 0.35) * 9.0))
		var size := 112
		var pop := 1.0 + 0.10 * maxf(0.0, 1.0 - fmod(maxf(0.0, _roll - 0.35) * 9.0, 1.0)) if n < out.years else 1.0
		Look.text(self, Look.number, Vector2(x - 4, y + 88), str(n), int(size * pop), Look.INK)
		var past := x + Look.wide(Look.number, str(n), size) + 8.0
		Look.text(self, Look.number, Vector2(past, y + 58), "year" if n == 1 else "years", 36, Look.INK)
		Look.text(self, Look.hand, Vector2(past, y + 86), ("He was %d. He's %d now." % [out.age_was, game.run.age()]) if out.has("age_was") else "He's %d now." % game.run.age(), 22, Look.INK)
		y += 100.0
		if out.sum != "":                     # some of them weren't on the clock, so say what they were for
			var fit := 17
			while Look.wide(Look.head, out.sum, fit) > wide and fit > 12: fit -= 1
			Look.text(self, Look.head, Vector2(x, y + 14), out.sum, fit, Look.OXBLOOD)
			y += 22.0
	y = Look.block(self, Look.body, Vector2(x, y + 22), out.line, wide, 17, Look.INK) + 10.0
	if out.says != "":
		draw_rect(Rect2(x, y - 13, 4, 22), Look.COURIER)
		y = Look.block(self, Look.hand, Vector2(x + 14, y + 4), out.says, wide - 14, 20, Look.COURIER.darkened(0.12)) - 8.0
	y = _draw_where_it_went(out, x, right, y + 8.0) + 30.0
	var total := 0
	var rows := _rows()
	var room := next_btn.position.y - 30.0 - y
	var deep := rows.size()                  # a long receipt goes into two columns, and a very long one closes up as well
	if rows.size() * 24.0 > room: deep = ceili(rows.size() / 2.0)
	var step := minf(28.0, room / maxf(1.0, deep))
	for i in rows.size():
		var half := (wide - 20.0) * 0.5
		@warning_ignore("integer_division")
		var from := x + (half + 20.0) * (i / deep)
		_receipt_line(rows[i], from, right if deep == rows.size() else from + half, y + step * (i % deep))
		total += rows[i][2]
	y += step * deep
	draw_rect(Rect2(x, y - 16, wide, 2.0), Look.INK)
	y += 16.0
	Look.text(self, Look.head, Vector2(x, y), Story.UI.its_total if game.run.staged else Story.UI.total, 20, Look.INK)
	var sum := str(total)
	Look.text(self, Look.number, Vector2(right, y + 2), sum, 28, Look.INK, 2)
	Look.coin(self, Vector2(right - Look.wide(Look.number, sum, 28) - 18, y - 8), 11)
	if out.advice != "":
		var tall := Look.hand.get_multiline_string_size(out.advice, HORIZONTAL_ALIGNMENT_LEFT, wide, 16).y
		if y + 16.0 + tall < next_btn.position.y: Look.block(self, Look.hand, Vector2(x, y + 34), out.advice, wide, 16, Look.INK)
