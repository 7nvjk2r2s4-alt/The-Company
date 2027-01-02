class_name City
extends Node3D
## The rest of the town at night: towers in steps, other couriers' floors with a light on, two searchlights, a
## sign that says who owns it all, and an airship going round with the same name on it.
## The camera only ever looks from one side, so only the walls it can see are here, and it's all one mesh.

const BLOCK := 12.0                # from the middle of one plot to the middle of the next
const WIDE := 8.6
const REACH := 5                   # plots each way
const SIGN := Vector3(18, 0, 6)     # the roof with the sign on it, to the right of the paywall
const KINDS := {"wall": 0.0, "roof": 0.4, "floor": 0.6, "lamp": 1.0}

var floor_no := 0
var street := -0.9
var billboard := Node3D.new()
var _v := PackedVector3Array()
var _uv := PackedVector2Array()
var _uv2 := PackedVector2Array()
var _c := PackedColorArray()

func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in range(-REACH, REACH):
		for k in range(-REACH, REACH):
			var at := Vector3((i + 0.5) * BLOCK, 0, (k + 0.5) * BLOCK)
			var seed_of := rng.randf()
			var tall := rng.randf()
			if absf(at.x) < 13.0 and absf(at.z) < 13.0: continue      # his
			_plot(at, seed_of, tall)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _v
	arrays[Mesh.ARRAY_TEX_UV] = _uv
	arrays[Mesh.ARRAY_TEX_UV2] = _uv2
	arrays[Mesh.ARRAY_COLOR] = _c
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/city.gdshader")
	m.render_priority = 10            # after the building, and before the streets
	m.set_shader_parameter("dark", Look.dark(floor_no))
	m.set_shader_parameter("pale", Look.pale(floor_no))
	m.set_shader_parameter("glow", Look.neon(floor_no))
	m.set_shader_parameter("street", street)
	Kit.add(self, mesh, Vector3.ZERO, m).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 2: _searchlight(i)
	_billboard()

## How high a roof can be here without getting between you and him.
func _most(at: Vector3) -> float:
	var near := (at.z - at.x) * 0.7071 + WIDE * 0.5 - 12.7
	return 99.0 if near < 0.0 else near * 0.42 - 3.4

func _plot(at: Vector3, seed_of: float, tall: float) -> void:
	var far := (at.x - at.z) * 0.7071
	var top := minf(street + 3.0 + tall * 9.0 + clampf(far - 16.0, 0.0, 20.0) * 0.16, _most(at))
	if top < street + 1.4: top = street + 1.0 + tall * 0.6
	if at == SIGN: top = _sign_roof()
	var high := top - street
	if seed_of < 0.34 or high < 3.3:            # somebody else's floor
		_block(at, WIDE, street, top, seed_of, "floor")
		return
	var w := WIDE
	var y := street
	var steps := 3 if high > 7.0 else 2
	for s in steps:
		var up: float = high * [0.52, 0.30, 0.18][s] if steps == 3 else high * [0.66, 0.34][s]
		_block(at, w, y, y + up, seed_of + s * 0.07, "roof")
		y += up
		w *= 0.64
	if seed_of > 0.6:                          # a mast, with a light on it
		_block(at, 0.9, y, y + 1.4, seed_of, "roof")
		_block(at, 0.16, y + 1.4, y + 3.6, seed_of, "roof")
		_block(at, 0.34, y + 3.6, y + 3.94, seed_of, "lamp")

func _block(at: Vector3, w: float, low: float, top: float, seed_of: float, lid: String) -> void:
	var h := w * 0.5
	var wall: String = "lamp" if lid == "lamp" else "wall"
	_face(Vector3(at.x - h, top, at.z + h), Vector3(w, 0, 0), Vector3(0, low - top, 0), seed_of, wall, 0.75)
	_face(Vector3(at.x - h, top, at.z - h), Vector3(0, 0, w), Vector3(0, low - top, 0), seed_of + 0.31, wall, 0.25)
	_face(Vector3(at.x - h, top, at.z - h), Vector3(w, 0, 0), Vector3(0, 0, w), seed_of, lid, 0.5)

func _face(from: Vector3, across: Vector3, down: Vector3, seed_of: float, kind: String, light: float) -> void:
	var size := Vector2(across.length(), down.length())
	for q in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
		_v.append(from + across * q.x + down * q.y)
		_uv.append(q * size)
		_uv2.append(size)
		_c.append(Color(fposmod(seed_of, 1.0), KINDS[kind], light))

func _searchlight(i: int) -> void:
	var quad := ArrayMesh.new()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO])
	arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	quad.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/shaft.gdshader")
	m.set_shader_parameter("color", Look.pale(floor_no))
	m.set_shader_parameter("strength", 0.2)
	m.set_shader_parameter("sweep", float(i))
	var n := Kit.add(self, quad, [Vector3(46, 13, -14), Vector3(8, 12, -46)][i], m)
	Pace.haze(n)
	n.custom_aabb = AABB(Vector3(-80, -40, -80), Vector3(160, 80, 160))

## Low enough to clear the notes you've taken, which pile up in front of it.
func _sign_roof() -> float: return maxf(street + 1.2, -3.1)

## What the whole town can read from its bed.
func _billboard() -> void:
	var at := SIGN + Vector3(0.9, _sign_roof(), 2.9)
	var n := billboard
	n.position = at
	n.rotation.y = -PI / 4
	add_child(n)
	var back := glow(Look.dark(floor_no).darkened(0.3))
	Kit.box(n, Vector3(7.4, 2.5, 0.2), Vector3(0, 1.8, 0), back)
	for i in 5: Kit.box(n, Vector3(0.12, 0.6, 0.12), Vector3(-3.0 + i * 1.5, 0.3, 0), back)
	Kit.merge(n)
	Kit.words(n, "THE", 0.5, Vector3(0, 2.56, 0.14), Look.pale(floor_no))
	Kit.words(n, "COMPANY", 1.2, Vector3(0, 1.6, 0.14), Look.neon(floor_no), Look.sign)
	var round_it: Array[Transform3D] = []
	for i in 21: for y: float in [0.6, 3.0]: round_it.append(Transform3D(Basis.IDENTITY, Vector3((i - 10) * 0.36, y, 0.14)))
	for i in 6: for s: float in [-1.0, 1.0]: round_it.append(Transform3D(Basis.IDENTITY, Vector3(s * 3.6, 0.94 + i * 0.344, 0.14)))
	bulbs(n, round_it, 0.10)

## One flat color that needs no light: a window with somebody in. Kit.merge joins these like anything else.
static func glow(color: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/marquee.gdshader")
	for part in ["on", "off"]: m.set_shader_parameter(part, color)
	return m

## Bulbs that chase each other round a sign, in one draw.
static func bulbs(parent: Node, places: Array[Transform3D], r: float) -> void:
	var one := SphereMesh.new()
	one.radius = r
	one.height = r * 2.0
	one.radial_segments = 6
	one.rings = 3
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = one
	mm.instance_count = places.size()
	for i in places.size(): mm.set_instance_transform(i, places[i])
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/marquee.gdshader")
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(n)
