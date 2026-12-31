class_name Panels
extends Control
## The top bar, the shop, both sides' power-ups, and the report.

signal pick_started(kind: String)
signal play_pressed
signal next_pressed
signal speed_chosen(n: int)

const RIGHT := 952.0
const CHIP := 38.0

var game: Node
var cards: Array[ToolCard] = []
var play_btn: Button
var next_btn: Button
var speed_btns: Array[Button] = []
var used := {}          # move or power-up -> flash
var headline := ""
var headline_color := Look.TEXT
var insight := ""
var earned := 0
var money_from := 0
var _shown_coins := 0.0
var _shown_money := 0.0
var _tip := ""          # the power-up under the mouse
var _tip_at := Vector2.ZERO

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in Defs.TOOL_ORDER.size():
		var c := ToolCard.new(Defs.TOOL_ORDER[i])
		c.position = Vector2(24, 486 + i * 44)
		c.size = Vector2(238, 40)
		c.button_down.connect(func(): pick_started.emit(c.kind))
		add_child(c)
		cards.append(c)
	play_btn = _button("Press play", Rect2(RIGHT, 652, 304, 52), true)
	play_btn.pressed.connect(func(): play_pressed.emit())
	next_btn = _button("Next", Rect2(RIGHT, 652, 304, 52), true)
	next_btn.pressed.connect(func(): next_pressed.emit())
	var labels := ["Pause", "1x", "2x", "4x"]
	for i in 4:
		var b := _button(labels[i], Rect2(RIGHT + i * 78, 652, 70, 52), false)
		b.pressed.connect(func(): speed_chosen.emit([0, 1, 2, 4][i]))
		speed_btns.append(b)

func _button(label: String, r: Rect2, main: bool) -> Button:
	var b := Button.new()
	b.text = label
	b.position = r.position
	b.size = r.size
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font", Look.head)
	b.add_theme_font_size_override("font_size", 24 if main else 20)
	var fill := Look.GOLD if main else Look.WALL
	var ink := Look.INK if main else Look.TEXT
	for s in ["normal", "hover", "pressed", "disabled"]:
		var box := StyleBoxFlat.new()
		box.bg_color = {"normal": fill, "hover": fill.lightened(0.18), "pressed": fill.darkened(0.2), "disabled": fill.darkened(0.6)}[s]
		box.set_corner_radius_all(3)
		b.add_theme_stylebox_override(s, box)
	for s in ["font_color", "font_hover_color", "font_pressed_color"]: b.add_theme_color_override(s, ink)
	add_child(b)
	return b

func _process(delta: float) -> void:
	var build: bool = game.phase == game.Phase.BUILD
	var watch: bool = game.phase == game.Phase.WATCH
	for c in cards:
		c.visible = build
		c.price = game.run.price(c.kind)
		c.affordable = game.run.money >= c.price
	play_btn.visible = build
	next_btn.visible = game.phase == game.Phase.REPORT or game.phase == game.Phase.ENDING
	for i in 4:
		speed_btns[i].visible = watch
		var on: bool = (i == 0 and game.paused) or (i > 0 and not game.paused and game.speed == [0, 1, 2, 4][i])
		for s in ["font_color", "font_hover_color"]: speed_btns[i].add_theme_color_override(s, Look.GOLD if on else Look.TEXT)
	for k in used: used[k] = maxf(0.0, used[k] - delta * 1.2)
	var target: float = game.sim.coins if game.sim else game.run.coins()
	_shown_coins = lerpf(_shown_coins, target, minf(1.0, delta * 14.0))
	var money: float = game.run.money + (game.view.vault if watch else 0)
	_shown_money = lerpf(_shown_money, money, minf(1.0, delta * 10.0))
	queue_redraw()

func _draw() -> void:
	_tip = ""
	_draw_top()
	match game.phase:
		game.Phase.BUILD: _draw_build()
		game.Phase.WATCH: _draw_watch()
		game.Phase.REPORT, game.Phase.ENDING: _draw_report()
	if game.phase != game.Phase.DRAFT:
		_draw_chips("Your power-ups", game.run.yours, Vector2(24, 262 if game.phase == game.Phase.BUILD else 132))
		if game.phase == game.Phase.BUILD or game.phase == game.Phase.WATCH:
			var theirs := {}
			for id in game.run.theirs: if not Defs.MOVES.has(id): theirs[id] = game.run.theirs[id]
			_draw_chips("Their power-ups", theirs, Vector2(1016, 132))
	if _tip != "": _draw_tip()

func _draw_top() -> void:
	var run: RunState = game.run
	var age: int = game.last_age if game.phase == game.Phase.WATCH else mini(run.age(), Defs.END_AGE)
	draw_rect(Rect2(0, 0, 1280, 98), Color(Look.PANEL, 0.92))
	draw_rect(Rect2(0, 97, 1280, 2), Look.EDGE.darkened(0.4))
	Look.text(self, Look.head, Vector2(24, 44), "The Courier, %d" % age, 30, Look.TEXT)
	var f := mini(game.view.floor_no, Defs.FLOORS.size() - 1)
	Look.text(self, Look.body, Vector2(24, 74), "Floor %d of %d: %s" % [f + 1, Defs.FLOORS.size(), Defs.FLOORS[f].name], 18, Look.MUTED)
	# how close you are to holding them for good
	var bar := Rect2(300, 34, 190, 8)
	draw_rect(bar, Look.WALL)
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * (age - Defs.START_AGE) / float(Defs.END_AGE - Defs.START_AGE), bar.size.y)), Look.TOOL_COLOR.loan)
	Look.text(self, Look.body, Vector2(300, 74), "Hold them until %d" % Defs.END_AGE, 16, Look.MUTED)
	var coins := roundi(_shown_coins)
	var low: bool = game.sim != null and game.sim.coins <= Defs.DESPERATE_AT
	Look.coin(self, Vector2(588, 40), 17)
	Look.text(self, Look.mono, Vector2(614, 56), str(coins), 42, Look.ALERT if low else Look.GOLD)
	Look.text(self, Look.body, Vector2(640, 82), "Gate: %d of %d" % [mini(game.view.gate_paid, game.view.gate_total), game.view.gate_total], 18, Look.MUTED, 1)
	Look.text(self, Look.body, Vector2(1100, 40), "Your money", 18, Look.MUTED, 2)
	Look.coin(self, game.view.vault_at, 13)
	Look.text(self, Look.mono, Vector2(1148, 46), str(roundi(_shown_money)), 30, Look.GOLD)
	Look.text(self, Look.body, Vector2(1256, 78), "M: sound %s    N: new run" % ("off" if game.sound.muted else "on"), 16, Look.MUTED, 2)

func _draw_build() -> void:
	var kind: String = game.view.ghost
	for c in cards: if c.is_hovered(): kind = c.kind
	var run: RunState = game.run
	if run.locks_left > 0 and kind == "":
		Look.text(self, Look.head, Vector2(24, 132), "Click a door to lock it for good.", 20, Look.RARITY[2])
		draw_multiline_string(Look.body, Vector2(24, 156), "Out of Order forces them the other way.", HORIZONTAL_ALIGNMENT_LEFT, 290, 16, 5, Look.MUTED)
	elif kind == "":
		Look.text(self, Look.head, Vector2(24, 132), "Buy a trap and drag it into a room.", 20, Look.TEXT)
		draw_multiline_string(Look.body, Vector2(24, 156), "The number on the floor is the chance they walk through that room. They prefer the door that looks cheaper.", HORIZONTAL_ALIGNMENT_LEFT, 290, 16, 5, Look.MUTED)
	else:
		var info: Dictionary = Defs.TOOLS[kind]
		Look.text(self, Look.head, Vector2(24, 132), info.name, 20, Look.TOOL_COLOR[kind])
		draw_multiline_string(Look.body, Vector2(24, 156), info.does, HORIZONTAL_ALIGNMENT_LEFT, 270, 16, 3, Look.TEXT)
		Look.text(self, Look.head, Vector2(24, 204), info.tip, 16, Look.TOOL_COLOR[kind])
	Look.text(self, Look.head, Vector2(24, 474), "Shop", 20, Look.GOLD)
	Look.text(self, Look.body, Vector2(262, 474), "Prices rise as you own more", 14, Look.MUTED, 2)
	_draw_moves(640.0 - _moves().size() * 28.0, true)

func _draw_watch() -> void:
	var h: float = _moves().size() * 28.0 + 42.0
	_plate(Rect2(940, 644 - h, 328, h + 68))
	_draw_moves(640.0 - _moves().size() * 28.0, false)
	_draw_tally(24, 700)

func _draw_report() -> void:
	_plate(Rect2(840, 110, 428, 602))
	Look.text(self, Look.head, Vector2(860, 154), headline, 32, headline_color)
	draw_multiline_string(Look.body, Vector2(860, 186), insight, HORIZONTAL_ALIGNMENT_LEFT, 390, 18, 9, Look.TEXT)
	var y := 186.0 + Look.body.get_multiline_string_size(insight, HORIZONTAL_ALIGNMENT_LEFT, 390, 18).y + 34.0
	if game.phase == game.Phase.ENDING:
		var run: RunState = game.run
		for line in [["Attempts", run.attempt - 1], ["Floors reached", mini(run.floor_no + (0 if run.lost() else 1), Defs.FLOORS.size())], ["Power-ups each", _count(run.yours)], ["Money left", run.money]]:
			Look.text(self, Look.body, Vector2(860, y), line[0], 20, Look.MUTED)
			Look.text(self, Look.mono, Vector2(1240, y), str(line[1]), 20, Look.GOLD, 2)
			y += 34.0
		return
	Look.text(self, Look.head, Vector2(860, y), "You earned", 20, Look.MUTED)
	Look.coin(self, Vector2(966, y - 6), 11)
	Look.text(self, Look.mono, Vector2(984, y + 2), str(earned), 24, Look.GOLD)
	_draw_tally(860, y + 52.0 + _tally().size() * 30.0)

func _count(ups: Dictionary) -> int:
	var n := 0
	for id in ups: n += ups[id]
	return n

func _plate(r: Rect2) -> void:
	draw_rect(r, Color(Look.INK, 0.78))
	draw_rect(r, Color(Look.EDGE, 0.5), false, 1.0)

func _moves() -> Array[String]: return FloorSim.moves_of(game.run.theirs)

func _draw_moves(y: float, detail: bool) -> void:
	Look.text(self, Look.head, Vector2(RIGHT, y - 6), "What they can do", 18, Look.MUTED)
	if detail: Look.text(self, Look.body, Vector2(RIGHT + 304, y - 6), "Beaten by", 16, Look.MUTED, 2)
	var list := _moves()
	for i in list.size():
		var m: String = list[i]
		var info: Dictionary = Defs.MOVES[m]
		var yy: float = y + 22 + i * 28.0
		var f: float = used.get(m, 0.0)
		var ready_now: bool = game.sim == null or game.sim.cooldowns[m] <= 0.0
		var col := Look.TEXT if ready_now else Look.MUTED.darkened(0.25)
		if f > 0.0: draw_rect(Rect2(RIGHT - 6, yy - 20, 316, 27), Color(Look.GOLD, 0.35 * f))
		Look.move_icon(self, m, Vector2(RIGHT + 10, yy - 6), 20, col)
		Look.text(self, Look.head, Vector2(RIGHT + 30, yy), info.name, 18, col)
		if detail:
			var by: String = info.beaten_by
			Look.text(self, Look.head, Vector2(RIGHT + 278, yy), Defs.TOOLS[by].name, 16, Look.TOOL_COLOR[by], 2)
			Look.tool_icon(self, by, Vector2(RIGHT + 293, yy - 6), 20, Look.TOOL_COLOR[by])
		else: Look.text(self, Look.body, Vector2(RIGHT + 304, yy), info.does.trim_suffix("."), 14, col, 2)

func _tally() -> Dictionary:
	var rows := {}
	for tool in game.sim.tools:
		if tool.taken > 0 or not tool.kind in ["loan", "paperwork"]: rows[tool.kind] = rows.get(tool.kind, 0) + tool.taken
	if game.sim.fee_taken > 0: rows["fee"] = game.sim.fee_taken
	return rows

## Coins taken by each trap, stacked upward from a bottom line.
func _draw_tally(x: float, bottom: float) -> void:
	var rows := _tally()
	if rows.is_empty(): return
	var most := 30.0
	for kind in rows: most = maxf(most, rows[kind])
	var top := bottom - rows.size() * 30.0
	if game.phase == game.Phase.WATCH: _plate(Rect2(x - 12, top - 32, 340, bottom - top + 44))
	Look.text(self, Look.head, Vector2(x, top - 8), "Coins you took", 18, Look.MUTED)
	var y := top + 22.0
	for kind in Defs.TOOL_ORDER + ["fee"]:
		if not rows.has(kind): continue
		var col: Color = Look.TOOL_COLOR.get(kind, Look.GOLD)
		Look.power_icon(self, kind if kind != "fee" else "coin", Vector2(x + 10, y - 6), 20, col)
		Look.text(self, Look.head, Vector2(x + 30, y), Defs.TOOLS[kind].name if kind != "fee" else "Power-ups", 17, Look.TEXT)
		draw_rect(Rect2(x + 136, y - 13, 140, 14), Look.WALL)
		draw_rect(Rect2(x + 136, y - 13, 140.0 * rows[kind] / most, 14), col)
		Look.text(self, Look.mono, Vector2(x + 314, y), str(rows[kind]), 17, Look.TEXT, 2)
		y += 30.0

## A small square for each power-up. Hover one to read it.
func _draw_chips(title: String, ups: Dictionary, at: Vector2) -> void:
	if ups.is_empty(): return
	if game.phase == game.Phase.WATCH:
		@warning_ignore("integer_division")
		_plate(Rect2(at + Vector2(-12, -24), Vector2(maxf(148.0, mini(ups.size(), 6) * (CHIP + 4) + 20), 44 + (ups.size() + 5) / 6 * (CHIP + 4))))
	Look.text(self, Look.head, at, title, 18, Look.MUTED)
	var ids := ups.keys()
	ids.sort_custom(func(a, b): return PowerUps.info(a).rarity > PowerUps.info(b).rarity)
	var mouse := get_local_mouse_position()
	for i in ids.size():
		@warning_ignore("integer_division")
		var r := Rect2(at + Vector2(i % 6 * (CHIP + 4), 12 + i / 6 * (CHIP + 4)), Vector2(CHIP, CHIP))
		var info := PowerUps.info(ids[i])
		var col := Look.RARITY[info.rarity]
		var f: float = used.get(ids[i], 0.0)
		draw_rect(r, Look.INK.lerp(col, 0.12 + f * 0.6))
		draw_rect(r, col, false, 2.0)
		Look.power_icon(self, info.icon, r.get_center(), 22, col.lightened(0.15))
		if ups[ids[i]] > 1:
			draw_rect(Rect2(r.end - Vector2(17, 16), Vector2(17, 16)), col)
			Look.text(self, Look.head, r.end - Vector2(8, 3), str(ups[ids[i]]), 15, Look.INK, 1)
		if r.has_point(mouse):
			_tip = ids[i]
			_tip_at = Vector2(clampf(r.position.x, 24, 1280 - 290), r.end.y + 8)

func _draw_tip() -> void:
	var info := PowerUps.info(_tip)
	var col := Look.RARITY[info.rarity]
	var held: int = game.run.yours.get(_tip, 0) + game.run.theirs.get(_tip, 0)
	var r := Rect2(_tip_at, Vector2(266, 104))
	draw_rect(r, Look.PANEL)
	draw_rect(r, col, false, 2.0)
	Look.text(self, Look.head, r.position + Vector2(12, 26), info.name + (" x%d" % held if held > 1 else ""), 20, Look.TEXT)
	Look.text(self, Look.body, r.position + Vector2(254, 26), PowerUps.RARITY[info.rarity].name, 15, col, 2)
	draw_multiline_string(Look.body, r.position + Vector2(12, 50), PowerUps.words(_tip, held - 1), HORIZONTAL_ALIGNMENT_LEFT, 244, 16, 3, Look.MUTED.lightened(0.2))
