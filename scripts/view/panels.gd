class_name Panels
extends Control
## What is printed round the picture: his portrait, both purses, the price list, the two calls,
## the receipt that prints while you watch, and the report.

signal pick_started(kind: String)
signal called(call: String)
signal next_pressed
signal packet_changed(by: int)
signal speed_chosen(n: int)

const CHIP := 40.0
const MINI := Vector2(58, 36)
const BOTH: Array[Rect2] = [Rect2(732, 540, 246, 162), Rect2(988, 540, 274, 162)]      # the two calls
const SLIP := Rect2(872, 110, 388, 592)         # the report

var game: Node
var cards: Array[ShopLine] = []
var calls := {}                   # "hold" and "bait" -> button
var packet := Packet.new()
var card := TimeCard.new()
var _mid := 716.0                 # where his total hangs. It moves over while you build, to leave the floor's name room
var men := TenMen.new()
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
var _stamped := false             # RETURNED has landed on his letter
var _roll := 0.0                  # how much of the receipt has printed

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait.position = Vector2(26, 12)
	add_child(portrait)
	for i in Defs.TOOL_ORDER.size():
		var c := ShopLine.new(Defs.TOOL_ORDER[i])
		c.position = Vector2(20, 503 + i * 35)
		c.size = Vector2(252, 35)
		c.button_down.connect(func(): pick_started.emit(c.kind))
		add_child(c)
		cards.append(c)
	for i in 2:
		var id: String = ["hold", "bait"][i]
		var b := BetTicket.new(Story.CALLS[id].name, BOTH[i])
		b.line = Story.CALLS[id].line
		if id == "bait": b.pinned_color = Look.COURIER
		b.pressed.connect(func(): called.emit(id))
		add_child(b)
		calls[id] = b
	packet.game = game
	add_child(packet)
	packet.stuffed.connect(func(): packet_changed.emit(1))
	packet.unstuffed.connect(func(): packet_changed.emit(-1))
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

func start_report() -> void:
	_roll = 0.0
	_stamped = false
func knock(n: int) -> void: _hit = minf(1.0, _hit + 0.25 + n * 0.08)

func _process(delta: float) -> void:
	var run: RunState = game.run
	var build: bool = game.phase == game.Phase.BUILD
	var watch: bool = game.phase == game.Phase.WATCH
	visible = game.phase in [game.Phase.BUILD, game.Phase.WATCH, game.Phase.REPORT]
	if not visible: return
	for c in cards:
		c.visible = build
		c.price = run.price(c.kind)
		c.affordable = run.money >= c.price
	var on_offer: Array = run.calls()
	for id in calls:
		var b: BetTicket = calls[id]
		b.visible = build and on_offer.has(id)
		if not b.visible: continue
		# On his very first day there's one slip on the table. The second is dealt in beside it later.
		var home := BOTH[0 if id == "hold" and on_offer.size() > 1 else 1]
		b.position = b.position.lerp(home.position, 1.0 - exp(-delta * 9.0))
		b.size = home.size
		var bet: Dictionary = game.bets[id]
		b.amount = str(bet.adds) if id == "hold" else str(bet.years_top)
		b.before = Story.UI.up_to
		b.after = (Story.UI.get("in_packet", "years in|his packet") as String).split("|") if id == "hold" else ["years"]
		b.line = bet.line
		b.only = on_offer.size() == 1
	packet.advance(delta, build and on_offer.has("bait"), run)
	if build: men.settle(delta, true)
	if watch:
		men.advance(delta, run, game.sim, game.sound)
		card.advance(delta)
	next_btn.visible = game.phase == game.Phase.REPORT
	next_btn.big = game.next_word()
	for i in 4:
		speed_btns[i].visible = watch
		speed_btns[i].on = (i == 0 and game.paused) or (i > 0 and not game.paused and game.speed == [0, 1, 2, 4][i])
	for k in used: used[k] = maxf(0.0, used[k] - delta * 1.2)
	_hit = maxf(0.0, _hit - delta * 4.0)
	_roll += delta
	_mid = lerpf(_mid, 716.0 if build else 640.0, 1.0 - exp(-delta * 10.0))
	if game.phase == game.Phase.BUILD and not game.front.visible: _notice_t += delta
	portrait.until = run.end_age
	portrait.name_of = run.subject()
	portrait.ink = Look.NOTES[game.view.floor_no].ink
	var target: float = game.sim.coins if game.sim else run.coins(game._leaning())
	_shown_coins = lerpf(_shown_coins, target, minf(1.0, delta * 14.0))
	var money: float = run.money + (game.view.vault if watch else 0)
	_shown_money = lerpf(_shown_money, money, minf(1.0, delta * 10.0))
	queue_redraw()

func _draw() -> void:
	_tip = ""
	_draw_frame()
	_draw_him()
	match game.phase:
		game.Phase.BUILD: _draw_build()
		game.Phase.WATCH: _draw_watch()
		game.Phase.REPORT: _draw_report()
	if _tip != "": _draw_tip()

## The edge of the note: a thin border, and the floor's own weave along the bottom.
func _draw_frame() -> void:
	var ink: Color = Look.NOTES[game.view.floor_no].ink
	draw_rect(Rect2(7, 7, 1266, 706), Color(ink, 0.8), false, 2.0)
	draw_rect(Rect2(12, 12, 1256, 696), Color(ink, 0.4), false, 1.0)

func _draw_him() -> void:
	var run: RunState = game.run
	var f: int = game.view.floor_no
	var ink: Color = Look.NOTES[f].ink
	# which note this floor is, and what's odd about it
	var x := portrait.position.x + portrait.size.x + 12.0
	var worth: String = Look.NOTES[f].worth
	var big := 46 if worth.length() < 3 else 28
	var wide := Look.wide(Look.title, worth, big)
	var size_name := 24
	var room: float = {game.Phase.BUILD: _mid - 180.0, game.Phase.WATCH: 502.0}.get(game.phase, 860.0) - x - wide - 18.0
	var dept: Dictionary = Defs.DEPTS[game.view.dept]
	var title: String = dept.name
	var second := ""
	if Look.wide(Look.number, title, 17) > room:       # a long name takes two lines before it takes small print
		second = title.get_slice(" ", title.get_slice_count(" ") - 1)
		title = title.trim_suffix(" " + second)
	while maxf(Look.wide(Look.number, title, size_name), Look.wide(Look.number, second, size_name)) > room: size_name -= 1
	var drop := 0.0
	if game.phase == game.Phase.WATCH:
		# The picture moves behind this one too, so it's on a slip of its own, tucked in behind his portrait.
		var long := maxf(maxf(Look.wide(Look.number, title, size_name), Look.wide(Look.number, second, size_name)), Look.wide(Look.hand, dept.rule_name, 17))
		var slip := Rect2(x - 60.0, 15, wide + long + 96.0, 58.0 + (28.0 if second != "" else 0.0) + (4.0 if dept.rule_name != "" else -8.0))
		if second == "" and dept.rule_name != "": slip.size.y = 74.0
		elif second != "" and dept.rule_name != "": slip.size.y = 88.0
		draw_rect(slip, Look.PAPER_LIGHT)
		draw_rect(slip, Look.INK, false, 1.5)
	_halo(Look.title, Vector2(x + 4, 62 - (46 - big) / 3.0), worth, big, ink)
	if second != "":
		drop = 14.0
		_halo(Look.number, Vector2(x + wide + 18, 68), second, size_name, Look.INK)
	_halo(Look.number, Vector2(x + wide + 18, 54 - drop), title, size_name, Look.INK)
	if game.phase == game.Phase.WATCH and dept.rule_name != "": _halo(Look.hand, Vector2(x + wide + 18, 78 + drop), dept.rule_name, 17, Look.INK)
	# his money, which is his health
	var low: bool = game.sim != null and game.sim.coins <= Defs.DESPERATE_AT
	var size := int(60 + 16 * _hit)
	var words := str(roundi(_shown_coins))
	var half := Look.wide(Look.number, words, size) * 0.5
	if game.phase == game.Phase.REPORT:
		_draw_till(1258.0)
		return
	if game.phase == game.Phase.WATCH:
		# While the picture moves behind it, his total sits on a strip of till roll hanging from the top.
		# It rolls further out when there's something to count.
		_hang_strip(640.0, 102.0 + 76.0 * smoothstep(0.0, 1.0, men.open))
		if men.open > 0.95: men.draw(self, Vector2(640, 142), game.sim.called)
	elif game.phase == game.Phase.BUILD and men.open > 0.0:
		# The practice runs get a strip of their own, next to what he's got and what the gate wants.
		_hang_strip(970.0, 98.0 * smoothstep(0.0, 1.0, men.open))
		if men.open > 0.95: men.draw(self, Vector2(970, 60), game.practice.call)
	Look.coin(self, Vector2(_mid - half - 8, 44), 19 + 4 * _hit, cos(_roll * 5.0) if low else 1.0)
	_halo(Look.number, Vector2(_mid + 18, 66), words, size, Look.INK, 1)
	var more: int = maxi(0, game.view.gate_total - game.view.gate_paid)
	var caption: String = Story.UI.gate_wants % more
	if game.phase == game.Phase.BUILD: _halo(Look.hand, Vector2(_mid - half - 34, 58), "He's got", 21, Look.INK, 2)
	if game.phase == game.Phase.BUILD and calls.bait.is_hovered():
		# Leaning on Bait: do the sum for them.
		var spare: int = run.coins("bait") * (2 if run.theirs.has("loophole") else 1) - more
		caption = "%d short at best" % -spare if spare < 0 else "%d to spare at best" % spare
	if more > 0: _halo(Look.hand, Vector2(_mid, 92), caption, 19, Look.INK, 1)
	_draw_till(1258.0)

## A strip of till roll hanging from the top, torn off at `foot`.
func _hang_strip(mid: float, foot: float) -> void:
	var strip := PackedVector2Array([Vector2(mid - 124, -4), Vector2(mid + 124, -4), Vector2(mid + 124, foot)])
	for i in 24: strip.append(Vector2(mid + 124 - (i + 1) * 248.0 / 25.0, foot + (6 if i % 2 == 0 else 0)))
	strip.append(Vector2(mid - 124, foot))
	draw_colored_polygon(strip, Look.PAPER_LIGHT)
	Look.outline(self, strip, Look.INK, 1.5)

## Words straight on the picture, with a little bare paper left round them.
func _halo(font: Font, at: Vector2, s: String, size: int, color: Color, align := 0) -> void:
	var w := Look.wide(font, s, size)
	draw_string_outline(font, at - Vector2(w * align * 0.5, 0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 10, Look.PAPER)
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
	var tag := Look.wide(Look.hand, Story.UI.your_money, 17)
	if game.phase == game.Phase.WATCH:
		draw_rect(Rect2(right - tag - 12, case.end.y, tag + 12, 26), Look.PAPER_LIGHT)
		draw_rect(Rect2(right - tag - 12, case.end.y, tag + 12, 26), Look.INK, false, 1.2)
	Look.text(self, Look.hand, Vector2(right - 6 if game.phase == game.Phase.WATCH else right, case.end.y + 19), Story.UI.your_money, 17, Look.INK, 2)

func _draw_build() -> void:
	var run: RunState = game.run
	var kind: String = game.view.ghost
	for c in cards: if c.is_hovered(): kind = c.kind
	var y := 312.0
	if kind != "":
		var info: Dictionary = Defs.TOOLS[kind]
		Look.text(self, Look.head, Vector2(24, y), info.name, 20, Look.INK)
		y = Look.block(self, Look.body, Vector2(24, y + 24), info.does, 236, 16, Look.INK)
		Look.block(self, Look.hand, Vector2(24, y + 8), info.tip, 236, 17, Look.INK)
	else:
		var hint := Story.hint(run)
		if hint == "": hint = run.here().rule_text
		if hint != "": Look.block(self, Look.body, Vector2(24, y), hint, 220, 16, Look.INK)
	_draw_notice(run)
	_draw_price_list(Rect2(16, 460, 260, 242))
	_draw_policies(Vector2(1252, 110))
	_draw_moves(Vector2(1256, 420 if run.calls().size() > 1 else 520), true)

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
	draw_set_transform(Vector2(262, 92 - 60.0 * pow(1.0 - k, 2.0)), -0.035 + 0.12 * pow(1.0 - k, 2.0))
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

## The shop is a price list, pinned up by one corner that has started to curl.
func _draw_price_list(r: Rect2) -> void:
	var curl := 24.0
	var sheet := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y + 3), Vector2(r.end.x - 1, r.end.y - curl), Vector2(r.end.x - curl, r.end.y), Vector2(r.position.x + 2, r.end.y - 2)])
	var under := PackedVector2Array()
	for p in sheet: under.append(p + Vector2(7, 7))
	Look.hatch(self, under, 0.5, Color(Look.INK, 0.75), 3.0, -0.5)
	draw_colored_polygon(sheet, Look.PAPER_LIGHT)
	Look.outline(self, sheet, Look.INK, 1.5)
	var fold := PackedVector2Array([Vector2(r.end.x - 1, r.end.y - curl), Vector2(r.end.x - curl, r.end.y), Vector2(r.end.x - curl - 3, r.end.y - curl - 4)])
	draw_colored_polygon(fold, Look.PAPER_DARK)
	Look.outline(self, fold, Look.INK, 1.5)
	Look.text(self, Look.number, Vector2(r.position.x + 14, r.position.y + 33), Story.UI.shop, 24, Look.INK)
	draw_line(Vector2(r.position.x + 14, r.position.y + 41), Vector2(r.end.x - 14, r.position.y + 42), Look.INK, 1.5, true)
	var rent: int = game.run.rent()
	if rent > 0:
		Look.text(self, Look.hand, Vector2(r.position.x + 48, r.end.y - 9), "Rent, every attempt", 16, Look.INK)
		Look.text(self, Look.number, Vector2(r.end.x - 34, r.end.y - 8), str(rent), 16, Look.INK, 2)
	var pin := Vector2(r.get_center().x + 40, r.position.y + 12)
	draw_circle(pin + Vector2(4, 5), 7.0, Color(Look.INK, 0.35), true, -1.0, true)
	draw_circle(pin, 8.0, Look.INK, true, -1.0, true)
	draw_circle(pin, 6.0, Look.GOLD, true, -1.0, true)
	draw_circle(pin - Vector2(2, 2), 2.0, Look.GOLD_LIGHT, true, -1.0, true)

func _draw_watch() -> void:
	if game.sim.called == "hold": card.draw(self)
	_draw_policies(Vector2(1252, 110))
	_draw_moves(Vector2(1256, 636), false)
	_draw_receipt()
	# the speed, on a strip torn off the till roll
	var strip := PackedVector2Array([Vector2(966, 654), Vector2(1262, 652)])
	for i in 7: strip.append(Vector2(1262 + (5 if i % 2 else 0), 652 + i * 8))
	strip.append_array([Vector2(1262, 702), Vector2(966, 703)])
	for i in 6: strip.append(Vector2(966 - (5 if i % 2 == 0 else 0), 698 - i * 8))
	draw_colored_polygon(strip, Look.PAPER_LIGHT)
	Look.outline(self, strip, Look.INK, 1.5)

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
		if info.rarity == PowerUps.EPIC: draw_rect(Rect2(r.end.x - 11, r.position.y, 4, r.size.y), Color("aab4ba"))
		Vignettes.small(self, ids[i], r.get_center(), 27.0)
		if ups[ids[i]] > 1:
			draw_circle(r.end - Vector2(3, 3), 9.0, Look.INK, true, -1.0, true)
			Look.text(self, Look.head, r.end - Vector2(3, -2), str(ups[ids[i]]), 14, Look.PAPER_LIGHT, 1)
		_hover(ids[i], r)

## What he can do, and what stops it. His things are in color.
func _draw_moves(at: Vector2, detail: bool) -> void:
	var run: RunState = game.run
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
	if detail and ids.size() > 0: Look.text(self, Look.hand, Vector2(at.x, at.y - ((ids.size() - 1) / 5 + 1) * (CHIP + 7.0) - 3.0), Story.UI.his_cards, 17, Look.INK, 2)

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
	if not mine and Defs.MOVES.has(_tip): words = "%s %s: %s." % [Defs.MOVES[_tip].does, Story.UI.beaten_by, Defs.TOOLS[Defs.MOVES[_tip].beaten_by].name]
	var r := Rect2(_tip_at, Vector2(286, 66 + Look.body.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, 260, 16).y))
	Look.slip(self, r, Look.INK if mine else Look.COURIER)
	Look.text(self, Look.head, r.position + Vector2(14, 30), info.name + (" x%d" % held if held > 1 else ""), 19, Look.INK)
	Look.block(self, Look.body, r.position + Vector2(14, 54), words, 260, 16, Look.INK)

# --- The receipt ---------------------------------------------------------------

## What each trap has taken so far, as rows of [icon, label, amount].
func _rows() -> Array:
	var sum := {}
	for tool in game.sim.tools: if tool.taken > 0: sum[tool.kind] = sum.get(tool.kind, 0) + tool.taken
	var out := []
	for kind in Defs.TOOL_ORDER: if sum.has(kind): out.append([kind, Defs.TOOLS[kind].name, sum[kind]])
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
	Look.text(self, Look.body, Vector2(x0 + 26, y), row[1], 16, Look.INK)
	Look.text(self, Look.number, Vector2(x1, y), str(row[2]), 17, Look.INK, 2)

# --- The report ------------------------------------------------------------------

## A letter he never got. You don't get to read it, only what's written on the outside.
func _draw_returned(outside: String) -> void:
	var k := clampf((_roll - 2.2) * 2.2, 0.0, 1.0)      # once you've read the rest
	if k <= 0.0: return
	var size := Vector2(430, 236)
	draw_set_transform(Vector2(268, 566 + 420.0 * pow(1.0 - k, 3.0)), -0.05)
	var r := Rect2(-size * 0.5, size)
	Look.hatch(self, Look.shape_of(Rect2(r.position + Vector2(7, 9), r.size)), 0.5, Color(Look.INK, 0.7), 3.4, -0.5)
	draw_rect(r, Color("fffaf0"))
	for i in 24:
		var c := Color("35506b") if i % 2 else Look.COURIER
		var x := r.position.x + 5 + i * (r.size.x - 6) / 24.0
		for y in [r.position.y + 4, r.end.y - 11]: draw_colored_polygon(PackedVector2Array([Vector2(x + 3, y), Vector2(x + 12, y), Vector2(x + 9, y + 7), Vector2(x, y + 7)]), c)
	draw_rect(r, Look.INK, false, 1.5)
	var typed := outside.ends_with("R.")
	var hand: Font = LetterView.HANDS["" if typed else "Dot"]
	var ink := Color("2a2622") if typed else Color("2b4a8c")
	Look.text(self, hand, Vector2(4, -14), "Lyle", 34 if typed else 60, ink)
	Look.text(self, hand, Vector2(4, 18), "at The Company", 21 if typed else 34, ink)
	var by := "R." if typed else "Dot"
	var note := outside.trim_suffix(by).strip_edges()
	var big := 19 if typed else 29
	while big > (15 if typed else 22) and Look.wide(hand, note, big) > r.size.x - 44.0: big -= 1
	var fits := Look.wide(hand, note, big) <= r.size.x - 44.0
	Look.block(self, hand, Vector2(r.position.x + 22, 66 if fits else 54), note, r.size.x - 44.0, big, ink)
	Look.text(self, hand, Vector2(r.end.x - 26, 94), by, 21 if typed else 34, ink, 2)
	var stamp := Rect2(r.end.x - 70, r.position.y + 22, 48, 58)
	draw_rect(stamp, Color("6fae8d"))
	draw_rect(stamp.grow(-4), Look.PAPER_LIGHT, false, 1.5)
	Look.coin(self, stamp.get_center(), 11)
	draw_rect(stamp, Look.INK, false, 1.2)
	# and the Company's stamp over the top of it
	var hit := clampf((_roll - 2.95) * 7.0, 0.0, 1.0)
	if hit > 0.0:
		if not _stamped and hit >= 1.0:
			_stamped = true
			game.sound.play("returned")
			game.jolt(0.35)
		draw_set_transform(Vector2(162, 520), -0.17, Vector2.ONE * lerpf(1.9, 1.0, hit * hit))
		var words: String = "RETURNED"
		var w := Look.wide(Look.number, words, 32)
		var dark := Color(Look.INK, 0.88 * hit)
		draw_rect(Rect2(-w * 0.5 - 16, -29, w + 32, 52), dark, false, 4.0)
		draw_rect(Rect2(-w * 0.5 - 10, -23, w + 20, 40), dark, false, 1.5)
		Look.text(self, Look.number, Vector2(0, 9), words, 32, dark, 1)
	draw_set_transform(Vector2.ZERO)

func _draw_report() -> void:
	var out: Dictionary = game.run.result
	if out.is_empty(): return
	var drop := (1.0 - pow(1.0 - clampf(_roll * 2.6, 0.0, 1.0), 3.0) - 1.0) * 660.0
	next_btn.position.y = SLIP.end.y - 74 + drop
	var r := Rect2(SLIP.position + Vector2(0, drop), SLIP.size)
	if out.returned: _draw_returned(out.outside)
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
		Look.text(self, Look.hand, Vector2(past, y + 86), "He's %d now." % game.run.age(), 22, Look.INK)
		y += 100.0
	if out.line == "He gave it %s." % Story.years(out.years): y += 26.0       # that's the big number
	else: y = Look.block(self, Look.body, Vector2(x, y + 22), out.line, wide, 17, Look.INK) + 10.0
	if out.says != "":
		draw_rect(Rect2(x, y - 13, 4, 22), Look.COURIER)
		y = Look.block(self, Look.hand, Vector2(x + 14, y + 4), out.says, wide - 14, 20, Look.COURIER.darkened(0.12)) - 8.0
	Look.weave(self, Vector2(x, y), Vector2(right, y), 9.0, Color(Look.INK, 0.6))
	y += 32.0
	var total := 0
	var rows := _rows()
	if out.bounty > 0: rows.append(["", Story.UI.bounty, out.bounty])
	var step := minf(28.0, (next_btn.position.y - 30.0 - y) / maxf(1.0, rows.size()))      # a long receipt closes up
	for row in rows:
		_receipt_line(row, x, right, y)
		total += row[2]
		y += step
	draw_rect(Rect2(x, y - 16, wide, 2.0), Look.INK)
	y += 16.0
	Look.text(self, Look.head, Vector2(x, y), Story.UI.total, 20, Look.INK)
	var sum := str(total)
	Look.text(self, Look.number, Vector2(right, y + 2), sum, 28, Look.INK, 2)
	Look.coin(self, Vector2(right - Look.wide(Look.number, sum, 28) - 18, y - 8), 11)
	if out.advice != "":
		var tall := Look.hand.get_multiline_string_size(out.advice, HORIZONTAL_ALIGNMENT_LEFT, wide, 16).y
		if y + 16.0 + tall < next_btn.position.y: Look.block(self, Look.hand, Vector2(x, y + 34), out.advice, wide, 16, Look.INK)
