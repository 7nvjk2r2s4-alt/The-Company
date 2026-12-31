class_name Panels
extends Control
## The top bar and the control desk under the floor.

signal pick_started(kind: String)
signal play_pressed
signal choice_made(kind: String)
signal next_pressed
signal speed_chosen(n: int)

const DESK := Rect2(0, 496, 1280, 224)
const RIGHT_X := 836.0

var game: Node
var cards: Array[ToolCard] = []
var choices: Array[ToolCard] = []
var play_btn: Button
var next_btn: Button
var speed_btns: Array[Button] = []
var used := {}          # move -> flash
var headline := ""
var headline_color := Look.TEXT
var insight := ""
var _shown_coins := 0.0
var wide := true       # overhead view: the floor fills the screen and the panels sit in its corners

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in Defs.TOOL_ORDER.size():
		var c := ToolCard.new(Defs.TOOL_ORDER[i])
		c.position = Vector2(40 + i * 156, 510)
		c.size = Vector2(148, 194)
		c.button_down.connect(func(): if c.count > 0: pick_started.emit(c.kind))
		add_child(c)
		cards.append(c)
	play_btn = _button("Press play", Rect2(RIGHT_X, 652, 404, 52), true)
	play_btn.pressed.connect(func(): play_pressed.emit())
	next_btn = _button("Try again", Rect2(RIGHT_X, 652, 404, 52), true)
	next_btn.pressed.connect(func(): next_pressed.emit())
	var labels := ["Pause", "1x", "2x", "4x"]
	for i in 4:
		var b := _button(labels[i], Rect2(RIGHT_X + i * 103, 652, 95, 52), false)
		b.pressed.connect(func(): speed_chosen.emit([0, 1, 2, 4][i]))
		speed_btns.append(b)

## Moves everything to suit the view. The side view keeps its desk along the bottom.
func arrange(is_wide: bool) -> void:
	wide = is_wide
	for i in cards.size():
		cards[i].row = wide
		cards[i].position = Vector2(24, 486 + i * 44) if wide else Vector2(40 + i * 156, 510)
		cards[i].size = Vector2(238, 40) if wide else Vector2(148, 194)
	var main := Rect2(952, 652, 304, 52) if wide else Rect2(RIGHT_X, 652, 404, 52)
	for b in [play_btn, next_btn]:
		b.position = main.position
		b.size = main.size
	for i in 4:
		speed_btns[i].position = Vector2(main.position.x + i * (main.size.x + 8.0) / 4.0, 652)
		speed_btns[i].size = Vector2(main.size.x / 4.0 - 6.0, 52)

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

func show_choices(kinds: Array) -> void:
	for c in choices: c.queue_free()
	choices.clear()
	for i in kinds.size():
		var c := ToolCard.new(kinds[i], true)
		c.position = Vector2((852.0 if wide else RIGHT_X) + i * 137, 612)
		c.size = Vector2(130, 92)
		c.pressed.connect(func(): choice_made.emit(c.kind))
		add_child(c)
		choices.append(c)

func _process(delta: float) -> void:
	var build: bool = game.phase == game.Phase.BUILD
	var watch: bool = game.phase == game.Phase.WATCH
	var report: bool = game.phase == game.Phase.REPORT
	for c in cards:
		c.visible = build
		c.count = game.stock_left(c.kind)
	play_btn.visible = build
	next_btn.visible = report and choices.is_empty()
	for i in 4:
		speed_btns[i].visible = watch
		var on: bool = (i == 0 and game.paused) or (i > 0 and not game.paused and game.speed == [0, 1, 2, 4][i])
		for s in ["font_color", "font_hover_color"]: speed_btns[i].add_theme_color_override(s, Look.GOLD if on else Look.TEXT)
	for c in choices: c.visible = report
	for k in used: used[k] = maxf(0.0, used[k] - delta * 1.2)
	var target: float = game.sim.coins if game.sim else game.plan.coins_for(game.attempt)
	_shown_coins = lerpf(_shown_coins, target, minf(1.0, delta * 14.0))
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(0, 0, 1280, 98), Color(Look.PANEL, 0.9 if wide else 1.0))
	draw_rect(Rect2(0, 97, 1280, 2), Look.EDGE.darkened(0.4))
	if not wide:
		draw_rect(DESK, Look.PANEL)
		draw_rect(Rect2(0, 495, 1280, 2), Look.EDGE.darkened(0.4))
	Look.text(self, Look.head, Vector2(40, 46), "The Courier, 22", 30, Look.TEXT)
	Look.text(self, Look.body, Vector2(40, 74), "Attempt %d" % game.attempt, 18, Look.MUTED)
	Look.text(self, Look.body, Vector2(130, 74), "M: sound %s    V: %s" % ["off" if game.sound.muted else "on", "side view" if wide else "overhead view"], 16, Look.MUTED)
	var coins := roundi(_shown_coins)
	var low: bool = game.sim != null and game.sim.coins <= Defs.DESPERATE_AT
	Look.coin(self, Vector2(588, 40), 17)
	Look.text(self, Look.mono, Vector2(614, 56), str(coins), 42, Look.ALERT if low else Look.GOLD)
	var under := "Needs %d for the toll" % Defs.TOLL
	if game.sim and game.sim.paid > 0: under = "Paid %d of %d" % [game.sim.paid, Defs.TOLL]
	Look.text(self, Look.body, Vector2(640, 82), under, 18, Look.MUTED, 1)
	Look.text(self, Look.head, Vector2(1240, 46), "Caught %d    Escaped %d" % [game.caught, game.escaped], 22, Look.TEXT, 2)
	if wide:
		_draw_corners()
		return

	if game.phase == game.Phase.BUILD:
		_draw_moves(RIGHT_X, 526, true)
		if game.layout.is_empty() and game.view.ghost == "":
			Look.text(self, Look.head, Vector2(640, 134), "Drag a tool into a room. Their moves are listed below.", 20, Look.TEXT, 1)
	else:
		_draw_tally()
		if game.phase == game.Phase.WATCH: _draw_moves(RIGHT_X, 526, false)
		else:
			Look.text(self, Look.head, Vector2(RIGHT_X, 536), headline, 28, headline_color)
			draw_multiline_string(Look.body, Vector2(RIGHT_X, 560), insight, HORIZONTAL_ALIGNMENT_LEFT, 404, 17, 4, Look.TEXT)

## The overhead layout: tools bottom left, moves bottom right, help top left.
func _draw_corners() -> void:
	Look.coin(self, game.view.vault_at, 9)
	Look.text(self, Look.body, Vector2(1108, 80), "Your vault", 16, Look.MUTED)
	Look.text(self, Look.mono, Vector2(1240, 81), str(game.view.vault), 20, Look.GOLD, 2)
	if game.phase == game.Phase.BUILD:
		var kind: String = game.view.ghost
		for c in cards: if c.is_hovered(): kind = c.kind
		if kind == "":
			Look.text(self, Look.head, Vector2(24, 132), "Drag a tool into a room.", 20, Look.TEXT)
			draw_multiline_string(Look.body, Vector2(24, 156), "The number on the floor is the chance they walk through that room. They prefer the door that looks cheaper.", HORIZONTAL_ALIGNMENT_LEFT, 290, 16, 5, Look.MUTED)
		else:
			var info: Dictionary = Defs.TOOLS[kind]
			Look.text(self, Look.head, Vector2(24, 132), info.name, 20, Look.TOOL_COLOR[kind])
			draw_multiline_string(Look.body, Vector2(24, 156), info.does, HORIZONTAL_ALIGNMENT_LEFT, 270, 16, 3, Look.TEXT)
			Look.text(self, Look.head, Vector2(24, 204), info.tip, 16, Look.TOOL_COLOR[kind])
		_draw_moves_short(952, 640.0 - game.moves.size() * 28.0, true)
	elif game.phase == game.Phase.WATCH:
		var h: float = game.moves.size() * 28.0 + 42.0
		_plate(Rect2(940, 644 - h, 328, h + 68))
		_draw_moves_short(952, 640.0 - game.moves.size() * 28.0, false)
		_draw_tally_short(24, 700)
	else:
		_plate(Rect2(840, 110, 428, 602))
		Look.text(self, Look.head, Vector2(860, 154), headline, 32, headline_color)
		draw_multiline_string(Look.body, Vector2(860, 186), insight, HORIZONTAL_ALIGNMENT_LEFT, 390, 18, 7, Look.TEXT)
		_draw_tally_short(860, 584 if choices.size() > 0 else 624)

func _plate(r: Rect2) -> void:
	draw_rect(r, Color(Look.INK, 0.78))
	draw_rect(r, Color(Look.EDGE, 0.5), false, 1.0)

func _draw_moves_short(x: float, y: float, detail: bool) -> void:
	Look.text(self, Look.head, Vector2(x, y - 6), "What they can do", 18, Look.MUTED)
	if detail: Look.text(self, Look.body, Vector2(x + 304, y - 6), "Beaten by", 16, Look.MUTED, 2)
	for i in game.moves.size():
		var m: String = game.moves[i]
		var info: Dictionary = Defs.MOVES[m]
		var yy: float = y + 22 + i * 28.0
		var f: float = used.get(m, 0.0)
		var ready_now: bool = game.sim == null or game.sim.cooldowns[m] <= 0.0
		var col := Look.TEXT if ready_now else Look.MUTED.darkened(0.25)
		if f > 0.0: draw_rect(Rect2(x - 6, yy - 20, 316, 27), Color(Look.GOLD, 0.35 * f))
		Look.move_icon(self, m, Vector2(x + 10, yy - 6), 20, col)
		Look.text(self, Look.head, Vector2(x + 30, yy), info.name, 18, col)
		if detail:
			var by: String = info.beaten_by
			Look.text(self, Look.head, Vector2(x + 278, yy), Defs.TOOLS[by].name, 16, Look.TOOL_COLOR[by], 2)
			Look.tool_icon(self, by, Vector2(x + 293, yy - 6), 20, Look.TOOL_COLOR[by])
		else: Look.text(self, Look.body, Vector2(x + 304, yy), info.does.trim_suffix("."), 14, col, 2)

## Coins taken by each tool, stacked upward from a bottom line.
func _draw_tally_short(x: float, bottom: float) -> void:
	var rows := {}
	for tool in game.sim.tools:
		if not tool.kind in ["loan", "paperwork"]: rows[tool.kind] = rows.get(tool.kind, 0) + tool.taken
	if rows.is_empty(): return
	var most := 30.0
	for kind in rows: most = maxf(most, rows[kind])
	var top := bottom - rows.size() * 30.0
	if game.phase == game.Phase.WATCH: _plate(Rect2(x - 12, top - 32, 340, bottom - top + 44))
	Look.text(self, Look.head, Vector2(x, top - 8), "Coins you took", 18, Look.MUTED)
	var y := top + 22.0
	for kind in Defs.TOOL_ORDER:
		if not rows.has(kind): continue
		Look.tool_icon(self, kind, Vector2(x + 10, y - 6), 20, Look.TOOL_COLOR[kind])
		Look.text(self, Look.head, Vector2(x + 30, y), Defs.TOOLS[kind].name, 17, Look.TEXT)
		draw_rect(Rect2(x + 136, y - 13, 140, 14), Look.WALL)
		draw_rect(Rect2(x + 136, y - 13, 140.0 * rows[kind] / most, 14), Look.TOOL_COLOR[kind])
		Look.text(self, Look.mono, Vector2(x + 314, y), str(rows[kind]), 17, Look.TEXT, 2)
		y += 30.0

func _draw_moves(x: float, y: float, detail: bool) -> void:
	Look.text(self, Look.head, Vector2(x, y), "What they can do", 18, Look.MUTED)
	for i in game.moves.size():
		var m: String = game.moves[i]
		var info: Dictionary = Defs.MOVES[m]
		var yy: float = y + 28 + i * 28.0
		var f: float = used.get(m, 0.0)
		var ready_now: bool = game.sim == null or game.sim.cooldowns[m] <= 0.0
		var col := Look.TEXT if ready_now else Look.MUTED.darkened(0.25)
		if f > 0.0: draw_rect(Rect2(x - 6, yy - 20, 410, 27), Color(Look.GOLD, 0.35 * f))
		Look.move_icon(self, m, Vector2(x + 10, yy - 6), 20, col)
		Look.text(self, Look.head, Vector2(x + 30, yy), info.name, 18, col)
		Look.text(self, Look.body, Vector2(x + 118, yy), info.does, 16, Look.MUTED if detail else col)
		if detail: Look.tool_icon(self, info.beaten_by, Vector2(x + 392, yy - 6), 20, Look.TOOL_COLOR[info.beaten_by])
	if detail:
		Look.text(self, Look.body, Vector2(x + 404, y), "Beaten by", 16, Look.MUTED, 2)

func _draw_tally() -> void:
	Look.text(self, Look.head, Vector2(40, 526), "Coins you took", 18, Look.MUTED)
	var rows := {}
	for tool in game.sim.tools:
		if not rows.has(tool.kind): rows[tool.kind] = {"n": 0, "blocked": 0, "missed": 0}
		rows[tool.kind].n += tool.taken
		rows[tool.kind].blocked += tool.blocked
		rows[tool.kind].missed += tool.missed
	var most := 60.0
	for kind in rows: most = maxf(most, rows[kind].n)
	var y := 556.0
	for kind in Defs.TOOL_ORDER:
		if not rows.has(kind): continue
		var row: Dictionary = rows[kind]
		var col: Color = Look.TOOL_COLOR[kind]
		Look.tool_icon(self, kind, Vector2(52, y - 6), 22, col)
		Look.text(self, Look.head, Vector2(74, y), Defs.TOOLS[kind].name, 18, Look.TEXT)
		var note := ""
		if kind == "loan": note = "Highest Debt: %d, so charges grew by up to %d%%" % [roundi(game.sim.peak_debt), roundi(game.sim.peak_debt * Defs.DEBT_BONUS * 100)]
		elif kind == "paperwork": note = "Slows them down"
		else:
			var w: float = 300.0 * row.n / most
			draw_rect(Rect2(196, y - 14, 300, 16), Look.WALL)
			draw_rect(Rect2(196, y - 14, w, 16), col)
			Look.text(self, Look.mono, Vector2(546, y), str(row.n), 18, Look.TEXT, 2)
			if row.blocked > 0: note = "%d covered by Insurance" % row.blocked
			if row.missed > 0: note = "%d missed" % row.missed
		Look.text(self, Look.body, Vector2(196 if kind in ["loan", "paperwork"] else 566, y), note, 16, Look.MUTED)
		y += 34.0
	if rows.is_empty(): Look.text(self, Look.body, Vector2(40, 556), "Nothing. The floor was empty.", 18, Look.MUTED)
