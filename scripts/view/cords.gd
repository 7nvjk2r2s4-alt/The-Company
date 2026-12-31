class_name Cords
extends Node3D
## The curly cords between the Company's telephones and his ear. However far he gets, they stretch.

const TURNS := 17
const ROUND := 6                  # pieces in one turn
const MOST := 8                   # cords at once

var _bits: MultiMeshInstance3D
var _paths := {}                  # which phone -> {a, b, sag}
var _n := 0

func _ready() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var bit := BoxMesh.new()
	mm.mesh = bit
	mm.instance_count = TURNS * ROUND * MOST
	mm.visible_instance_count = 0
	_bits = MultiMeshInstance3D.new()
	_bits.multimesh = mm
	_bits.material_override = Kit.flat(Look.INK)
	_bits.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bits.custom_aabb = AABB(Vector3(-15, -5, -15), Vector3(30, 20, 30))
	add_child(_bits)

func start() -> void:
	_n = 0
	_paths.clear()

## How far along the cord: 0 is the telephone, 1 is his ear.
func along(id: int, s: float) -> Vector3:
	if not _paths.has(id): return Vector3.ZERO
	var p: Dictionary = _paths[id]
	return p.a.lerp(p.b, s) - Vector3(0, p.sag * 4.0 * s * (1.0 - s), 0)

func draw(id: int, a: Vector3, b: Vector3, thick: float) -> void:
	var far := a.distance_to(b)
	_paths[id] = {"a": a, "b": b, "sag": clampf(0.75 - far * 0.10, 0.04, 0.6)}
	if _n >= MOST or far < 0.05: return
	var way := (b - a) / far
	var side := way.cross(Vector3.UP).normalized() if absf(way.y) < 0.98 else Vector3.RIGHT
	var up := side.cross(way)
	var r := clampf(0.115 - far * 0.006, 0.05, 0.10)
	var count := TURNS * ROUND
	var first := _n * count
	var was := a
	for i in count:
		var s := (i + 1.0) / count
		var turn := s * TURNS * TAU
		var q := along(id, s) + (side * cos(turn) + up * sin(turn)) * r * minf(1.0, minf(s, 1.0 - s) * 12.0)
		var d := q - was
		var axis := Vector3.UP if absf(d.normalized().y) < 0.98 else Vector3.RIGHT
		_bits.multimesh.set_instance_transform(first + i, Transform3D(Basis.looking_at(d, axis) * Basis.from_scale(Vector3(thick, thick, d.length() * 1.15)), (q + was) * 0.5))
		was = q
	_n += 1

func finish() -> void: _bits.multimesh.visible_instance_count = _n * TURNS * ROUND
