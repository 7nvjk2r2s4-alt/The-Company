class_name Building
extends Node3D
## One floor of the building: walls, doors, furniture, the gate, and the storeys you have already lost below it.
## All of it is underprint (pale, in the floor's own color) except the gate, which takes money.

const SIZE := 6.0                 # metres along one room
const EDGE := SIZE * 1.5          # from the middle of the block to its outer walls
const DOOR_H := 1.35
const GAP := 1.5                  # doorway width
const STOREY := 2.8
const STUFF := ["desk", "shelf", "rack", "stand", "bust"]

var plan: FloorPlan
var floor_no := 0                 # how high up: its color, and the storeys underneath
var dept := 0                     # who works here: the furniture and the tiles
var doors := {}                   # Vector2i(from, to) -> where its hinge is
var bars: MeshInstance3D          # they go down together
var pieces: Array[Transform3D] = []      # where the furniture stands, for whatever moves on it
var beat := 0.0                   # 1 when a coin has just gone in
var slots: Array[Vector3] = []    # where each coin sits in the gate

var _glass: ShaderMaterial      # the windows, which are the only neon up here
var _print: ShaderMaterial        # walls and furniture
var _dark: ShaderMaterial         # skirting, frames, things that need to read a little stronger
var _tiles := ShaderMaterial.new()
var _dust := ShaderMaterial.new()
var city: City                    # everything else there is to look at
var _leaves: Array[MultiMeshInstance3D] = []      # every door in the building, frame and panels
var _which := {}                  # door -> which one it is in there
var _set := Node3D.new()          # everything that never moves; joined into a few meshes at the end
var _slots_empty: MultiMeshInstance3D
var _slots_full: MultiMeshInstance3D
var _full := 0
var _boards := {}                 # locked door -> its boards

func _ready() -> void:
	var ink: Color = Look.NOTES[floor_no].ink
	_print = Kit.print_pale(ink.darkened(0.3), 0.72, Look.dim(floor_no))
	_dark = Kit.print_pale(ink.darkened(0.35), 0.9, Look.dim(floor_no, Look.PAPER_DARK))
	_glass = City.glow(Look.neon(floor_no).lerp(Look.dark(floor_no), 0.25))
	for m in [_print, _dark]: m.set_shader_parameter("dusk", Look.night(floor_no))
	add_child(_set)
	_ground()
	city = City.new()
	city.floor_no = floor_no
	city.street = _street()
	add_child(city)
	_storeys()
	_rooms()
	_dusty()
	_furnish()
	_gate()
	_hang_doors()
	Kit.merge(_set, true)

func center(cell: int) -> Vector3:
	var g := plan.grid[cell]
	return Vector3((g.x - 1) * SIZE, 0, (g.y - 1) * SIZE)

# --- The outside ---------------------------------------------------------------

func _ground() -> void:
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(260, 260)
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/note_paper.gdshader")
	m.render_priority = 20             # printed last, so nobody works out the streets under the building
	m.set_shader_parameter("paper", Look.dark(floor_no))
	m.set_shader_parameter("ink", Look.pale(floor_no))
	m.set_shader_parameter("hidden", Look.neon(floor_no))
	m.set_shader_parameter("petals", 18.0 + floor_no * 6.0)
	m.set_shader_parameter("tall", 2.5 - _street())
	Kit.add(self, sheet, Vector3(0, _street(), 0), m).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _street() -> float: return -0.9 - floor_no * STOREY

## The floors they have already paid their way out of, each still in its own color.
func _storeys() -> void:
	for i in floor_no + 1:
		var ground := i == floor_no
		var top := -0.3 - i * STOREY
		var h := (0.6 if ground else STOREY)
		var color: Color = Look.NOTES[maxi(0, floor_no - 1 - i)].ink
		var wall := Kit.print_pale(color.darkened(0.3), 0.7, Look.dim(maxi(0, floor_no - 1 - i)).darkened(0.35))
		var trim := Kit.print_pale(color.darkened(0.35), 0.9, Look.dim(maxi(0, floor_no - 1 - i), Look.PAPER_DARK).darkened(0.35))
		var lit := City.glow(Look.neon(maxi(0, floor_no - 1 - i)).lerp(Look.dark(floor_no), 0.35))
		var wide := EDGE * 2.0 + (0.7 if ground else 0.0)
		Kit.box(_set, Vector3(wide, h, wide), Vector3(0, top - h * 0.5, 0), wall)
		Kit.box(_set, Vector3(wide + 0.35, 0.16, wide + 0.35), Vector3(0, top - 0.08, 0), trim)
		if ground: continue
		for q in 9:
			var o := -EDGE + 1.0 + q * 2.0
			for side in 2:
				var at := Vector3(o, top - 1.45, EDGE + 0.02) if side == 0 else Vector3(-EDGE - 0.02, top - 1.45, o)
				var wide_x := side == 0
				Kit.box(_set, _flat(1.0, 1.5, 0.10, wide_x), at, trim)
				# Somebody's working late.
				var late := (q * 5 + i * 3 + side * 4) % 7 < 2
				for v: float in [0.36, -0.36]: Kit.box(_set, _flat(0.82, 0.62, 0.14, wide_x), at + Vector3(0, v, 0), lit if late else wall)
				Kit.box(_set, _flat(1.25, 0.10, 0.34, wide_x), at - Vector3(0, 0.80, 0), trim)
				for k in 2: Kit.box(_set, _flat(0.34 - k * 0.16, STOREY - 0.2, 0.18 + k * 0.14, wide_x), at + (Vector3(1.0, 0.05, 0) if wide_x else Vector3(0, 0.05, 1.0)), trim if k else wall)

func _flat(w: float, h: float, d: float, wide_x: bool) -> Vector3: return Vector3(w, h, d) if wide_x else Vector3(d, h, w)

# --- Rooms --------------------------------------------------------------------

func _rooms() -> void:
	_tiles.shader = preload("res://shaders/floor.gdshader")
	_tiles.render_priority = 1        # after the walls that stand in front of it
	_tiles.set_shader_parameter("ink", Look.PAPER.lerp(Look.NOTES[floor_no].ink.darkened(0.25), 0.75))
	_tiles.set_shader_parameter("dim", Look.dim(floor_no))
	_tiles.set_shader_parameter("hidden", Look.NOTES[floor_no].hidden)
	_tiles.set_shader_parameter("pattern", dept)
	_tiles.set_shader_parameter("dusk", Look.night(floor_no))
	Kit.box(self, Vector3(EDGE * 2.0, 0.3, EDGE * 2.0), Vector3(0, -0.15, 0), _tiles).layers = SunMap.SEEN | SunMap.STILL
	for cell in plan.exits.size():
		var c := center(cell)
		for to in plan.exits[cell]:
			var along := (center(to) - c).normalized()
			var mid := c + along * SIZE * 0.5
			_wall_with_door(mid, along, 0.7)
			var hinge := mid - Vector3(absf(along.z), 0, absf(along.x)) * GAP * 0.5
			doors[Vector2i(cell, to)] = Transform3D(Basis(Vector3.UP, 0.0 if along.z > 0.5 else -PI / 2), hinge)
	for i in 3:
		var o := (i - 1) * SIZE
		_back_wall(Vector3(o, 0, -EDGE), true)
		if i < 2: _back_wall(Vector3(EDGE, 0, o), false)
		_low_wall(Vector3(o, 0, EDGE), true)
		if i > 0: _low_wall(Vector3(-EDGE, 0, o), false)
	_wall_with_door(Vector3(-EDGE, 0, -SIZE), Vector3.RIGHT, 0.35)
	Kit.box(_set, Vector3(2.0, 0.3, 2.6), Vector3(-EDGE - 1.05, -0.15, -SIZE), _dark)
	for i in 3 if floor_no == 0 else 9: Kit.box(_set, Vector3(0.5, 0.2, 2.6), Vector3(-EDGE - 2.25 - i * 0.45, -0.3 - i * 0.2, -SIZE), _print)

func _back_wall(mid: Vector3, wide_x: bool) -> void:
	var h := 2.5
	var inward := Vector3(0, 0, 1) if wide_x else Vector3(-1, 0, 0)
	var along := Vector3(1, 0, 0) if wide_x else Vector3(0, 0, 1)
	Kit.box(_set, _flat(SIZE + 0.2, h, 0.2, wide_x), mid + Vector3(0, h * 0.5, 0), _print)
	for i in 3: Kit.box(_set, _flat(SIZE + 0.1, 0.11, 0.44 - i * 0.12, wide_x), mid + Vector3(0, h - 0.04 + i * 0.11, 0), _dark if i != 1 else _print)
	Kit.box(_set, _flat(SIZE, 0.26, 0.30, wide_x), mid + Vector3(0, 0.13, 0), _dark)
	_bands(mid, SIZE, 0.2, 0.74, wide_x)
	for s: float in [-1.0, 1.0]:
		var at := mid + inward * 0.09 + Vector3(0, 1.66, 0) + along * s * 1.45
		Kit.box(_set, _flat(1.5, 1.05, 0.10, wide_x), at, _dark)
		Kit.box(_set, _flat(1.0, 0.16, 0.12, wide_x), at + Vector3(0, 0.56, 0), _dark)
		for q: float in [-1.0, 1.0]:
			Kit.box(_set, _flat(0.60, 0.84, 0.13, wide_x), at + along * q * 0.35, _glass)
			for k in 6: Kit.box(_set, _flat(0.60, 0.075, 0.19, wide_x), at + along * q * 0.35 + Vector3(0, 0.37 - k * 0.145, 0), _dark)      # blinds
	# A lamp between them: five bars, the tallest in the middle.
	var lamp := mid + inward * 0.13 + Vector3(0, 1.28, 0)
	for k in 5:
		var up := 0.86 - 0.24 * absf(k - 2.0)
		Kit.box(_set, _flat(0.06, up, 0.08, wide_x), lamp + Vector3(0, up * 0.5, 0) + along * (k - 2.0) * 0.11, _dark)
	Kit.box(_set, _flat(0.62, 0.07, 0.14, wide_x), lamp + Vector3(0, 0.02, 0), _print)
	for s: float in [-1.0, 1.0]: _pylon(mid + along * s * SIZE * 0.5, 0.52, h + 0.16)

## The light from outside, in the dust: three sheets of it from every window, down to the stripes on the floor.
func _dusty() -> void:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	for i in 5:
		var wide_x := i < 3
		for s: float in [-1.45, 1.45]:
			for k in 3:
				var high := 2.0 - k * 0.34
				var out := 3.0 - k * 1.0
				for q in [[-0.66, 0.0], [0.66, 0.0], [0.66, 1.0], [-0.66, 0.0], [0.66, 1.0], [-0.66, 1.0]]:
					var in_from: float = 0.16 + (out - 0.16) * q[1]
					var along: float = s + q[0] - in_from * 0.62
					var y: float = high * (1.0 - q[1]) + 0.02
					v.append(Vector3((i - 1) * SIZE + along, y, -EDGE + in_from) if wide_x else Vector3(EDGE - in_from, y, (i - 4) * SIZE - along))
					uv.append(Vector2(q[0] / 1.32 + 0.5, q[1]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_TEX_UV] = uv
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_dust.shader = preload("res://shaders/shaft.gdshader")
	_dust.set_shader_parameter("color", Look.neon(floor_no))
	_dust.set_shader_parameter("strength", 0.17)
	var n := Kit.add(self, mesh, Vector3.ZERO, _dust)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Pace.haze(n)

## Three thin lines along a wall. They're on everything here that wants to look as if it's going somewhere.
func _bands(mid: Vector3, wide: float, thick: float, y: float, wide_x: bool) -> void:
	for i in 3: Kit.box(_set, _flat(wide, 0.045, thick + 0.07, wide_x), mid + Vector3(0, y + i * 0.095, 0), _dark)

## A pier that goes up in steps.
func _pylon(at: Vector3, w: float, h: float) -> void:
	Kit.box(_set, Vector3(w + 0.14, 0.3, w + 0.14), at + Vector3(0, 0.15, 0), _dark)
	Kit.box(_set, Vector3(w, h, w), at + Vector3(0, h * 0.5, 0), _print)
	Kit.box(_set, Vector3(w * 0.66, h + 0.24, w * 0.66), at + Vector3(0, (h + 0.24) * 0.5, 0), _dark)
	Kit.box(_set, Vector3(w * 0.32, h + 0.5, w * 0.32), at + Vector3(0, (h + 0.5) * 0.5, 0), _print)

func _low_wall(mid: Vector3, wide_x: bool) -> void:
	Kit.box(_set, _flat(SIZE + 0.2, 0.35, 0.2, wide_x), mid + Vector3(0, 0.17, 0), _print)
	for i in 2: Kit.box(_set, _flat(SIZE + 0.3, 0.07, 0.36 - i * 0.16, wide_x), mid + Vector3(0, 0.36 + i * 0.07, 0), _dark)
	for s: float in [-1.0, 1.0]: _pylon(mid + (Vector3(1, 0, 0) if wide_x else Vector3(0, 0, 1)) * s * SIZE * 0.5, 0.42, 0.42)

func _wall_with_door(mid: Vector3, along: Vector3, h: float) -> void:
	var side := Vector3(absf(along.z), 0, absf(along.x))
	var wide_x := side.x > 0.5
	var part := (SIZE - GAP) * 0.5
	for s: float in [-1.0, 1.0]:
		var c: Vector3 = mid + side * s * (GAP + part) * 0.5
		Kit.box(_set, _flat(part, h, 0.16, wide_x), c + Vector3(0, h * 0.5, 0), _print)
		for i in 2: Kit.box(_set, _flat(part, 0.07, 0.28 - i * 0.14, wide_x), c + Vector3(0, h + i * 0.07, 0), _dark)
		if h > 0.5: _bands(c, part, 0.16, h * 0.42, wide_x)
		_pylon(mid + side * s * (GAP * 0.5 + 0.13), 0.26, DOOR_H + 0.02)

func _hang_doors() -> void:
	var one := Node3D.new()
	Kit.box(one, Vector3(GAP, DOOR_H, 0.09), Vector3(GAP * 0.5, DOOR_H * 0.5, 0), _dark)
	Kit.box(one, Vector3(GAP * 0.8, DOOR_H - 0.16, 0.12), Vector3(GAP * 0.5, DOOR_H * 0.5, 0), _print)
	var porthole := City.glow(Look.neon(floor_no).lerp(Look.night(floor_no), 0.68))
	for q in 2:                    # a porthole, and the three lines
		Kit.cyl(one, [0.27, 0.19][q], [0.15, 0.17][q], Vector3(GAP * 0.5, DOOR_H * 0.68, 0), [_dark, porthole][q]).rotation.x = PI / 2
	for i in 3: Kit.box(one, Vector3(GAP * (0.8 - i * 0.16), 0.06, 0.15), Vector3(GAP * (0.9 - (0.8 - i * 0.16) * 0.5), 0.44 - i * 0.13, 0), _dark)
	for z in [0.1, -0.1]: Kit.box(one, Vector3(0.07, 0.3, 0.07), Vector3(GAP * 0.9, 0.66, z), _dark)
	Kit.merge(one)
	for d in doors: _which[d] = _which.size()
	for n in one.get_children(): if n is MeshInstance3D and not n.is_queued_for_deletion(): _leaves.append(Kit.crowd(self, n.mesh, doors.values(), n.material_override))
	one.free()

func open_door(d: Vector2i, open: float) -> void:
	if doors.has(d): for n in _leaves: n.multimesh.set_instance_transform(_which[d], doors[d] * Transform3D(Basis(Vector3.UP, -1.9 * open), Vector3.ZERO))

## How brightly each room is printed: the one he's in is cleaner paper.
func light(rooms: Array[float]) -> void:
	var by_place := PackedFloat32Array()
	by_place.resize(9)
	for cell in rooms.size(): by_place[plan.grid[cell].y * 3 + plan.grid[cell].x] = rooms[cell]
	_tiles.set_shader_parameter("lit", by_place)
	var most := rooms.find(rooms.max())
	var at := center(most)
	var spot := clampf((rooms[most] - 0.5) * 2.0, 0.0, 1.0)
	var ahead: Array = range(rooms.size()).filter(func(c): return c != most and rooms[c] > rooms.min() + 0.02)
	ahead.sort_custom(func(a, b): return rooms[a] > rooms[b])
	var on := Vector2.ZERO
	var where := Vector4.ZERO
	for i in mini(2, ahead.size()):
		var c := center(ahead[i])
		on[i] = clampf((rooms[ahead[i]] - rooms.min()) * 1.7, 0.0, 1.0)
		where[i * 2] = c.x
		where[i * 2 + 1] = c.z
	for m in [_print, _dark, _dust]:
		m.set_shader_parameter("room", Vector4(at.x, at.z, spot, 1.0 - rooms.min() * 1.2))
		m.set_shader_parameter("ahead", where)
		m.set_shader_parameter("ahead_lit", on)

## Boards over every door that is locked for good.
func board_up() -> void:
	for d in plan.locked:
		if _boards.has(d): continue
		var n := Node3D.new()
		n.position = (center(d.x) + center(d.y)) * 0.5 + Vector3(0, DOOR_H * 0.55, 0)
		n.rotation.y = 0.0 if d.y - d.x == 3 else PI / 2
		add_child(n)
		_boards[d] = n
		var plank := Kit.print_heavy()
		for s: float in [-1.0, 1.0]: Kit.box(n, Vector3(GAP * 1.3, 0.2, 0.34), Vector3.ZERO, plank).rotation.z = s * 0.55
		Kit.join(n)

# --- The gate ------------------------------------------------------------------

func gate_at() -> Vector3: return Vector3(EDGE, 0, SIZE)

func _gate() -> void:
	var at := gate_at()
	var heavy := Kit.print_heavy()
	var pale := Kit.print_heavy(Look.PAPER_LIGHT, Look.INK, Color.BLACK, 0.55)
	var black := Kit.print_dark()
	var front := Node3D.new()
	add_child(front)
	var part := (SIZE - GAP) * 0.5
	# A picture house with one picture on. Everything about it goes up, except the bars.
	for s: float in [-1.0, 1.0]:
		Kit.box(_set, Vector3(0.2, 2.5, part), at + Vector3(0, 1.25, s * (GAP + part) * 0.5), _print)
		var foot := at + Vector3(-0.25, 0, s * (GAP * 0.5 + 0.32))
		for i in 2: Kit.box(front, Vector3(0.74 - i * 0.12, 0.14, 0.74 - i * 0.12), foot + Vector3(0, 0.07 + i * 0.14, 0), heavy)
		Kit.box(front, Vector3(0.34, 1.9, 0.5), foot + Vector3(0.05, 1.2, 0), black)
		for i in 3: Kit.box(front, Vector3(0.16, 1.9, 0.07), foot + Vector3(-0.17, 1.2, (i - 1) * 0.19), pale)
		for i in 4:                 # fins, each one lower than the last
			var up: float = [5.0, 4.4, 3.7, 2.9][i]
			Kit.box(front, Vector3(0.62 - i * 0.1, up, 0.15), at + Vector3(-0.16 + i * 0.03, up * 0.5, s * (2.06 + i * 0.19)), black if i % 2 == 0 else heavy)
	Kit.box(front, Vector3(0.9, 0.5, 3.96), at + Vector3(-0.22, 2.38, 0), black)
	Kit.box(front, Vector3(1.0, 0.07, 3.96), at + Vector3(-0.22, 2.09, 0), pale)
	Kit.box(front, Vector3(0.3, 1.36, 3.96), at + Vector3(-0.1, 3.3, 0), black)
	for i in 4: Kit.box(front, Vector3(0.6 - i * 0.1, 0.2, 3.96 - i * 0.84), at + Vector3(-0.14, 4.06 + i * 0.2, 0), black if i % 2 == 0 else heavy)
	for i in 9:                     # the sun coming up behind it
		var lean := (i - 4) * 0.30
		var ray := Kit.box(front, Vector3(0.10, 1.5 - 0.14 * absf(i - 4.0), 0.13), Vector3.ZERO, heavy if i % 2 else black)
		ray.position = at + Vector3(0.1, 4.2 + cos(lean) * 0.95, sin(lean) * 1.15)
		ray.rotation.x = lean
	Kit.in_the_sun(Kit.join(front), true)
	Kit.box(front, Vector3(0.04, 0.44, 3.2), at + Vector3(-0.68, 2.38, 0), Kit.flat(Look.PAPER_LIGHT))
	var sign := Kit.words(self, "PAYWALL", 0.52, at + Vector3(-0.72, 2.37, 0), Look.INK, Look.number)
	sign.rotation.y = -PI / 2
	var round_it: Array[Transform3D] = []
	for i in 15:
		for y: float in [2.79, 3.90]: round_it.append(Transform3D(Basis.IDENTITY, at + Vector3(-0.28, y, (i - 7) * 0.262)))
	for i in 3:
		for s: float in [-1.0, 1.0]: round_it.append(Transform3D(Basis.IDENTITY, at + Vector3(-0.28, 3.07 + i * 0.28, s * 1.834)))
	City.bulbs(self, round_it, 0.055)
	var row := Node3D.new()
	add_child(row)
	for i in 6: Kit.cyl(row, 0.05, 2.0, at + Vector3(0, 0, -0.6 + i * 0.24), heavy)
	bars = Kit.join(row)
	bars.position.y = 1.0
	for i in 10: Kit.box(_set, Vector3(0.45, 0.25 * (i + 1), 2.2), at + Vector3(0.6 + i * 0.45, 0.125 * (i + 1) - 0.1, 0), _print)

## A slot for every coin the gate wants. The coins you can see in it are the coins they paid.
## The gate is a music box, so its coins hop on every note, the newest one highest.
func dance(dt: float) -> void:
	if beat <= 0.0 or _slots_full == null: return
	beat = maxf(0.0, beat - dt * 5.0)
	var mm := _slots_full.multimesh
	var lying := Basis(Vector3(0, 0, 1), PI / 2)
	for i in range(maxi(0, mm.visible_instance_count - 60), mm.visible_instance_count):
		var newest := i == mm.visible_instance_count - 1
		var hop := beat * (0.24 if newest else (0.05 if i % 2 == mm.visible_instance_count % 2 else 0.0))
		mm.set_instance_transform(i, Transform3D(lying.scaled(Vector3.ONE * (1.0 + (0.8 * beat if newest else 0.0))), slots[i] - Vector3(0.03 + hop, 0, 0)))

func set_gate(total: int, paid: int) -> void:
	if slots.size() != total:
		for n in [_slots_empty, _slots_full]: if n: n.queue_free()
		slots.clear()
		var rows := clampi(ceili(total / 26.0), 3, 7)
		var per_row := ceili(total / float(rows))
		var gap := minf(0.3, 3.4 / per_row)
		var r := minf(0.115, gap * 0.46)
		for i in total:
			@warning_ignore("integer_division")
			var row := i / per_row
			slots.append(gate_at() + Vector3(-0.28, 3.75 - row * 0.92 / (rows - 1), (i % per_row - (per_row - 1) * 0.5) * gap))
		var lying := Basis(Vector3(0, 0, 1), PI / 2)
		_slots_empty = Kit.many(self, Kit.coin_mesh(r, 0.02), total, Kit.paint(Color.WHITE))
		_slots_full = Kit.many(self, Kit.coin_mesh(r * 1.08, 0.09), total, Kit.paint(Color.WHITE))
		for i in total:
			_slots_empty.multimesh.set_instance_transform(i, Transform3D(lying, slots[i]))
			_slots_empty.multimesh.set_instance_color(i, Look.FADED)
			_slots_full.multimesh.set_instance_transform(i, Transform3D(lying, slots[i] - Vector3(0.03, 0, 0)))
			_slots_full.multimesh.set_instance_color(i, Look.GOLD if i % 2 else Look.GOLD.darkened(0.08))
		_slots_empty.multimesh.visible_instance_count = total
	_slots_full.multimesh.visible_instance_count = clampi(paid, 0, total)

# --- Furniture -------------------------------------------------------------------

func _furnish() -> void:
	var kind: String = STUFF[dept]
	var things := RoomThings.new()
	things.pale = _print
	things.dark = _dark
	things.lamp = City.glow(Look.neon(floor_no))
	for cell in plan.exits.size():
		var thing := thing_in(cell)
		if thing != "":
			var at := Transform3D(Basis.IDENTITY, center(cell) + RoomThings.SPOT)
			things.build(_stand(at), thing, dept)
			match [kind, thing]:      # what knows he's there (see Watchers)
				["desk", "door"], ["desk", "pigeonholes"]: pieces.append(at)
				["rack", "reels"], ["rack", "mainframe"]: pieces.append(at.translated(Vector3(0, 0, -0.12)))
				["bust", "statue"]: pieces.append(at.translated(Vector3(0, 0.34, -0.06)))
		elif cell == 0:
			for spot: Vector3 in [Vector3(-2.1, 0, -2.1), Vector3(2.1, 0, 2.1)]:
				var at := Transform3D(Basis.IDENTITY, center(cell) + spot)
				if spot.x < 0.0 and kind != "stand": _plant(_stand(at))
				else:
					_piece(_stand(at), kind)
					if kind != "shelf": pieces.append(at)
		if kind == "shelf" and plan.grid[cell].x < 2:      # the Archive's shelves run along the walls, so nobody sees into the next room
			var at := Transform3D(Basis(Vector3.UP, -PI / 2), center(cell) + Vector3(2.72, 0, -1.9))
			_shelf(_stand(at), 2.0)
			pieces.append(at)

func _stand(at: Transform3D) -> Node3D:
	var n := Node3D.new()
	n.transform = at
	_set.add_child(n)
	return n

## The one big thing in a room, or "" in the one he comes in by and the one with the paywall.
func thing_in(cell: int) -> String: return Defs.ROOMS_ON[dept][cell].get("thing", "")

func _plant(n: Node3D) -> void:
	for i in 3: Kit.cyl(n, 0.24 + i * 0.07, 0.17, Vector3(0, 0.085 + i * 0.17, 0), _dark if i % 2 == 0 else _print)
	for i in 9:
		var a := i * TAU / 9.0
		var lean := 0.35 + 0.35 * (i % 3) / 2.0
		var leaf := Kit.pill(n, 0.09, 1.1 - 0.18 * (i % 3), Vector3(cos(a) * 0.26 * lean * 2.0, 0.98 - 0.1 * (i % 3), sin(a) * 0.26 * lean * 2.0), _print if i % 2 else _dark)
		leaf.rotation = Vector3(sin(a) * lean, 0, -cos(a) * lean)

func _shelf(n: Node3D, h: float) -> void:
	Kit.box(n, Vector3(1.9, h, 0.42), Vector3(0, h * 0.5, 0), _dark)
	for i in 2: Kit.box(n, Vector3(1.4 - i * 0.6, 0.12, 0.36), Vector3(0, h + 0.06 + i * 0.12, 0), _print if i else _dark)
	for row in 4:
		for q in 6:
			var tall := 0.30 + 0.08 * ((q * 7 + row * 3) % 3) / 2.0
			Kit.box(n, Vector3(0.26, tall, 0.12), Vector3(-0.76 + q * 0.305, 0.12 + row * h * 0.245 + tall * 0.5, 0.2), _print)

func _piece(n: Node3D, kind: String) -> void:
	match kind:
		"desk":
			Kit.box(n, Vector3(1.1, 0.1, 0.9), Vector3(0, 0.76, 0), _print)
			for s: float in [-1.0, 1.0]:      # round at both ends, like a liner
				Kit.cyl(n, 0.45, 0.1, Vector3(0.55 * s, 0.76, 0), _print)
				for i in 4: Kit.cyl(n, 0.40 - 0.03 * (i % 2), 0.175, Vector3(0.55 * s, 0.09 + i * 0.175, 0), _dark if i % 2 == 0 else _print)
			Kit.box(n, Vector3(0.6, 0.34, 0.46), Vector3(-0.1, 0.98, -0.1), _dark)
			Kit.box(n, Vector3(0.44, 0.05, 0.3), Vector3(-0.1, 1.17, -0.18), _print)
			Kit.box(n, Vector3(0.36, 0.16, 0.44), Vector3(0.62, 0.89, 0.05), _print)
		"shelf": _shelf(n, 1.7)
		"rack":
			for i in 2:
				var x := -0.5 + i * 1.0
				Kit.box(n, Vector3(0.9, 2.0, 0.8), Vector3(x, 1.0, 0), _dark)
				for k in 2: Kit.box(n, Vector3(0.62 - k * 0.3, 0.12, 0.66 - k * 0.2), Vector3(x, 2.06 + k * 0.12, 0), _print if k == 0 else _dark)
				for q in 5: Kit.box(n, Vector3(0.7, 0.12, 0.05), Vector3(x, 0.3 + q * 0.2, 0.41), _print)
		"stand":
			Kit.cyl(n, 0.9, 0.12, Vector3(0, 0.06, 0), _print)
			Kit.cyl(n, 0.76, 0.2, Vector3(0, 0.2, 0), _dark)
			Kit.cyl(n, 0.6, 0.14, Vector3(0, 0.37, 0), _print)
			Kit.box(n, Vector3(0.62, 0.62, 0.62), Vector3(0, 0.76, 0), _print).rotation.y = 0.5
			Kit.box(n, Vector3(0.66, 0.5, 0.16), Vector3(0, 0.76, 0), _dark).rotation.y = 0.5
			Kit.box(n, Vector3(0.16, 0.5, 0.66), Vector3(0, 0.76, 0), _dark).rotation.y = 0.5
		"bust":
			Kit.box(n, Vector3(0.94, 0.16, 0.94), Vector3(0, 0.08, 0), _dark)
			Kit.box(n, Vector3(0.7, 1.0, 0.7), Vector3(0, 0.5, 0), _print)
			for k in 3:
				Kit.box(n, Vector3(0.10, 0.84, 0.78), Vector3((k - 1) * 0.22, 0.5, 0), _dark)
				Kit.box(n, Vector3(0.78, 0.84, 0.10), Vector3(0, 0.5, (k - 1) * 0.22), _dark)
			Kit.box(n, Vector3(0.96, 0.12, 0.96), Vector3(0, 1.04, 0), _dark)
			Kit.pill(n, 0.3, 0.74, Vector3(0, 1.22, 0), _dark).rotation.z = PI / 2
