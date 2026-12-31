class_name OverheadView
extends Node3D
## The angled overhead view: a 3 by 3 block of rooms in 3D. Like FloorView, it only
## reads a FloorSim and reacts to its events. It never changes the rules.

const SIZE := 4.0                 # metres along one room
const PX := 52.0                  # sim units in a metre
const TILT := deg_to_rad(40.0)
const FACE_CAM := -PI / 4.0       # turns a prop to face the camera
const GAP := 1.15                 # doorway width

var sim: FloorSim                 # null while building
var plan: FloorPlan
var layout: Array = []            # what the player has placed
var hover := Vector2i(-1, -1)     # room, slot
var ghost := ""                   # tool being carried
var start_coins := 52
var time := 0.0
var vault := 0
var chain := 0
var on_pipe_coin: Callable
var vault_at := Vector2(1090, 74) # where the vault counter sits on screen

var cam := Camera3D.new()
var _over := Node2D.new()         # flat labels drawn over the 3D picture
var _toward_cam := Vector3(-cos(TILT) * sqrt(0.5), sin(TILT), cos(TILT) * sqrt(0.5))
var _at := Vector3.ZERO
var _dist := 0.0
var _phase_now := 0
var _chain_t := 0.0
var _hurt := 0.0
var _end_t := 0.0
var _sit := 0.0
var _rng := RandomNumberGenerator.new()
var _courier := Courier3D.new()
var _gold_light: OmniLight3D
var _floors: Array[ShaderMaterial] = []
var _lit: Array[float] = []
var _odds_text: Array[Label3D] = []
var _odds_now: Array[float] = []
var _doors := {}                  # Vector2i(from, to) -> panel
var _bars: Array[MeshInstance3D] = []
var _bulbs: Array[MeshInstance3D] = []
var _bulb_on := Kit.mat(Look.GOLD, 2.2)
var _bulb_off := Kit.mat(Look.GOLD_DARK.darkened(0.6))
var _props := {}                  # tool id -> its nodes
var _built := []                  # the layout the props were built from
var _papers := {}                 # room -> falling paper
var _ball: MeshInstance3D
var _links: Array[MeshInstance3D] = []
var _ghosts: Array[MeshInstance3D] = []
var _coin_draw: MultiMeshInstance3D
var _coins: Array[Dictionary] = []
var _to_vault: Array[Dictionary] = []
var _pops: Array[Dictionary] = []
var _room_taken := {}
var _pick := {}                   # the door they just chose: {to, odds, t}

func _ready() -> void:
	plan = FloorPlan.block()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Look.INK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("8fb7c4")
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 0.9
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("ffe9cc")
	sun.light_energy = 0.9
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 45.0
	sun.rotation = Vector3(deg_to_rad(-58), deg_to_rad(-100), 0)
	add_child(sun)
	cam.fov = 32.0
	add_child(cam)
	cam.make_current()
	_build_rooms()
	_build_gate()
	add_child(_courier)
	_gold_light = Kit.lamp(self, Look.GOLD, 1.0, 3.4, Vector3.ZERO)
	_ball = Kit.ball(self, 0.5, Vector3.ZERO, Kit.mat(Look.TOOL_COLOR.loan.darkened(0.45)))
	for i in 3: _links.append(Kit.ring(self, 0.06, 0.02, Vector3.ZERO, Kit.mat(Look.MUTED)))
	for i in 7: _ghosts.append(Kit.pill(self, 0.22, 1.1, Vector3.ZERO, Kit.mat(Look.TEXT, 0.0, 0.3)))
	_coin_draw = Kit.many(self, Kit.coin_mesh(0.1, 0.04), 260, Kit.mat(Color.WHITE))
	_coin_draw.custom_aabb = AABB(Vector3(-15, -5, -15), Vector3(30, 20, 30))
	add_child(_over)
	_over.draw.connect(_draw_over)
	reset(null)

func center(cell: int) -> Vector3:
	var g := plan.grid[cell]
	return Vector3((g.x - 1) * SIZE, 0, (g.y - 1) * SIZE)

func slot_pos(room: int, slot: int) -> Vector3:
	return center(room) + (Vector3(1.25, 0, -1.25) if slot == 0 else Vector3(-1.25, 0, 1.25))

# --- Building the set --------------------------------------------------------

func _build_rooms() -> void:
	var wall := Kit.mat(Color("25404a"))
	var trim := Kit.mat(Color("42696f"), 0.12)
	var slab := Kit.mat(Color("0f1a20"))
	for cell in plan.exits.size():
		var c := center(cell)
		var tiles := ShaderMaterial.new()
		tiles.shader = preload("res://shaders/tiles.gdshader")
		Kit.box(self, Vector3(SIZE, 0.3, SIZE), c + Vector3(0, -0.15, 0), tiles)
		_floors.append(tiles)
		_lit.append(0.0)
		_odds_now.append(0.0)
		var label := Kit.words(self, "", 1.0, c + Vector3(0, 0.03, 0), Look.TEXT)
		label.basis = Basis(Vector3(1, 0, 1).normalized(), Vector3(1, 0, -1).normalized(), Vector3.UP)
		label.no_depth_test = true      # stays readable behind a tall tool
		_odds_text.append(label)
		for to in plan.exits[cell]:
			var along := (center(to) - c).normalized()
			var mid := c + along * SIZE * 0.5
			_wall_with_door(mid, along, 0.5, wall, trim)
			var door := Kit.box(self, Vector3(GAP, 0.95, 0.1), mid + Vector3(0, 0.475, 0), Kit.mat(Color("30494f")))
			Kit.box(door, Vector3(GAP * 0.8, 0.05, 0.12), Vector3(0, 0.25, 0), Kit.mat(Look.GOLD_DARK, 0.8))
			door.rotation.y = 0.0 if along.z > 0.5 else PI / 2
			_doors[Vector2i(cell, to)] = door
	for i in 3:
		var o := (i - 1) * SIZE
		_solid_wall(Vector3(o, 0, -6), true, 1.7, wall, trim)
		if i < 2: _solid_wall(Vector3(6, 0, o), false, 1.7, wall, trim)
		_solid_wall(Vector3(o, 0, 6), true, 0.25, wall, trim)
		if i > 0: _solid_wall(Vector3(-6, 0, o), false, 0.25, wall, trim)
	_wall_with_door(Vector3(-6, 0, -4), Vector3.RIGHT, 0.25, wall, trim)
	Kit.box(self, Vector3(1.6, 0.3, 1.8), Vector3(-6.85, -0.15, -4), slab)
	# The building carries on below.
	for i in 3:
		var y := -1.9 - i * 2.4
		var shade := Kit.mat(Color("0f1c23").darkened(0.25 * i))
		Kit.box(self, Vector3(12.2, 0.3, 12.2), Vector3(0, y, 0), shade)
		for x in 7:
			Kit.box(self, Vector3(0.16, 2.1, 0.16), Vector3(-6 + x * 2.0, y + 1.2, 6), shade)
			Kit.box(self, Vector3(0.16, 2.1, 0.16), Vector3(-6, y + 1.2, -6 + x * 2.0), shade)
		Kit.box(self, Vector3(11.6, 0.05, 0.05), Vector3(0, y + 1.7, 5.8), Kit.mat(Look.GOLD_DARK, 0.7 - i * 0.2))
		Kit.box(self, Vector3(0.05, 0.05, 11.6), Vector3(-5.8, y + 1.7, 0), Kit.mat(Look.GOLD_DARK, 0.7 - i * 0.2))

func _solid_wall(mid: Vector3, wide_x: bool, h: float, wall: Material, trim: Material) -> void:
	var s := Vector3(SIZE + 0.14, h, 0.14) if wide_x else Vector3(0.14, h, SIZE + 0.14)
	Kit.box(self, s, mid + Vector3(0, h * 0.5, 0), wall)
	Kit.box(self, Vector3(s.x + 0.02, 0.05, s.z + 0.02), mid + Vector3(0, h, 0), trim)

func _wall_with_door(mid: Vector3, along: Vector3, h: float, wall: Material, trim: Material) -> void:
	var side := Vector3(absf(along.z), 0, absf(along.x))
	var part := (SIZE - GAP) * 0.5
	for s in [-1.0, 1.0]:
		var c: Vector3 = mid + side * s * (GAP + part) * 0.5
		var size := side * part + Vector3(absf(along.x), 0, absf(along.z)) * 0.14
		Kit.box(self, size + Vector3(0, h, 0), c + Vector3(0, h * 0.5, 0), wall)
		Kit.box(self, size + Vector3(0.02, 0.05, 0.02), c + Vector3(0, h, 0), trim)
		Kit.box(self, Vector3(0.18, 1.05, 0.18), mid + side * s * GAP * 0.5 + Vector3(0, 0.525, 0), trim)

func _build_gate() -> void:
	var gold := Kit.mat(Look.GOLD_DARK)
	var at := Vector3(6, 0, 4)
	for s in [-1.0, 1.0]:
		Kit.box(self, Vector3(0.14, 1.7, (SIZE - GAP) * 0.5 + 0.07), at + Vector3(0, 0.85, s * (GAP + (SIZE - GAP) * 0.5) * 0.5), Kit.mat(Color("25404a")))
		Kit.box(self, Vector3(0.26, 1.75, 0.2), at + Vector3(0, 0.87, s * GAP * 0.5), gold)
	Kit.box(self, Vector3(0.2, 1.0, 2.7), at + Vector3(0, 2.2, 0), Kit.mat(Look.INK))
	for e in [[Vector3(0.24, 0.07, 2.8), Vector3(0, 1.7, 0)], [Vector3(0.24, 0.07, 2.8), Vector3(0, 2.72, 0)], [Vector3(0.24, 1.05, 0.07), Vector3(0, 2.2, 1.37)], [Vector3(0.24, 1.05, 0.07), Vector3(0, 2.2, -1.37)]]:
		Kit.box(self, e[0], at + e[1], gold)
	for i in Defs.TOLL:
		@warning_ignore("integer_division")
		var row := i / 10
		_bulbs.append(Kit.ball(self, 0.085, at + Vector3(-0.12, 2.5 - row * 0.3, -1.13 + (i % 10) * 0.25), _bulb_off))
	for i in 5: _bars.append(Kit.cyl(self, 0.045, 1.5, at + Vector3(0, 0.75, -0.44 + i * 0.22), Kit.mat(Look.GOLD, 0.25)))
	for i in 7: Kit.box(self, Vector3(0.45, 0.25 * (i + 1), 1.6), at + Vector3(0.5 + i * 0.45, 0.125 * (i + 1) - 0.1, 0), Kit.mat(Color("2c474f").lightened(i * 0.03)))
	Kit.lamp(self, Look.GOLD, 1.2, 3.0, at + Vector3(-1.0, 1.8, 0))

# --- The tools ---------------------------------------------------------------

func _tools_now() -> Array:
	if sim: return sim.tools
	var out := []
	for i in layout.size():
		var p: Dictionary = layout[i]
		out.append({"id": i, "kind": p.kind, "room": p.room, "slot": p.slot, "off": 0.0, "state": "idle", "following": false, "t": 0.0, "aim": 0.0})
	return out

func _sync_props() -> void:
	var now := _tools_now().map(func(t): return [t.kind, t.room, t.slot])
	if now == _built: return
	_built = now
	for id in _props: _props[id].root.queue_free()
	for room in _papers: _papers[room].queue_free()
	_props.clear()
	_papers.clear()
	for tool in _tools_now(): _props[tool.id] = _make_prop(tool)

func _make_prop(tool: Dictionary) -> Dictionary:
	var col: Color = Look.TOOL_COLOR[tool.kind]
	var home := slot_pos(tool.room, tool.slot)
	var root := Node3D.new()
	root.position = home
	add_child(root)
	var glow := Kit.mat(col, 0.6)
	var solid := Kit.mat(col.darkened(0.2))
	var dark := Kit.mat(Color("1a2a31"))
	var p := {"root": root, "home": home, "glow": glow, "col": col, "pulse": 0.0, "slam_t": 9.0, "drop": 0.0}
	match tool.kind:
		"subscription":
			root.rotation.y = FACE_CAM
			Kit.cyl(root, 0.42, 0.16, Vector3(0, 0.08, 0), dark)
			Kit.cyl(root, 0.13, 1.5, Vector3(0, 0.8, 0), dark)
			Kit.cyl(root, 0.15, 0.08, Vector3(0, 0.5, 0), glow)
			Kit.cyl(root, 0.15, 0.08, Vector3(0, 0.75, 0), glow)
			p.ring = Kit.ring(root, 0.34, 0.06, Vector3(0, 1.65, 0), glow)
			Kit.ball(root, 0.15, Vector3(0, 1.65, 0), glow)
			p.zone = Kit.ring(self, 1.75, 0.035, center(tool.room) + Vector3(0, 0.03, 0), Kit.mat(col, 1.2, 0.8))
			p.beam = Kit.box(self, Vector3.ONE, Vector3.ZERO, Kit.mat(col, 1.6, 0.7))
			p.tip = home + Vector3(0, 1.65, 0)
			root.tree_exiting.connect(func(): p.zone.queue_free(); p.beam.queue_free())
		"loan":
			root.rotation.y = FACE_CAM
			for s in [-1.0, 1.0]: Kit.cyl(root, 0.05, 1.0, Vector3(0.5 * s, 0.5, 0), dark)
			Kit.box(root, Vector3(1.5, 0.95, 0.12), Vector3(0, 1.3, 0), dark)
			for e in [[Vector3(1.56, 0.06, 0.16), Vector3(0, 1.78, 0)], [Vector3(1.56, 0.06, 0.16), Vector3(0, 0.82, 0)], [Vector3(0.06, 0.98, 0.16), Vector3(0.76, 1.3, 0)], [Vector3(0.06, 0.98, 0.16), Vector3(-0.76, 1.3, 0)]]:
				Kit.box(root, e[0], e[1], glow)
			Kit.words(root, "0%", 0.62, Vector3(0, 1.42, 0.08), col.lightened(0.3))
			Kit.words(root, "EASY LOANS", 0.25, Vector3(0, 1.0, 0.08), col.lightened(0.3))
		"paperwork":
			root.rotation.y = FACE_CAM
			for i in 3:
				var h := 1.25 - i * 0.28
				var x := -0.5 + i * 0.5
				Kit.box(root, Vector3(0.46, h, 0.45), Vector3(x, h * 0.5, 0), Kit.mat(col.darkened(0.45 + i * 0.06)))
				for d in int(h / 0.3): Kit.box(root, Vector3(0.38, 0.03, 0.02), Vector3(x, 0.2 + d * 0.3, 0.235), dark)
				for q in 5: Kit.box(root, Vector3(0.32, 0.025, 0.26), Vector3(x + q * 0.01, h + 0.015 + q * 0.027, 0), Kit.mat(col.darkened(0.05 * (q % 2)))).rotation.y = q * 0.5
			_papers[tool.room] = _paper_fall(tool.room) if not _papers.has(tool.room) else _papers[tool.room]
		"bill":
			p.head = Node3D.new()
			root.add_child(p.head)
			p.head.position.y = 2.1
			p.head.rotation.y = FACE_CAM
			Kit.box(p.head, Vector3(1.25, 0.34, 1.25), Vector3(0, 0.17, 0), solid)
			Kit.box(p.head, Vector3(1.15, 0.1, 1.15), Vector3(0, -0.04, 0), dark)
			Kit.cyl(p.head, 0.16, 0.7, Vector3(0, 0.65, 0), dark)
			Kit.ball(p.head, 0.24, Vector3(0, 1.05, 0), solid)
			Kit.words(p.head, "PAST DUE", 0.3, Vector3(0, 0.17, 0.63), Look.INK)
			var flat := Kit.words(p.head, "PAST DUE", 0.27, Vector3(0, 0.36, 0.42), Look.INK)
			flat.rotation.x = -PI / 2
			p.mark = Kit.cyl(self, 0.65, 0.02, home + Vector3(0, 0.03, 0), Kit.mat(col, 1.0, 0.3))
			root.tree_exiting.connect(func(): p.mark.queue_free())
		"collector":
			p.head = Node3D.new()
			root.add_child(p.head)
			p.head.position.y = 1.3
			Kit.cyl(root, 0.4, 0.08, Vector3(0, 0.04, 0), dark)
			Kit.ring(root, 0.36, 0.03, Vector3(0, 0.09, 0), glow)
			Kit.ball(p.head, 0.34, Vector3.ZERO, solid)
			Kit.ball(p.head, 0.2, Vector3(0, 0, 0.2), Kit.mat(Look.INK))
			p.eye = Kit.mat(Color.WHITE, 1.0)
			Kit.ball(p.head, 0.09, Vector3(0, 0, 0.36), p.eye)
			Kit.cyl(p.head, 0.03, 0.25, Vector3(0, 0.42, 0), dark)
			p.rotor = Kit.box(p.head, Vector3(1.0, 0.02, 0.1), Vector3(0, 0.55, 0), glow)
			for s in [-1.0, 1.0]: Kit.box(p.head, Vector3(0.05, 0.3, 0.05), Vector3(0.22 * s, -0.38, 0.05), dark)
			p.beam = Kit.box(self, Vector3.ONE, Vector3.ZERO, Kit.mat(col.lightened(0.3), 2.0, 0.8))
			root.tree_exiting.connect(func(): p.beam.queue_free())
	p.lamp = Kit.lamp(self, col, 0.6, 2.7, home + Vector3(0, 1.5, 0))
	root.tree_exiting.connect(func(): p.lamp.queue_free())
	return p

func _paper_fall(room: int) -> CPUParticles3D:
	var fall := CPUParticles3D.new()
	var sheet := QuadMesh.new()
	sheet.size = Vector2(0.24, 0.17)
	var m := Kit.mat(Look.PAPER)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	sheet.material = m
	fall.mesh = sheet
	fall.amount = 70
	fall.lifetime = 4.0
	fall.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	fall.emission_box_extents = Vector3(1.7, 0.1, 1.7)
	fall.position = center(room) + Vector3(0, 2.6, 0)
	fall.direction = Vector3.DOWN
	fall.spread = 25.0
	fall.gravity = Vector3.ZERO
	fall.initial_velocity_min = 0.5
	fall.initial_velocity_max = 0.8
	fall.angular_velocity_min = -160.0
	fall.angular_velocity_max = 160.0
	fall.particle_flag_rotate_y = true
	fall.emitting = false
	add_child(fall)
	for i in 16:
		var n := Kit.box(fall, Vector3(0.24, 0.01, 0.17), Vector3(_rng.randf_range(-1.7, 1.7), -2.58 + i * 0.001, _rng.randf_range(-1.7, 1.7)), m)
		n.rotation.y = _rng.randf() * 6.0
	return fall

# --- Where things are --------------------------------------------------------

func _way_in(k: int) -> Vector3:
	return Vector3.RIGHT if k == 0 else (center(sim.path[k]) - center(sim.path[k - 1])).normalized()

func _way_out(k: int) -> Vector3:
	if k + 1 < sim.path.size(): return (center(sim.path[k + 1]) - center(sim.path[k])).normalized()
	if k == Defs.ROOMS - 1: return Vector3.RIGHT
	if sim.next_cell >= 0: return (center(sim.next_cell) - center(sim.path[k])).normalized()
	return _way_in(k)

## Turns the sim's distance along the route into a place on the floor.
func spot(x: float) -> Vector3:
	var m := (x - Defs.START_X) / PX
	var k := clampi(floori(m / SIZE), 0, sim.path.size() - 1)
	var f := m - k * SIZE - SIZE * 0.5
	return center(sim.path[k]) + (_way_in(k) if f < 0.0 else _way_out(k)) * f

func _facing(x: float) -> Vector3:
	var m := (x - Defs.START_X) / PX
	var k := clampi(floori(m / SIZE), 0, sim.path.size() - 1)
	return _way_in(k) if m - k * SIZE < SIZE * 0.5 - 0.02 else _way_out(k)

func on_screen(p: Vector3) -> Vector2: return cam.unproject_position(p)
func slot_point(room: int, slot: int) -> Vector2: return on_screen(slot_pos(room, slot))

func slot_at(p: Vector2) -> Vector2i:
	var from := cam.project_ray_origin(p)
	var ray := cam.project_ray_normal(p)
	if ray.y > -0.01: return Vector2i(-1, -1)
	var hit := from + ray * (-from.y / ray.y)
	var g := Vector2i(floori(hit.x / SIZE + 1.5), floori(hit.z / SIZE + 1.5))
	var cell := plan.grid.find(g)
	if cell < 0: return Vector2i(-1, -1)
	var c := center(cell)
	return Vector2i(cell, 1 if plan.slots[cell] > 1 and hit.z - c.z > hit.x - c.x else 0)

# --- Reacting to the sim -----------------------------------------------------

func reset(new_sim: FloorSim) -> void:
	sim = new_sim
	vault = 0; chain = 0; _end_t = 0.0; _hurt = 0.0; _sit = 0.0
	for list in [_coins, _to_vault, _pops]: list.clear()
	_room_taken.clear()
	_pick.clear()
	_built = [null]
	for k in _doors: _doors[k].position.y = 0.475
	for b in _bars: b.position.y = 0.75
	for b in _bulbs: b.material_override = _bulb_off

func flash(id: int) -> void: if _props.has(id): _props[id].pulse = 1.0

func say(s: String, color: Color, size := 20) -> void: _pop(_courier.top() + Vector3(0, 0.35, 0), s, color, size)

func _pop(p: Vector3, s: String, color: Color, size: int) -> void:
	for q in _pops:
		if q.t < 0.3 and absf(q.p.y - p.y) < 0.5: p.y += 0.55
	_pops.append({"p": p, "s": s, "c": color, "t": 0.0, "size": size})

func take(e: Dictionary) -> void:
	var kind: String = sim.tools[e.tool].kind
	flash(e.tool)
	chain += 1
	_chain_t = 1.1
	_hurt = minf(1.0, _hurt + 0.2 + e.n * 0.06)
	_room_taken[sim.cell] = _room_taken.get(sim.cell, 0) + e.n
	var top := _courier.top()
	var push := 1.0 if kind != "bill" else 2.3
	for i in e.n:
		var v := Vector3(_rng.randf_range(-1, 1), 0, _rng.randf_range(-1, 1)) * 1.3 * push
		v.y = _rng.randf_range(2.0, 4.0) * (1.0 if kind != "bill" else 1.35)
		_coins.append({"p": top + v * 0.05, "v": v, "t": 0.0, "spin": _rng.randf() * 6.0, "axis": Vector3(v.z + 0.1, 0, -v.x).normalized(), "mode": 0})
	_pop(top + Vector3(0, 0.15, 0), "-%d" % e.n, Look.TOOL_COLOR[kind], 44 if e.n >= 6 else 30)

func earn() -> void:
	_coins.append({"p": _courier.hand() + Vector3(0, 0.2, 0), "v": Vector3(0, 3, 0), "t": 0.0, "spin": 0.0, "axis": Vector3.RIGHT, "mode": 1})

func pay() -> void:
	_coins.append({"p": _courier.hand(), "v": Vector3(0, 2.5, 0), "t": 0.0, "spin": 0.0, "axis": Vector3.RIGHT, "mode": 2, "bulb": sim.paid - 1})

func slam(e: Dictionary) -> void:
	var p: Dictionary = _props[e.tool]
	p.slam_t = 0.0
	p.drop = 1.35 if e.hit else 0.1
	flash(e.tool)
	if e.hit: _courier.squash()

func shield_break() -> void: _courier.lose_shield()

## The door they picked at a fork, and how likely that was.
func chose(cell: int) -> void:
	var odds := plan.exit_odds(sim.tools, sim.cell)
	_pick = {"to": cell, "from": sim.cell, "odds": odds, "t": 0.0}

# --- Every frame -------------------------------------------------------------

func advance(dt: float, sim_dt: float) -> void:
	time += dt
	_chain_t -= sim_dt
	if _chain_t <= 0.0: chain = 0
	_hurt = maxf(0.0, _hurt - dt * 2.2)
	if _pick: _pick.t += dt
	_sync_props()
	_advance_courier(dt, sim_dt)
	for tool in _tools_now(): _advance_prop(tool, dt, sim_dt)
	_advance_rooms(dt)
	_advance_coins(maxf(sim_dt, dt * 0.35), dt)
	for i in range(_pops.size() - 1, -1, -1):
		_pops[i].t += dt
		if _pops[i].t > 1.1: _pops.remove_at(i)
	_over.queue_redraw()

func _advance_courier(dt: float, sim_dt: float) -> void:
	var at := center(0) + Vector3(-2.46, 0, 0)
	var face := Vector3.RIGHT
	if sim:
		at = spot(sim.x)
		face = _facing(sim.x)
		if sim.over: _end_t += dt
		if sim.looking() and not sim.over:
			var options: Array = plan.exits[sim.cell]
			face = center(options[0 if sin(time * 7.0) > 0.0 else 1]) - center(sim.cell)
		if sim.escaped:
			var gone := minf(_end_t * 1.5, 3.4)
			at += Vector3(gone, maxf(0.0, gone - 0.9) * 0.56, 0)
			face = Vector3.RIGHT
		elif sim.over: _sit = smoothstep(0.2, 0.9, _end_t)
	_courier.position = at
	_courier.rotation.y = lerp_angle(_courier.rotation.y, atan2(face.x, face.z), 1.0 - exp(-dt * 11.0))
	_courier.pose(sim, sim.coins if sim else start_coins, sim_dt, time, _hurt, _sit)
	_gold_light.position = at + Vector3(0, 1.6, 0)
	_gold_light.light_energy = 0.4 + 1.1 * (clampf(sim.coins / float(start_coins), 0, 1) if sim else 0.6)
	var debt: float = sim.debt if sim and not sim.over else 0.0
	_ball.visible = debt > 0.6
	var r := 0.12 + minf(debt, 24.0) * 0.014
	_ball.scale = Vector3.ONE * r * 2.0
	var behind := spot(sim.x - 40.0 - r * 40.0) if sim else at
	_ball.position = behind + Vector3(0, r, 0)
	for i in 3:
		_links[i].visible = _ball.visible
		_links[i].position = at.lerp(behind, (i + 1) / 4.0) + Vector3(0, 0.08, 0)
	for i in _ghosts.size():
		var g := _ghosts[i]
		var m: StandardMaterial3D = g.material_override
		m.albedo_color.a = maxf(0.0, m.albedo_color.a - dt * 1.1)
		g.visible = m.albedo_color.a > 0.01
	if sim and sim.dash_t > 0.0:
		var g2 := _ghosts[int(time * 24.0) % _ghosts.size()]
		g2.position = at + Vector3(0, 0.75, 0)
		(g2.material_override as StandardMaterial3D).albedo_color.a = 0.4

func _live(tool: Dictionary) -> bool:
	return sim != null and not sim.over and tool.off <= 0.0 and tool.room == sim.cell and sim.x > Defs.START_X

func _advance_prop(tool: Dictionary, dt: float, sim_dt: float) -> void:
	var p: Dictionary = _props[tool.id]
	var on: bool = _live(tool) or tool.following
	p.pulse = maxf(0.0, p.pulse - dt * 3.5)
	p.slam_t += sim_dt
	var bright: float = (0.6 if sim == null else (1.5 if on else 0.18)) + p.pulse * 2.0
	if tool.off > 0.0: bright = 0.0
	p.glow.emission_energy_multiplier = lerpf(p.glow.emission_energy_multiplier, bright, minf(1.0, dt * 9.0))
	p.lamp.light_energy = lerpf(p.lamp.light_energy, bright * 1.1, minf(1.0, dt * 9.0))
	var chest := _courier.position + Vector3(0, 1.0, 0)
	match tool.kind:
		"subscription":
			p.ring.rotation = Vector3(sin(time * 1.3) * 0.5, time * 2.0, cos(time * 1.1) * 0.5)
			p.zone.visible = tool.off <= 0.0
			(p.zone.material_override as StandardMaterial3D).albedo_color.a = (0.35 if not on else 0.75) + p.pulse * 0.25
			p.beam.visible = on
			if on: Kit.beam(p.beam, p.tip, chest, 0.025 + p.pulse * 0.09)
		"bill":
			var at: Vector3 = p.home + Vector3(0, 2.1 + sin(time * 2.0 + tool.id) * 0.05, 0)
			p.mark.visible = tool.state == "windup"
			if tool.state == "windup":
				var k: float = 1.0 - tool.t / Defs.BILL_WINDUP
				var under := spot(tool.aim)
				p.aim = under
				at = p.home.lerp(under, smoothstep(0.0, 0.45, k)) + Vector3(0, 2.1 + 0.7 * k, 0)
				p.mark.position = under + Vector3(0, 0.03, 0)
				(p.mark.material_override as StandardMaterial3D).albedo_color.a = 0.35 + 0.35 * sin(k * 28.0)
			elif p.slam_t < 1.0 and p.has("aim"):
				var low: Vector3 = p.aim + Vector3(0, p.drop, 0)
				at = low if p.slam_t < 0.3 else low.lerp(at, smoothstep(0.3, 1.0, p.slam_t))
			p.head.global_position = at
		"collector":
			p.rotor.rotation.y = time * 30.0
			var want: Vector3 = p.home + Vector3(0, 1.3 + sin(time * 3.0 + tool.id) * 0.08, 0)
			if tool.following:
				want = spot(sim.x - 46.0) + Vector3(sin(tool.id * 2.4) * 0.5, 1.9 + sin(time * 4.0 + tool.id) * 0.12, cos(tool.id * 2.4) * 0.5)
			p.head.global_position = p.head.global_position.lerp(want, 1.0 - exp(-dt * 4.0))
			if sim:
				var d: Vector3 = chest - p.head.global_position
				p.head.rotation = Vector3(-atan2(d.y, Vector2(d.x, d.z).length()), atan2(d.x, d.z), 0)
			else: p.head.rotation.y = FACE_CAM + sin(time + tool.id) * 0.5
			p.eye.emission = Look.ALERT if tool.following else Color.WHITE
			p.beam.visible = p.pulse > 0.3
			if p.beam.visible: Kit.beam(p.beam, p.head.global_position, chest, 0.06 * p.pulse)
			p.lamp.position = p.head.global_position + Vector3(0, 0.3, 0)
		"paperwork":
			_papers[tool.room].emitting = on
			_papers[tool.room].speed_scale = maxf(0.05, sim_dt / maxf(dt, 0.001))

func _advance_rooms(dt: float) -> void:
	var odds := []
	if sim == null:
		var shown := layout.duplicate()
		if ghost != "" and hover.x >= 0:      # show what dropping it here would do
			shown = shown.filter(func(q): return Vector2i(q.room, q.slot) != hover)
			shown.append({"kind": ghost, "room": hover.x, "slot": hover.y})
		odds = plan.room_odds(shown)
	for i in _floors.size():
		var want := 0.0
		if sim: want = 1.0 if sim.cell == i and sim.x > Defs.START_X else 0.0
		else: want = odds[i] * 0.8
		_lit[i] = lerpf(_lit[i], want, minf(1.0, dt * 7.0))
		_floors[i].set_shader_parameter("lit", _lit[i])
		_floors[i].set_shader_parameter("base", Look.WALL.lerp(Color("2f5058"), _lit[i] * 0.8))
		var label := _odds_text[i]
		label.visible = sim == null
		if sim == null:
			_odds_now[i] = lerpf(_odds_now[i], odds[i], minf(1.0, dt * 9.0))
			label.text = "%d%%" % roundi(_odds_now[i] * 100.0)
			label.modulate = Color(Look.MUTED.darkened(0.2).lerp(Look.GOLD_LIGHT, _odds_now[i]), 0.35 + 0.6 * _odds_now[i])
	if sim == null: return
	for r in sim.doors.size():
		var to: int = sim.path[r + 1] if r + 1 < sim.path.size() else sim.next_cell
		if r >= sim.path.size() or to < 0: continue
		var door: MeshInstance3D = _doors[Vector2i(sim.path[r], to)]
		var open: float = 1.0 if sim.doors[r] >= 1.0 else sim.doors[r] * 0.2
		door.position.y = lerpf(door.position.y, 0.475 - open * 0.97, minf(1.0, dt * 14.0))
	for b in _bars: b.position.y = lerpf(b.position.y, -0.8 if sim.escaped else 0.75, minf(1.0, dt * 6.0))

func _advance_coins(dt: float, real_dt: float) -> void:
	var mm := _coin_draw.multimesh
	for i in range(_coins.size() - 1, -1, -1):
		var c := _coins[i]
		c.t += dt
		c.spin += dt * 11.0
		if c.mode == 0:
			c.v.y -= 13.0 * dt
			c.p += c.v * dt
			if c.p.y < 0.06 and c.v.y < 0.0 and absf(c.p.x) < 6.2 and absf(c.p.z) < 6.2:
				c.p.y = 0.06
				c.v = Vector3(c.v.x * 0.6, -c.v.y * 0.42, c.v.z * 0.6)
				if c.v.y < 0.6: c.spin = 0.0
			if c.t > 1.15:
				_to_vault.append({"p": on_screen(c.p), "t": _rng.randf_range(-0.15, 0.0)})
				_coins.remove_at(i)
		else:
			var goal: Vector3 = _courier.top() if c.mode == 1 else _bulbs[c.bulb].position
			c.v = c.v.lerp((goal - c.p) * 9.0, minf(1.0, dt * 9.0))
			c.p += c.v * dt
			if c.t > 0.5 or c.p.distance_to(goal) < 0.15:
				if c.mode == 2: _bulbs[c.bulb].material_override = _bulb_on
				_coins.remove_at(i)
	mm.visible_instance_count = mini(_coins.size(), mm.instance_count)
	for i in mm.visible_instance_count:
		var c := _coins[i]
		mm.set_instance_transform(i, Transform3D(Basis(c.axis, c.spin), c.p))
		mm.set_instance_color(i, Look.GOLD)
	for i in range(_to_vault.size() - 1, -1, -1):
		_to_vault[i].t += real_dt * 2.2
		if _to_vault[i].t >= 1.0:
			_to_vault.remove_at(i)
			vault += 1
			if on_pipe_coin.is_valid(): on_pipe_coin.call()

## Building shows the whole block. Watching stays close to the subject. The report steps back.
func aim(dt: float, phase: int, zoom: float, jolt: Vector2) -> void:
	var want := Vector3(0, 0.3, 0)
	var dist := 28.5
	if phase == 1 and sim:
		var here := _courier.position
		want = here.lerp(center(sim.cell), 0.3) + Vector3(0, 0.75, 0)
		dist = lerpf(14.5, 10.0, zoom)
		if sim.looking(): dist = 12.5
		if sim.at_gate(): want.y += 0.45
	elif phase == 2:
		want += cam.basis.x * 5.3
		dist = 31.0
	var k := 1.0 - exp(-dt * (3.0 if phase == 1 else 5.0))
	if _dist == 0.0: k = 1.0
	_at = _at.lerp(want, k)
	_dist = lerpf(_dist if _dist > 0.0 else dist, dist, k)
	_phase_now = phase
	cam.look_at_from_position(_at + _toward_cam * _dist, _at)
	var per_px := 2.0 * _dist * tan(deg_to_rad(cam.fov * 0.5)) / 720.0
	cam.h_offset = -jolt.x * per_px
	cam.v_offset = ((30.0 if phase == 1 else 0.0) + jolt.y) * per_px

# --- Flat labels over the picture --------------------------------------------

func _tag(at: Vector2, s: String, size: int, color: Color, back := Look.INK) -> void:
	var w := Look.head.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + 16.0
	_over.draw_rect(Rect2(at.x - w * 0.5, at.y - size * 0.95, w, size * 1.25), back)
	Look.text(_over, Look.head, at, s, size, color, 1)

func _draw_over() -> void:
	if sim == null: _draw_slots()
	else:
		if not sim.over: _draw_fork()
		if sim.prying:
			var d := on_screen(spot(Defs.room_right(sim.room)) + Vector3(0, 1.45, 0))
			_over.draw_rect(Rect2(d - Vector2(37, 4), Vector2(74, 10)), Look.INK)
			_over.draw_rect(Rect2(d - Vector2(35, 2), Vector2(70 * sim.doors[sim.room], 6)), Look.TEXT)
		for tool in sim.tools:
			if tool.off > 0.0: _tag(on_screen(slot_pos(tool.room, tool.slot) + Vector3(0, 1.5, 0)), "ON STRIKE", 18, Look.INK, Look.PAPER)
		if sim.debt > 5.0 and not sim.over: Look.text(_over, Look.head, on_screen(_ball.position) + Vector2(0, 6), str(int(sim.debt)), 18, Look.TEXT, 1)
		if _phase_now == 2: _draw_route()
	for q in _pops:
		var a := clampf((1.1 - q.t) * 3.0, 0.0, 1.0)
		var size := int(q.size * (1.0 + 0.5 * maxf(0.0, 1.0 - q.t * 8.0)))
		var at := on_screen(q.p) - Vector2(0, 40.0 * (1.0 - pow(1.0 - minf(q.t, 1.0), 3)))
		var w := Look.head.get_string_size(q.s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		_over.draw_string_outline(Look.head, at - Vector2(w * 0.5, 0), q.s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 7, Color(Look.INK, a))
		Look.text(_over, Look.head, at, q.s, size, Color(q.c, a), 1)
	for c in _to_vault:
		var k := clampf(c.t, 0.0, 1.0)
		var bend: Vector2 = Vector2(c.p.x, vault_at.y + 60.0)
		Look.coin(_over, (c.p as Vector2).bezier_interpolate(bend, bend, vault_at, k * k), lerpf(8.0, 5.0, k), cos(k * 14.0))

func _draw_slots() -> void:
	for room in plan.slots.size():
		for s in plan.slots[room]:
			var hot := hover == Vector2i(room, s)
			var taken := layout.any(func(q): return q.room == room and q.slot == s)
			if taken and not hot: continue
			var col := Look.TEXT if hot else Look.EDGE.lightened(0.15)
			if ghost != "" and not hot: col.a = 0.6 + 0.4 * sin(time * 4.0)
			var c := slot_pos(room, s)
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					var corner := c + Vector3(0.52 * sx, 0.02, 0.52 * sz)
					_over.draw_line(on_screen(corner), on_screen(corner - Vector3(0.26 * sx, 0, 0)), col, 2.5, true)
					_over.draw_line(on_screen(corner), on_screen(corner - Vector3(0, 0, 0.26 * sz)), col, 2.5, true)
	if ghost != "":
		var m := _over.get_local_mouse_position()
		if hover.x >= 0: m = slot_point(hover.x, hover.y) - Vector2(0, 14)
		Look.tool_icon(_over, ghost, m, 46, Look.TOOL_COLOR[ghost])

## At a fork, show the odds over each door, then which way it went.
func _draw_fork() -> void:
	if sim.looking():
		var odds := plan.exit_odds(sim.tools, sim.cell)
		for i in 2:
			_tag(_door_top(sim.cell, plan.exits[sim.cell][i]), "%d%%" % roundi(odds[i] * 100), 26, Look.GOLD_LIGHT if odds[i] >= 0.5 else Look.MUTED)
		_tag(on_screen(_courier.top() + Vector3(0, 0.3, 0)), "?", 30, Look.TEXT)
	elif _pick and _pick.t < 1.0:
		var i: int = plan.exits[_pick.from].find(_pick.to)
		_tag(_door_top(_pick.from, _pick.to), "%d%%" % roundi(_pick.odds[i] * 100), 26 + int(12.0 * maxf(0.0, 1.0 - _pick.t * 4.0)), Look.INK, Look.GOLD)

func _door_top(from: int, to: int) -> Vector2: return on_screen((center(from) + center(to)) * 0.5 + Vector3(0, 1.45, 0))

## In the report: the way they went, and what each room took.
func _draw_route() -> void:
	var last := center(0) + Vector3(-3, 0.05, 0)
	for k in sim.path.size():
		var c := center(sim.path[k]) + Vector3(0, 0.05, 0)
		_dots(last, c)
		last = c
	_dots(last, spot(sim.x) + Vector3(0, 0.05, 0))
	for cell in _room_taken:
		_tag(on_screen(center(cell) + Vector3(0, 0.1, 0)), "%d taken" % _room_taken[cell], 20, Look.GOLD)

func _dots(a: Vector3, b: Vector3) -> void:
	var n := int(a.distance_to(b) / 0.4)
	for i in n: _over.draw_circle(on_screen(a.lerp(b, float(i) / n)), 3.0, Look.GOLD, true, -1.0, true)
