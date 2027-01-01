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

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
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

func knock(n: int) -> void: _hit = minf(1.0, _hit + 0.25 + n * 0.08)

func _process(delta: float) -> void:
	var run: RunState = game.run
	var build: bool = game.phase == game.Phase.BUILD
	var watch: bool = game.phase == game.Phase.WATCH
	visible = game.phase in [game.Phase.BUILD, game.Phase.WATCH, game.Phase.REPORT]
	if not visible: return
	gen.visible = build and not run.staged
	play_btn.visible = build
	play_btn.big = Story.UI.go_in if run.staged else Story.UI.let_in
	play_btn.line = Story.to_go(run.end_age - run.age(), run.end_age)
	walk_btn.visible = build and not run.staged and not run.layout.is_empty()
	if build: men.settle(delta, true)
	if build and not game.front.visible: payslip.advance(delta, game.sound)
	if watch:
		if not game.playing_him(): men.advance(delta, run, game.sim, game.sound)
		if not game.paused or game.sim.over: clock.advance(delta, game.sim, game.sound)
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
	portrait.name_of = run.subject()
	portrait.ink = Look.NOTES[game.view.floor_no].ink
	var target: float = game.sim.coins if game.sim else (payslip.so_far() if build else run.coins())
	_shown_coins = lerpf(_shown_coins, target, minf(1.0, delta * 14.0))
	var money: float = run.money + (game.view.vault if watch else 0)
	_shown_money = lerpf(_shown_money, money, minf(1.0, delta * 10.0))
	queue_redraw()

func _draw() -> void:
	_tip = ""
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
	draw_rect(Rect2(7, 7, 1266, 706), Color(ink, 0.7), false, 2.0)
	draw_rect(Rect2(12, 12, 1256, 696), Color(ink, 0.35), false, 1.0)

## Which note this floor is, whose it is, and how well off you are if you live on it. You're reading him by the time he's walking, so it goes then.
func _draw_floor_name() -> void:
	var worth: String = Look.NOTES[game.view.floor_no].worth
	var at := Vector2(238, 62)
	var big := _worth_size()
	_halo(Look.title, at, worth, big, Look.pale(game.view.floor_no))
	var x := Look.wide(Look.title, worth, big) + 14
	_halo(Look.number, at + Vector2(x, -13), Defs.DEPTS[game.view.dept].name, 24, Look.PAPER_LIGHT)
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
	draw_colored_polygon(strip, Look.PAPER_LIGHT)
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
	elif not gen.running and not gen.waiting:
		var hint: String = game.said if game.said != "" else Story.hint(run)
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
	var left := 270.0 + Look.wide(Look.title, Look.NOTES[game.view.floor_no].worth, _worth_size()) + Look.wide(Look.number, Defs.DEPTS[game.view.dept].name, 24)
	var right: float = game.view.vault_at.x - 44.0
	var size := 20 if Look.wide(Look.hand, words, 20) < 2.0 * (right - left) else 18
	var lines := Look.lines(Look.hand, words, size, right - left)
	var mid := (left + right) * 0.5
	var y := 52 if lines.size() == 1 else 38
	for i in lines.size(): _halo(Look.hand, Vector2(mid, y + i * (size + 6)), lines[i], size, Look.PAPER_LIGHT, 1)
	if small != "": _halo(Look.head, Vector2(mid, y + lines.size() * 27), small, 16, Look.PAPER, 1)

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
	var high := 48.0 + Look.body.get_multiline_string_size(n.text, HORIZONTAL_ALIGNMENT_LEFT, 222, 16).y
	draw_set_transform(Vector2(308, 704.0 - high + 60.0 * pow(1.0 - k, 2.0)), -0.03 + 0.12 * pow(1.0 - k, 2.0))
	var r := Rect2(0, 0, 248, high)
	Look.hatch(self, Look.shape_of(Rect2(r.position + Vector2(4, 5), r.size)), 0.5, Color(Look.INK, 0.7), 3.0, -0.5)
	draw_rect(r, Color("fffaf0"))
	draw_rect(r, Look.INK, false, 1.2)
	Look.block(self, Look.body, Vector2(13, 28), n.text, 222, 16, Look.INK)
	Look.text(self, Look.hand, Vector2(236, high - 9), n.from, 17, Look.INK, 2)
	for x in [9.0, 239.0]:
		draw_circle(Vector2(x, 8), 3.6, Look.INK, true, -1.0, true)
		draw_circle(Vector2(x, 7), 2.4, Look.FADED, true, -1.0, true)
	draw_set_transform(Vector2.ZERO)

func _draw_watch() -> void:
	clock.draw(self, game.sim, game.run.age(), game.run.end_age)
	if not game.playing_him(): _draw_news()
	_draw_policies(Vector2(1252, 110))
	_draw_moves(Vector2(1256, 636), false)
	_draw_receipt()
	if game.playing_him():
		_draw_keys()
		return
	# the speed, on a strip torn off the till roll
	var strip := PackedVector2Array([Vector2(966, 654), Vector2(1262, 652)])
	for i in 7: strip.append(Vector2(1262 + (5 if i % 2 else 0), 652 + i * 8))
	strip.append_array([Vector2(1262, 702), Vector2(966, 703)])
	for i in 6: strip.append(Vector2(966 - (5 if i % 2 == 0 else 0), 698 - i * 8))
	draw_colored_polygon(strip, Look.PAPER_LIGHT)
	Look.outline(self, strip, Look.INK, 1.5)

## What to press when you're him. Only the moves he's got.
func _draw_keys() -> void:
	var keys := [["→", Story.UI.key_walk], ["↑ ↓", Story.UI.key_door], ["Space", Defs.MOVES.dash.name]]
	for m in [["Q", "hustle"], ["E", "strike"]]: if game.sim.moves.has(m[1]): keys.append([m[0], Defs.MOVES[m[1]].name])
	var wide := 24.0
	for k in keys: wide += Look.wide(Look.head, k[0], 16) + Look.wide(Look.hand, k[1], 18) + 48.0
	var x := 1256.0 - wide
	Look.slip(self, Rect2(x, 658, wide, 42), Look.INK, Look.PAPER_LIGHT, 4.0)
	x += 18.0
	for k in keys:
		var w := Look.wide(Look.head, k[0], 16) + 14.0
		draw_rect(Rect2(x, 667, w, 24), Look.INK)
		Look.text(self, Look.head, Vector2(x + w * 0.5, 685), k[0], 16, Look.PAPER_LIGHT, 1)
		Look.text(self, Look.hand, Vector2(x + w + 8, 685), k[1], 18, Look.INK)
		x += w + Look.wide(Look.hand, k[1], 18) + 34.0

## Once ever for each thing: a sentence on a slip at the top, while it's happening.
func _draw_news() -> void:
	var words := Story.watch_news(game.run, game.sim)
	if words != "": _news = words
	_news_in = move_toward(_news_in, 1.0 if words != "" else 0.0, get_process_delta_time() * 4.0)
	if _news_in <= 0.0: return
	var lines := Look.lines(Look.hand, _news, 20, 440.0)
	var w := 40.0
	for line in lines: w = maxf(w, Look.wide(Look.hand, line, 20) + 40.0)
	var y := -240.0 * pow(1.0 - _news_in, 2.0)
	var mid := Clock.AT.x
	y += Clock.AT.y + Clock.R + 28.0          # clear of his clock
	Look.slip(self, Rect2(mid - w * 0.5, y + 12, w, 16 + 26 * lines.size()), Look.INK, Look.PAPER_LIGHT, 4.0)
	for i in lines.size(): Look.text(self, Look.hand, Vector2(mid, y + 40 + i * 26), lines[i], 20, Look.INK, 1)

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
			draw_circle(r.end - Vector2(3, 3), 9.0, Look.INK, true, -1.0, true)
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
		GiftCard.scrap(self, r.grow(6.0 * f), id, 0.0 if ready_now else 0.55)
		Vignettes.his(self, id, r.get_center(), 26.0)
		if run.theirs.get(id, 0) > 1:
			draw_circle(r.end - Vector2(3, 3), 9.0, Look.COURIER, true, -1.0, true)
			Look.text(self, Look.head, r.end - Vector2(3, -2), str(run.theirs[id]), 14, Look.PAPER_LIGHT, 1)
		_hover(id, r)
	@warning_ignore("integer_division")
	if detail and ids.size() > 0: Look.text(self, Look.hand, Vector2(at.x, at.y - ((ids.size() - 1) / 5 + 1) * (CHIP + 7.0) - 3.0), Story.UI.your_cards if run.staged else Story.UI.his_cards, 17, Look.PAPER, 2)

func _hover(id: String, r: Rect2) -> void:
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
	if game.sim.fee_taken > 0: out.append(["", Story.UI.fees, game.sim.fee_taken])
	if game.sim.postage > 0: out.append(["", Story.UI.postage, game.sim.postage])
	return out

## A till roll that grows out of the bottom of the screen while you watch.
func _draw_receipt() -> void:
	var rows := _rows()
	if rows.is_empty(): return
	var h := rows.size() * 27.0 + 56.0
	var r := Rect2(20, 713.0 - h, 246, h + 10)
	_till_roll(r)
	var y := r.position.y + 34.0
	for row in rows:
		_receipt_line(row, r.position.x + 14, r.end.x - 14, y)
		y += 27.0
	draw_rect(Rect2(r.position.x + 14, y - 17, r.size.x - 28, 1.5), Look.INK)

func _till_roll(r: Rect2) -> void:
	Look.hatch(self, Look.shape_of(Rect2(r.position + Vector2(6, 8), r.size)), 0.5, Color(Look.INK, 0.7), 3.0, -0.5)
	var edge := PackedVector2Array([r.end, Vector2(r.position.x, r.end.y)])
	var n := int(r.size.x / 9.0)
	for i in n + 1: edge.append(Vector2(r.position.x + r.size.x * i / n, r.position.y + (6.0 if i % 2 else 0.0)))
	draw_colored_polygon(edge, Look.PAPER_LIGHT)
	Look.outline(self, edge, Look.INK, 1.5)

func _receipt_line(row: Array, x0: float, x1: float, y: float) -> void:
	if row[0] != "": Look.tool_icon(self, row[0], Vector2(x0 + 9, y - 6), 18, Look.INK)
	var size := 16
	while Look.wide(Look.body, row[1], size) > x1 - x0 - 34.0 - Look.wide(Look.number, str(row[2]), 17) and size > 11: size -= 1
	Look.text(self, Look.body, Vector2(x0 + 26, y), row[1], size, Look.INK)
	Look.text(self, Look.number, Vector2(x1, y), str(row[2]), 17, Look.INK, 2)

## His pay as one strip of it, cut up into what you took, what he put in the paywall and what he's still got. Returns how far down it goes.
func _draw_where_it_went(out: Dictionary, x: float, right: float, y: float) -> float:
	var ui := Story.UI
	Look.text(self, Look.head, Vector2(x, y), ui.went % out.paid, 17, Look.INK)
	var more: int = out.took + out.put_in + out.left - out.paid
	if more != 0: Look.text(self, Look.hand, Vector2(x + Look.wide(Look.head, ui.went % out.paid, 17) + 7.0, y), (ui.went_more if more > 0 else ui.went_less) % absi(more), 16, Look.INK)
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
