class_name FloorView
extends Node2D
## Draws the floor, the tools, the subject and every coin. It never changes the rules:
## it reads a FloorSim and reacts to its events.

const CEIL := 168.0
const GROUND := 428.0
const PIPE_Y := 464.0
const BODY := 1.3                # how big the subject is drawn

var sim: FloorSim                 # null while building
var layout: Array = []            # what the player has placed
var hover := Vector2i(-1, -1)     # room, slot
var ghost := ""                   # tool being carried
var start_coins := 80
var time := 0.0
var vault := 0                    # coins that have rolled into the pipe
var chain := 0
var on_pipe_coin: Callable

var _chain_t := 0.0
var _coins: Array[Dictionary] = []
var _papers: Array[Dictionary] = []
var _pops: Array[Dictionary] = []
var _dust: Array[Dictionary] = []
var _trail: Array[Dictionary] = []
var _slam := {}                   # tool id -> {t, x}
var _pulse := {}                  # tool id -> 0..1 flash
var _phase := 0.0
var _sway := 0.0
var _hurt := 0.0
var _shield_pop := 0.0
var _end_t := 0.0
var _rng := RandomNumberGenerator.new()
var _glow: Texture2D
var _light: Node2D

func _ready() -> void:
	var g := Gradient.new()
	g.set_color(0, Color.WHITE); g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.35, Color(1, 1, 1, 0.35))
	var gt := GradientTexture2D.new()
	gt.gradient = g; gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5); gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 128; gt.height = 128
	_glow = gt
	_light = Node2D.new()
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_light.material = m
	add_child(_light)
	_light.draw.connect(_draw_light)

func reset(new_sim: FloorSim) -> void:
	sim = new_sim
	vault = 0; chain = 0; _end_t = 0.0; _hurt = 0.0; _sway = 0.0
	for list in [_coins, _papers, _pops, _dust, _trail]: list.clear()
	_slam.clear(); _pulse.clear()

# --- Reacting to the sim ----------------------------------------------------

func hand() -> Vector2: return Vector2(sim.x + 16.0, GROUND - 44.0)
func pile_top() -> Vector2: return Vector2(sim.x - 17.0, GROUND - 42.0 - _pile_height())
func _pile_height() -> float: return ceilf(sim.coins / 3.0) * 2.5 * BODY

func pop(p: Vector2, s: String, color: Color, size := 20) -> void:
	for q in _pops:
		if q.t < 0.25 and absf(q.p.x - p.x) < 60 and absf(q.p.y - p.y) < 20: p.y -= 22
	_pops.append({"p": p, "s": s, "c": color, "t": 0.0, "size": size})

## Words that rise from above the subject's head.
func say(s: String, color: Color, size := 20) -> void: pop(Vector2(sim.x, GROUND - 128.0), s, color, size)

func slot_at(p: Vector2) -> Vector2i:
	if p.y < CEIL or p.y > GROUND: return Vector2i(-1, -1)
	var r := floori((p.x - Defs.START_X) / Defs.ROOM_W)
	if r < 0 or r >= Defs.ROOMS: return Vector2i(-1, -1)
	return Vector2i(r, 0 if p.x < Defs.room_left(r) + Defs.ROOM_W * 0.5 else 1)

func slot_point(room: int, slot: int) -> Vector2: return Vector2(Defs.slot_x(room, slot), 300)

func aim(_dt: float, _phase_now: int, zoom: float, jolt: Vector2) -> void:
	var z := 1.0 + zoom * 0.28
	var focus := Vector2(clampf(sim.x if sim else 640.0, 200, 1080), GROUND)
	scale = Vector2(z, z)
	position = focus * (1.0 - z) + jolt

func flash(id: int) -> void: _pulse[id] = 1.0

func take(e: Dictionary) -> void:
	var kind: String = sim.tools[e.tool].kind
	flash(e.tool)
	chain += 1
	_chain_t = 1.1
	_hurt = minf(1.0, _hurt + 0.2 + e.n * 0.06)
	var top := pile_top()
	for i in e.n:
		var v := Vector2(_rng.randf_range(-130, 60), _rng.randf_range(-210, -70))
		if kind == "bill": v = Vector2(_rng.randf_range(-270, 270), _rng.randf_range(-360, -120))
		_coins.append({"p": top + Vector2(_rng.randf_range(-10, 10), _rng.randf_range(-4, 14)), "v": v, "t": 0.0,
			"spin": _rng.randf() * 6.0, "mode": 0, "b": 0})
	pop(top + Vector2(0, -18), "-%d" % e.n, Look.TOOL_COLOR[kind], 30 if e.n >= 6 else 20)

func earn() -> void:
	_coins.append({"p": hand() + Vector2(26, -6), "v": Vector2(-60, -190), "t": 0.0, "spin": 0.0, "mode": 1, "b": 0})

func pay() -> void:
	_coins.append({"p": hand(), "v": Vector2(150, -90), "t": 0.0, "spin": 0.0, "mode": 2, "b": 0})

func slam(e: Dictionary) -> void:
	_slam[e.tool] = {"t": 0.0, "x": e.x}
	flash(e.tool)
	for i in 14:
		_dust.append({"p": Vector2(e.x + _rng.randf_range(-34, 34), GROUND), "v": Vector2(_rng.randf_range(-150, 150), _rng.randf_range(-60, -8)), "t": 0.0})

func shield_break() -> void: _shield_pop = 1.0

func advance(dt: float, sim_dt: float) -> void:
	time += dt
	_chain_t -= sim_dt
	if _chain_t <= 0.0: chain = 0
	_hurt = maxf(0.0, _hurt - dt * 2.2)
	_shield_pop = maxf(0.0, _shield_pop - dt * 2.0)
	for k in _pulse: _pulse[k] = maxf(0.0, _pulse[k] - dt * 3.5)
	for k in _slam: _slam[k].t += sim_dt
	if sim:
		_phase += absf(sim.vel) * sim_dt * 0.13
		_sway = lerpf(_sway, clampf(sim.vel / 160.0, -0.5, 0.5) + sin(time * 2.1) * 0.03, minf(1.0, dt * 6.0))
		if sim.over: _end_t += dt
		if sim.dash_t > 0.0: _trail.append({"x": sim.x, "t": 0.0})
		for tool in sim.tools:
			if tool.kind == "paperwork" and tool.off <= 0.0 and tool.room == sim.room and sim.x > Defs.START_X and _papers.size() < 90 and _rng.randf() < sim_dt * 16.0:
				_papers.append({"p": Vector2(Defs.room_left(tool.room) + _rng.randf_range(16, Defs.ROOM_W - 16), CEIL + 12), "a": _rng.randf() * 6.0,
					"w": _rng.randf_range(-2, 2), "rest": GROUND - _rng.randf_range(0, 12), "s": _rng.randf_range(55, 95)})
	for p in _papers:
		if p.p.y < p.rest:
			p.p += Vector2(sin(time * 3.0 + p.w * 5.0) * 26.0, p.s) * sim_dt
			p.a += p.w * sim_dt
	for list in [_dust, _trail, _pops]:
		for i in range(list.size() - 1, -1, -1):
			var q: Dictionary = list[i]
			q.t += dt
			if q.has("v"): q.p += q.v * dt; q.v *= 1.0 - dt * 3.0
			if q.t > (1.1 if list == _pops else 0.45): list.remove_at(i)
	_advance_coins(maxf(sim_dt, dt * 0.35))
	queue_redraw()
	_light.queue_redraw()

func _advance_coins(dt: float) -> void:
	for i in range(_coins.size() - 1, -1, -1):
		var c := _coins[i]
		c.t += dt
		c.spin += dt * 9.0
		if c.mode == 0:
			c.v.y += 720.0 * dt
			c.p += c.v * dt
			if c.p.y > GROUND - 4.0 and c.t < 1.0 and c.v.y > 0:
				c.p.y = GROUND - 4.0
				c.v = Vector2(c.v.x * 0.6, -c.v.y * 0.42)
				c.b += 1
			c.p.x = clampf(c.p.x, 8.0, 1200.0)
			if c.t >= 1.0 and c.p.y > PIPE_Y:
				vault += 1
				_coins.remove_at(i)
				if on_pipe_coin.is_valid(): on_pipe_coin.call()
		else:
			var goal := pile_top() if c.mode == 1 else Vector2(gate_slot_x(), GROUND - 62.0)
			c.v = c.v.lerp((goal - c.p) * 9.0, minf(1.0, dt * 9.0))
			c.p += c.v * dt
			if c.t > 0.5 or c.p.distance_to(goal) < 7.0: _coins.remove_at(i)

# --- Drawing ----------------------------------------------------------------

func gate_slot_x() -> float: return Defs.room_right(Defs.ROOMS - 1) - 4.0

func _tools_now() -> Array:
	if sim: return sim.tools
	var out := []
	for i in layout.size():
		var p: Dictionary = layout[i]
		var sx := Defs.slot_x(p.room, p.slot)
		out.append({"id": i, "kind": p.kind, "room": p.room, "slot": p.slot, "x": sx, "fx": sx, "off": 0.0, "state": "idle", "following": false, "t": 0.0, "aim": 0.0})
	return out

func _lit(tool: Dictionary) -> bool:
	return sim != null and not sim.over and tool.off <= 0.0 and tool.room == sim.room and sim.x > Defs.START_X

func _draw() -> void:
	_draw_rooms()
	var tools := _tools_now()
	for tool in tools: _draw_tool_back(tool)
	if sim == null: _draw_slots()
	for p in _papers:
		draw_set_transform(p.p, p.a if p.p.y < p.rest else p.w * 0.2)
		draw_rect(Rect2(-7, -4.5, 14, 9), Look.PAPER.darkened(0.12 + absf(p.w) * 0.12))
		draw_line(Vector2(-4, 0), Vector2(4, 0), Look.PAPER.darkened(0.5), 1.0, true)
	draw_set_transform(Vector2.ZERO)
	_draw_gate()
	if sim: _draw_subject()
	else: _draw_person(Vector2(40, GROUND), 0.0, start_coins, false)
	for tool in tools: _draw_tool_front(tool)
	for d in _dust: draw_circle(d.p, 3.0 + d.t * 16.0, Color(Look.PAPER, 0.25 * (1.0 - d.t / 0.45)), true, -1.0, true)
	for c in _coins: Look.coin(self, c.p, 5.0, cos(c.spin))
	_draw_pipe()
	for q in _pops:
		var a := clampf((1.1 - q.t) * 3.0, 0.0, 1.0)
		var grow := 1.0 + 0.5 * maxf(0.0, 1.0 - q.t * 8.0)
		var at: Vector2 = q.p + Vector2(0, -34.0 * (1.0 - pow(1.0 - minf(q.t, 1.0), 3)))
		at.x = clampf(at.x, 50, 1220)
		draw_string_outline(Look.head, at - Vector2(Look.head.get_string_size(q.s, HORIZONTAL_ALIGNMENT_LEFT, -1, int(q.size * grow)).x * 0.5, 0), q.s, HORIZONTAL_ALIGNMENT_LEFT, -1, int(q.size * grow), 6, Color(Look.INK, a))
		Look.text(self, Look.head, at, q.s, int(q.size * grow), Color(q.c, a), 1)

func _draw_rooms() -> void:
	draw_rect(Rect2(-200, 96, 1700, 420), Look.INK)
	draw_rect(Rect2(8, CEIL, Defs.START_X - 8, GROUND - CEIL), Look.WALL.darkened(0.25))
	Look.text(self, Look.body, Vector2(36, CEIL + 24), "START", 14, Look.MUTED, 1)
	for r in Defs.ROOMS:
		var l := Defs.room_left(r)
		var here := sim != null and sim.room == r and sim.x > Defs.START_X
		draw_rect(Rect2(l, CEIL, Defs.ROOM_W, GROUND - CEIL), Look.WALL_LIT if here else Look.WALL)
		draw_rect(Rect2(l, GROUND - 46, Defs.ROOM_W, 46), Color(0, 0, 0, 0.18))
		for i in 3:
			draw_rect(Rect2(l + 14 + i * 62, CEIL + 34, 54, 150), Color(1, 1, 1, 0.018))
		Look.text(self, Look.mono, Vector2(l + Defs.ROOM_W * 0.5, CEIL + 118), str(r + 1), 64, Color(1, 1, 1, 0.05), 1)
	draw_rect(Rect2(Defs.room_right(4), CEIL, 200, GROUND - CEIL), Look.WALL.darkened(0.25))
	draw_rect(Rect2(-200, CEIL - 10, 1700, 10), Look.EDGE)
	draw_rect(Rect2(-200, GROUND, 1700, 8), Look.EDGE)
	for r in Defs.ROOMS - 1:
		var dx := Defs.room_right(r)
		var open: float = sim.doors[r] if sim else 0.0
		var h := GROUND - CEIL
		draw_rect(Rect2(dx - 5, CEIL, 10, h - 92), Look.EDGE.darkened(0.25))
		var lift := 92.0 * (1.0 if open >= 1.0 else open * 0.16)
		draw_rect(Rect2(dx - 4, GROUND - 92, 8, 92 - lift), Look.EDGE)
		if open > 0.0 and open < 1.0:
			draw_rect(Rect2(dx - 24, GROUND - 106, 48, 6), Look.INK)
			draw_rect(Rect2(dx - 24, GROUND - 106, 48 * open, 6), Look.TEXT)
	draw_rect(Rect2(Defs.START_X - 4, CEIL, 8, h_open()), Look.EDGE.darkened(0.25))

func h_open() -> float: return GROUND - CEIL - 92.0

func _draw_slots() -> void:
	for r in Defs.ROOMS:
		for s in Defs.SLOTS_PER_ROOM:
			var c := Vector2(Defs.slot_x(r, s), CEIL + 62)
			var taken := false
			for p in layout:
				if p.room == r and p.slot == s: taken = true
			var hot := hover == Vector2i(r, s)
			if taken and not hot: continue
			var col := Look.TEXT if hot else Look.EDGE
			var pulse := 0.6 + 0.4 * sin(time * 4.0) if ghost != "" and not hot else 1.0
			_brackets(Rect2(c - Vector2(34, 40), Vector2(68, 80)), Color(col, pulse))
			if hot and ghost != "": Look.tool_icon(self, ghost, c, 44, Color(Look.TOOL_COLOR[ghost], 0.7))

func _brackets(r: Rect2, col: Color) -> void:
	for sx in [0, 1]:
		for sy in [0, 1]:
			var c := r.position + r.size * Vector2(sx, sy)
			draw_line(c, c + Vector2(14 * (1 - 2 * sx), 0), col, 2.0, true)
			draw_line(c, c + Vector2(0, 14 * (1 - 2 * sy)), col, 2.0, true)

func _draw_tool_back(tool: Dictionary) -> void:
	var col: Color = Look.TOOL_COLOR[tool.kind]
	var on := _lit(tool)
	var p: float = _pulse.get(tool.id, 0.0)
	if tool.off > 0.0: col = col.darkened(0.6)
	elif not on and sim: col = col.darkened(0.25)
	var x: float = tool.x
	match tool.kind:
		"subscription":
			draw_rect(Rect2(x - 34, CEIL, 68, 14), col)
			draw_rect(Rect2(x - 34, CEIL + 14, 68, 4), col.darkened(0.5))
			for i in 5:
				var bx := x - 28 + i * 14
				var a := (0.75 if on else 0.22) * (0.8 + 0.2 * sin(time * 20.0 + i))
				if tool.off <= 0.0: draw_line(Vector2(bx, CEIL + 18), Vector2(bx, GROUND), Color(col, a * 0.55), 1.5 + p * 2.0, true)
			if on:
				draw_line(Vector2(x, CEIL + 16), Vector2(sim.x, GROUND - 40), Color(col, 0.5 + p * 0.5), 1.5 + p * 4.0, true)
		"loan":
			var glow := 1.0 if on else 0.6
			var r := Rect2(x - 40, CEIL + 30, 80, 58)
			draw_rect(r, Look.INK)
			draw_rect(r, Color(col, glow), false, 3.0)
			Look.text(self, Look.head, Vector2(x, CEIL + 58), "0%", 26, Color(col, glow), 1)
			Look.text(self, Look.head, Vector2(x, CEIL + 78), "EASY LOANS", 14, Color(col, glow), 1)
			draw_line(Vector2(x - 24, CEIL), Vector2(x - 24, CEIL + 30), Look.EDGE, 2.0, true)
			draw_line(Vector2(x + 24, CEIL), Vector2(x + 24, CEIL + 30), Look.EDGE, 2.0, true)
		"paperwork":
			draw_rect(Rect2(x - 36, CEIL, 72, 34), col.darkened(0.45))
			draw_rect(Rect2(x - 30, CEIL + 26, 60, 8), Look.INK)
			Look.text(self, Look.head, Vector2(x, CEIL + 20), "FORMS", 16, col, 1)

func _draw_tool_front(tool: Dictionary) -> void:
	var col: Color = Look.TOOL_COLOR[tool.kind]
	if tool.off > 0.0: col = col.darkened(0.6)
	var x: float = tool.x
	if tool.kind == "bill":
		var hx := x
		var hy := CEIL + 34.0
		if tool.state == "windup":
			var k: float = 1.0 - tool.t / Defs.BILL_WINDUP
			hx = lerpf(x, tool.aim, minf(1.0, k * 2.5))
			hy = CEIL + 34.0 - 12.0 * k
			var w := Defs.BILL_HALF_WIDTH
			draw_rect(Rect2(tool.aim - w, GROUND - 5, w * 2, 5), Color(col, 0.45 + 0.45 * sin(k * 28.0)))
			draw_rect(Rect2(tool.aim - w, CEIL, w * 2, GROUND - CEIL), Color(col, 0.05 + 0.10 * k))
		elif _slam.has(tool.id) and _slam[tool.id].t < 0.9:
			var st: float = _slam[tool.id].t
			hx = _slam[tool.id].x
			hy = GROUND - 24.0 if st < 0.3 else lerpf(GROUND - 24.0, CEIL + 34.0, smoothstep(0.3, 0.9, st))
		draw_rect(Rect2(Defs.room_left(tool.room) + 10, CEIL + 2, Defs.ROOM_W - 20, 4), Look.EDGE.darkened(0.2))
		draw_rect(Rect2(hx - 8, CEIL, 16, hy - CEIL), Look.EDGE)
		draw_rect(Rect2(hx - 34, hy - 12, 68, 28), col)
		draw_rect(Rect2(hx - 34, hy + 16, 68, 8), col.darkened(0.5))
		Look.text(self, Look.head, Vector2(hx, hy + 9), "PAST DUE", 16, Look.INK, 1)
	elif tool.kind == "collector":
		var c := Vector2(tool.fx, CEIL + 62 + sin(time * 3.0 + tool.id) * 4.0)
		if tool.following: c.y = GROUND - 128 + sin(time * 4.0 + tool.id * 2.0) * 7.0 - tool.id % 3 * 20.0
		var p: float = _pulse.get(tool.id, 0.0)
		if p > 0.3 and sim: draw_line(c, pile_top() + Vector2(0, 12), Color(col.lightened(0.3), p), 3.0, true)
		var spin := absf(sin(time * 30.0)) * 22.0 + 4.0
		draw_line(c + Vector2(-spin, -23), c + Vector2(spin, -23), Color(col, 0.7), 3.0, true)
		draw_line(c + Vector2(0, -23), c + Vector2(0, -14), col, 3.0, true)
		draw_circle(c, 16.0, col, true, -1.0, true)
		var look := Vector2.ZERO
		if sim: look = (pile_top() - c).normalized() * 4.0
		draw_circle(c + look, 8.0, Look.INK, true, -1.0, true)
		draw_circle(c + look * 1.5, 3.0, Look.ALERT if tool.following else Color.WHITE, true, -1.0, true)
		draw_rect(Rect2(c + Vector2(-9, 15), Vector2(18, 5)), col.darkened(0.4))
	if tool.off > 0.0:
		var sy := CEIL + 72.0 + sin(time * 6.0) * 2.0
		draw_line(Vector2(x, sy), Vector2(x, sy + 46), Look.PAPER.darkened(0.4), 4.0, true)
		draw_rect(Rect2(x - 38, sy - 16, 76, 30), Look.PAPER)
		Look.text(self, Look.head, Vector2(x, sy + 6), "ON STRIKE", 16, Look.INK, 1)

func _draw_gate() -> void:
	var gx := gate_slot_x()
	var paid := sim.paid if sim else 0
	var open := sim != null and sim.escaped
	draw_rect(Rect2(gx - 5, CEIL, 10, h_open()), Look.EDGE.darkened(0.25))
	draw_rect(Rect2(gx - 26, CEIL + 22, 52, 142), Look.INK)
	draw_rect(Rect2(gx - 26, CEIL + 22, 52, 142), Look.GOLD, false, 2.0)
	for i in Defs.TOLL:
		var col := i % 3
		@warning_ignore("integer_division")
		var row := i / 3
		var c := Vector2(gx - 14 + col * 14, CEIL + 154 - row * 11.5)
		draw_circle(c, 4.2, Look.GOLD if i < paid else Color(Look.GOLD, 0.16), true, -1.0, true)
	Look.text(self, Look.head, Vector2(gx, CEIL + 40), "TOLL", 16, Look.GOLD, 1)
	if not open:
		for i in 4: draw_rect(Rect2(gx - 5 + i * 0.0, GROUND - 84 + i * 21, 30, 6), Look.GOLD_DARK)
		draw_rect(Rect2(gx - 5, GROUND - 92, 8, 92), Look.GOLD_DARK)
	draw_rect(Rect2(gx - 9, GROUND - 70, 14, 18), Look.INK)
	draw_rect(Rect2(gx - 9, GROUND - 70, 14, 18), Look.GOLD, false, 2.0)
	Look.text(self, Look.body, Vector2(1190, CEIL + 24), "NEXT FLOOR", 14, Look.MUTED, 1)
	for i in 6: draw_rect(Rect2(1140 + i * 20, GROUND - 14 - i * 16, 140, 16), Look.EDGE.darkened(0.45 - i * 0.04))

func _draw_subject() -> void:
	for q in _trail:
		var a: float = 0.35 * (1.0 - q.t / 0.45)
		draw_circle(Vector2(q.x, GROUND - 68), 10.0, Color(Look.TEXT, a), true, -1.0, true)
		draw_rect(Rect2(q.x - 9, GROUND - 56, 18, 54), Color(Look.TEXT, a))
	var x := sim.x
	var base := Vector2(x, GROUND)
	if sim.escaped:
		var up := minf(_end_t * 70.0, 170.0)
		base = Vector2(x + up, GROUND - maxf(0.0, up - 50.0) * 0.8)
		_phase += 0.12
	_draw_person(base, _phase, sim.coins, sim.over and not sim.escaped)
	if sim.debt > 0.6 and not sim.over:
		var r := 5.0 + minf(sim.debt, 24.0) * 0.6
		var bx := x - 40.0 - r
		for i in 4: draw_arc(Vector2(lerpf(x - 8, bx + r, i / 3.0), GROUND - 5), 3.0, 0, TAU, 8, Look.MUTED, 1.5, true)
		draw_circle(Vector2(bx, GROUND - r), r, Look.TOOL_COLOR.loan.darkened(0.45), true, -1.0, true)
		draw_circle(Vector2(bx - r * 0.3, GROUND - r * 1.3), r * 0.25, Look.TOOL_COLOR.loan, true, -1.0, true)
		if r > 8: Look.text(self, Look.head, Vector2(bx, GROUND - r + 6), str(int(sim.debt)), 16, Look.TEXT, 1)
	if sim.insure_t > 0.0 or _shield_pop > 0.0:
		var c := Vector2(x - 4, GROUND - 78 - minf(_pile_height(), 110.0))
		var col := Color("ffd9f0")
		var a := 1.0 if sim.insure_t > 1.2 or fmod(time, 0.2) > 0.08 else 0.4
		if sim.insure_t <= 0.0:
			a = _shield_pop
			c += Vector2(0, -60 * (1.0 - _shield_pop))
			draw_set_transform(c, (1.0 - _shield_pop) * 2.4)
			c = Vector2.ZERO
		draw_colored_polygon(Look._dome(c, 48.0), Color(col, 0.85 * a))
		for i in range(1, 4): draw_arc(c + Vector2(-48 + i * 24.0, 0), 12.0, PI, TAU, 8, Color(col.darkened(0.4), a), 1.5, true)
		draw_line(c, c + Vector2(14, 44), Color(col, a), 2.5, true)
		draw_set_transform(Vector2.ZERO)
	if sim.hustle_t > 0.0:
		draw_rect(Rect2(x + 20, GROUND - 52, 28, 19), Look.TEXT)
		draw_rect(Rect2(x + 22, GROUND - 50, 24, 15), Color("2f6f7a").lightened(0.2 * absf(sin(time * 12.0))))
		draw_rect(Rect2(x + 16, GROUND - 33, 36, 4), Look.MUTED)

func _draw_person(base: Vector2, phase: float, coins: int, slumped: bool) -> void:
	draw_set_transform(base, 0.0, Vector2(BODY, BODY))
	base = Vector2.ZERO
	var skin := Color("d9a07a").lerp(Look.ALERT, _hurt * 0.6)
	var coat := Color("3d8f86").lerp(Color.WHITE, _hurt * 0.5)
	var moving := sim != null and (absf(sim.vel) > 1.0 or sim.escaped)
	var bob := absf(sin(phase)) * 2.5 if moving else sin(time * 2.0) * 0.8
	var hip := base + Vector2(0, -20 - bob)
	var sit := 0.0
	if slumped: sit = smoothstep(0.2, 0.9, _end_t)
	hip.y += 14.0 * sit
	var lean := 3.0 if moving else 0.0
	if sim and sim.prying: lean = 5.0 + sin(time * 16.0) * 1.5
	var neck := hip + Vector2(lean + sit * 5.0, -21)
	for i in 2:
		var s := sin(phase + i * PI) if moving else (-0.35 + i * 0.7)
		var foot := base + Vector2(s * 9.0, -maxf(0.0, cos(phase + i * PI)) * 5.0 if moving else 0.0)
		if sit > 0.0: foot = foot.lerp(base + Vector2(17 + i * 4, 0), sit)
		var knee := (hip + foot) * 0.5 + Vector2(3.0 + sit * 6.0, -sit * 8.0)
		draw_polyline([hip, knee, foot, foot + Vector2(5, 0)], Color("24414a").lightened(i * 0.08), 5.0, true)
	# the basket of coins on their back
	var bpos := hip + Vector2(-13, -2)
	draw_rect(Rect2(bpos + Vector2(-13, -10), Vector2(26, 14)), Color("6b4a2c"))
	draw_line(bpos + Vector2(-13, -10), neck + Vector2(0, 3), Color("6b4a2c"), 2.5, true)
	var layers := ceili(coins / 3.0)
	for i in coins:
		@warning_ignore("integer_division")
		var row := i / 3
		var k := row / 30.0
		var off := -_sway * 26.0 * k * k + sin(time * 5.0 + row * 0.15) * k * 1.2
		var p := bpos + Vector2(-8.5 + (i % 3) * 8.5 + off, -12.0 - row * 2.5)
		draw_rect(Rect2(p - Vector2(4.2, 1.6), Vector2(8.4, 2.3)), Look.GOLD if (row + i) % 2 == 0 else Look.GOLD.darkened(0.14))
		draw_rect(Rect2(p - Vector2(4.2, -0.3), Vector2(8.4, 0.7)), Look.GOLD_DARK)
	if layers > 0 and coins > 0:
		var k2 := layers / 30.0
		var o := -_sway * 26.0 * k2 * k2
		draw_rect(Rect2(bpos + Vector2(-12.7 + o, -14.0 - layers * 2.5), Vector2(8.5 * mini(3, coins), 1.4)), Look.GOLD_LIGHT)
	draw_line(hip, neck, coat, 13.0, true)
	draw_circle(hip, 6.5, coat, true, -1.0, true); draw_circle(neck, 6.5, coat, true, -1.0, true)
	# courier satchel strap and arms
	draw_line(neck + Vector2(-5, 0), hip + Vector2(5, -4), Color("d8643f"), 3.0, true)
	var arm := neck + Vector2(8, 13 + sin(phase) * 3.0)
	if sim and (sim.prying or sim.paying): arm = neck + Vector2(15, 7 + sin(time * 16.0) * 2.0)
	if sit > 0.0: arm = arm.lerp(neck + Vector2(10, 14), sit)
	draw_line(neck + Vector2(0, 2), arm, coat.lightened(0.15), 4.5, true)
	draw_circle(arm, 3.0, skin, true, -1.0, true)
	var h := neck + Vector2(1.5 + sit * 5.0, -11 + sit * 4.0)
	draw_circle(h, 8.0, skin, true, -1.0, true)
	draw_colored_polygon(Look._dome(h + Vector2(0, -1), 8.8), Color("d8643f"))
	draw_line(h + Vector2(4, -1.5), h + Vector2(13, -1.5), Color("d8643f"), 2.5, true)
	draw_circle(h + Vector2(4.5, 1.5), 1.2, Look.INK, true, -1.0, true)
	draw_set_transform(Vector2.ZERO)

func _draw_pipe() -> void:
	var r := Rect2(64, PIPE_Y - 9, 1040, 18)
	draw_rect(Rect2(-200, GROUND + 8, 1700, 90), Look.INK)
	draw_rect(r, Look.WALL)
	var w := r.size.x * clampf(vault / float(maxi(1, start_coins)), 0.0, 1.0)
	for i in int(w / 9.0): Look.coin(self, r.position + Vector2(5 + i * 9.0, 9.0), 7.0, 0.55)
	draw_rect(r, Look.EDGE, false, 2.0)
	Look.text(self, Look.body, Vector2(1118, PIPE_Y + 6), "Your vault", 16, Look.MUTED)
	Look.text(self, Look.mono, Vector2(1240, PIPE_Y + 7), str(vault), 20, Look.GOLD, 2)

func _blob(p: Vector2, r: float, c: Color) -> void:
	_light.draw_texture_rect(_glow, Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), false, c)

func _draw_light() -> void:
	for tool in _tools_now():
		var col: Color = Look.TOOL_COLOR[tool.kind]
		var p: float = _pulse.get(tool.id, 0.0)
		var a := 0.10 if sim == null else (0.26 if _lit(tool) else 0.05)
		if tool.off > 0.0: a = 0.0
		if tool.kind == "paperwork": a *= 0.4
		_blob(Vector2(tool.fx, CEIL + 60), 130.0 + p * 60.0, Color(col, a + p * 0.35))
	if sim:
		_blob(Vector2(sim.x - 10, GROUND - 60), 150.0, Color(Look.GOLD, 0.05 + 0.16 * clampf(sim.coins / float(start_coins), 0, 1)))
		if sim.at_gate(): _blob(Vector2(gate_slot_x(), CEIL + 95), 170.0, Color(Look.GOLD, 0.12 + 0.3 * sim.paid / Defs.TOLL))
		for k in _slam:
			if _slam[k].t < 0.25: _blob(Vector2(_slam[k].x, GROUND - 10), 190.0, Color(Look.ALERT, 0.7 * (1.0 - _slam[k].t * 4.0)))
	else:
		_blob(Vector2(24, GROUND - 60), 110.0, Color(Look.GOLD, 0.14))
