class_name Watchers
extends Node3D
## There's nobody in the building, but it knows he's there. One thing in each department moves when he does:
##   Office           the empty chairs turn round to watch him go past
##   Archive          the ladders slide along their shelves to keep up with him
##   Server Room      the reels spin up as he gets near, and all stop dead when his badge is read
##   Showroom         the boxes on the stands spring open for him
##   Executive Suite  the founders' heads turn

const NEAR := 7.5                 # metres
const CHAIR := Vector3(0, 0, 1.08)
const RACK_REELS: Array[Vector3] = [Vector3(-0.71, 1.6, 0.42), Vector3(-0.29, 1.6, 0.42), Vector3(0.29, 1.6, 0.42), Vector3(0.71, 1.6, 0.42)]
const BOX := Vector3(0, 0.76, 0)

var sound: Callable               # what it sounds like, by name
var _kind := ""
var _homes: Array[Transform3D] = []
var _turn: Array[float] = []      # how far each one has turned, slid, spun or opened
var _speed: Array[float] = []
var _parts: Array[MultiMeshInstance3D] = []
var _tags: Array[Label3D] = []
var _halt := 0.0                  # everything has stopped to look at his badge
var _ink: ShaderMaterial

func setup(building: Building) -> void:
	_kind = Building.STUFF[building.dept]
	for at in building.pieces: _homes.append(at)
	_ink = Kit.sewn_ink(PackedColorArray([Look.PAPER, Look.PAPER_DARK, Look.PAPER.lerp(Look.NOTES[building.floor_no].ink, 0.95), Look.PAPER_LIGHT]))
	_ink.set_shader_parameter("ink", Look.PAPER.lerp(Look.NOTES[building.floor_no].ink, 0.95))
	_ink.set_shader_parameter("spacing", 6.0)
	_ink.set_shader_parameter("yields", true)      # none of them gets to stand in front of him
	match _kind:
		"desk": _add(_chair())
		"shelf": _add(_ladder())
		"rack":
			var reels: Array[Transform3D] = []
			for h in _homes: for r in RACK_REELS: reels.append(h * Transform3D(Basis.IDENTITY, r))
			_homes = reels
			_add(_reel())
		"stand":
			_add(_lid())
			_add(_spring())
			_add(_tag())
			for h in _homes:
				var l := Kit.words(self, "For you", 0.19, Vector3.ZERO, Look.INK, Look.hand)
				l.double_sided = true
				l.visible = false
				_tags.append(l)
		"bust": _add(_head())
	for i in _homes.size():
		_turn.append(0.0)
		_speed.append(0.0)

## His badge was read. Every reel in the building stops to look it up.
func halt() -> void:
	_halt = 0.9
	if _kind == "rack": _say("reels_stop")

func _say(what: String) -> void: if sound.is_valid(): sound.call(what)

func advance(dt: float, him: Vector3, walking: bool) -> void:
	_halt = maxf(0.0, _halt - dt)
	for i in _homes.size():
		var h := _homes[i]
		var to := h.affine_inverse() * him          # where he is, from where it stands
		var away := Vector2(to.x, to.z).length()
		var close := clampf(1.0 - away / NEAR, 0.0, 1.0)
		var was := _turn[i]
		match _kind:
			"desk":
				# A chair with nobody in it, turning slowly, always a little behind him.
				var seat := to - CHAIR
				_turn[i] = lerp_angle(_turn[i], atan2(-seat.x, -seat.z), 1.0 - exp(-dt * (0.7 + 3.0 * close)))
				if walking and close > 0.45 and absf(angle_difference(was, _turn[i])) > 0.7 * dt: _say("chair")
				_place(0, i, h * Transform3D(Basis(Vector3.UP, _turn[i]).scaled(Vector3.ONE * 1.3), CHAIR))
			"shelf":
				var goal := clampf(to.x, -0.72, 0.72) if away < NEAR else _turn[i]
				_speed[i] = lerpf(_speed[i], clampf((goal - _turn[i]) * 3.0, -1.6, 1.6), 1.0 - exp(-dt * 5.0))
				_turn[i] += _speed[i] * dt
				if walking and close > 0.4 and absf(_speed[i]) > 0.25: _say("ladder")
				_place(0, i, h * Transform3D(Basis.IDENTITY, Vector3(_turn[i], 0, 0.30)))
			"rack":
				var fast := 0.0 if _halt > 0.0 else 0.5 + 15.0 * close * close
				_speed[i] = lerpf(_speed[i], fast, 1.0 - exp(-dt * (30.0 if _halt > 0.0 else 2.0)))
				_turn[i] = fmod(_turn[i] + _speed[i] * dt * (1.0 if i % 2 else 0.8), TAU)
				if walking and close > 0.55 and _halt <= 0.0: _say("reels")
				_place(0, i, h * Transform3D(Basis(Vector3.BACK, -_turn[i]), Vector3.ZERO))
			"stand":
				var goal := 1.0 if walking and away < 3.4 else 0.0
				if goal > 0.0 and _turn[i] < 0.02 and _speed[i] < 1.0: _say("spring_box")
				# a spring, so it goes too far and comes back
				# In small steps: on a slow machine at 4x one picture is a fifth of a second, and it flew off to infinity.
				var steps := ceili(dt * 60.0)
				for n in steps:
					_speed[i] += ((goal - _turn[i]) * (260.0 if goal > 0.0 else 60.0) - _speed[i] * (9.0 if goal > 0.0 else 14.0)) * dt / steps
					_turn[i] = maxf(0.0, _turn[i] + _speed[i] * dt / steps)
				var k := _turn[i]
				var box := h * Transform3D(Basis(Vector3.UP, 0.5), BOX)
				_place(0, i, box * Transform3D(Basis(Vector3.RIGHT, -1.9 * minf(1.15, k)), Vector3(0, 0.31, -0.33)))
				var up := 0.15 + 1.15 * k
				var sway := 0.16 * clampf(_speed[i] * 0.05, -1.0, 1.0)
				_place(1, i, box * Transform3D(Basis(Vector3.RIGHT, sway).scaled(Vector3(1, maxf(0.02, 0.95 * k), 1)), Vector3(0, 0.2, 0)))
				var top := box * Transform3D(Basis.IDENTITY, Vector3(0, up, 0))
				var facing := Transform3D(Basis(Vector3.UP, OverheadView.FACE_CAM) * Basis(Vector3.BACK, 0.12 + sway), top.origin)
				var shown := k > 0.05 and not _in_the_way(facing.origin, him)
				_place(2, i, facing if shown else facing * Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3.ZERO))
				_tags[i].visible = shown
				_tags[i].transform = facing * Transform3D(Basis.IDENTITY, Vector3(0.09, -0.05, 0.04))
			"bust":
				_turn[i] = lerp_angle(_turn[i], atan2(to.x, to.z), 1.0 - exp(-dt * (0.4 + 2.2 * close)))
				if walking and close > 0.45 and absf(angle_difference(was, _turn[i])) > 0.35 * dt: _say("heads")
				_place(0, i, h * Transform3D(Basis(Vector3.UP, _turn[i]), Vector3(0, 1.58, 0)))

## The same rule the inks use to cut things away in front of him (shaders/engrave.gdshaderinc), for a card and its words.
func _in_the_way(p: Vector3, him: Vector3) -> bool:
	var eye := get_viewport().get_camera_3d().global_position
	var aim := him + Vector3.UP * 1.05 - eye
	var along := (p - eye).dot(aim.normalized())
	return along < aim.length() and (p - eye - aim.normalized() * along).length() * aim.length() / along < 1.9

func _add(mesh: Mesh) -> void:
	var places := []
	places.resize(_homes.size())
	places.fill(Transform3D.IDENTITY)
	var n := Kit.crowd(self, mesh, places, _ink)
	n.custom_aabb = AABB(Vector3(-12, -1, -12), Vector3(24, 6, 24))
	_parts.append(n)

func _place(part: int, i: int, at: Transform3D) -> void: _parts[part].multimesh.set_instance_transform(i, at)

# --- What they're made of. Coats: 0 light paper, 1 dark paper, 2 ink, 3 white --------

class Pieces:
	var all: Array = []
	func put(mesh: Mesh, at: Vector3, coat := 0, turn := Vector3.ZERO, size := Vector3.ONE) -> void:
		all.append({"mesh": mesh, "at": Transform3D(Basis.from_euler(turn) * Basis.from_scale(size), at), "coat": coat, "weight": 1.05})
	func box(size: Vector3, at: Vector3, coat := 0, turn := Vector3.ZERO) -> void:
		var m := BoxMesh.new()
		m.size = size
		put(m, at, coat, turn)
	func cyl(r: float, h: float, at: Vector3, coat := 0, turn := Vector3.ZERO, top := -1.0) -> void:
		var m := CylinderMesh.new()
		m.bottom_radius = r
		m.top_radius = r if top < 0.0 else top
		m.height = h
		m.radial_segments = 16
		m.rings = 1
		put(m, at, coat, turn)
	func ball(r: float, at: Vector3, coat := 0, size := Vector3.ONE) -> void:
		var m := SphereMesh.new()
		m.radius = r
		m.height = r * 2.0
		m.radial_segments = 16
		m.rings = 8
		put(m, at, coat, Vector3.ZERO, size)

## Faces -z, the way it was pushed up to the desk.
static func _chair() -> Mesh:
	var p := Pieces.new()
	for i in 5: p.box(Vector3(0.07, 0.05, 0.34), Vector3(sin(i * TAU / 5.0) * 0.17, 0.05, cos(i * TAU / 5.0) * 0.17), 1, Vector3(0, i * TAU / 5.0, 0))
	p.cyl(0.045, 0.40, Vector3(0, 0.24, 0), 2)
	p.box(Vector3(0.56, 0.12, 0.54), Vector3(0, 0.48, 0), 1)
	p.box(Vector3(0.08, 0.34, 0.05), Vector3(0, 0.66, 0.29), 2)
	p.box(Vector3(0.54, 0.62, 0.10), Vector3(0, 1.02, 0.30), 1, Vector3(0.12, 0, 0))
	p.box(Vector3(0.40, 0.46, 0.04), Vector3(0, 1.02, 0.235), 3, Vector3(0.12, 0, 0))
	for s in [-1.0, 1.0]:
		p.box(Vector3(0.05, 0.22, 0.05), Vector3(0.30 * s, 0.60, 0.04), 2)
		p.box(Vector3(0.08, 0.05, 0.34), Vector3(0.30 * s, 0.72, 0.0), 1)
	return Kit.sew(p.all)

## Leans on a shelf that's behind it, on two wheels.
static func _ladder() -> Mesh:
	var p := Pieces.new()
	var lean := 0.17
	for s in [-1.0, 1.0]:
		p.box(Vector3(0.07, 2.25, 0.09), Vector3(0.24 * s, 1.12, 0.24), 3, Vector3(-lean, 0, 0))
		p.cyl(0.11, 0.05, Vector3(0.24 * s, 0.11, 0.44), 2, Vector3(0, 0, PI / 2))
	for i in 7: p.box(Vector3(0.46, 0.05, 0.10), Vector3(0, 0.30 + i * 0.29, 0.38 - i * 0.05), 1)
	p.box(Vector3(0.66, 0.06, 0.06), Vector3(0, 2.16, 0.02), 2)
	return Kit.sew(p.all)

static func _reel() -> Mesh:
	var p := Pieces.new()
	var flat := Vector3(PI / 2, 0, 0)
	p.cyl(0.205, 0.05, Vector3.ZERO, 2, flat)
	p.cyl(0.18, 0.06, Vector3.ZERO, 0, flat)
	for i in 3: p.box(Vector3(0.075, 0.13, 0.075), Vector3(sin(i * TAU / 3.0), cos(i * TAU / 3.0), 0) * 0.10, 2, Vector3(0, 0, -i * TAU / 3.0))
	p.cyl(0.035, 0.09, Vector3.ZERO, 1, flat)
	return Kit.sew(p.all)

## Hinged along its back edge, bow and all.
static func _lid() -> Mesh:
	var p := Pieces.new()
	p.box(Vector3(0.70, 0.12, 0.70), Vector3(0, 0.03, 0.33), 0)
	p.box(Vector3(0.72, 0.13, 0.16), Vector3(0, 0.03, 0.33), 1)
	p.box(Vector3(0.16, 0.13, 0.72), Vector3(0, 0.03, 0.33), 1)
	for s in [-1.0, 1.0]: p.ball(0.14, Vector3(0.14 * s, 0.16, 0.33), 1, Vector3(1.2, 0.8, 0.8))
	return Kit.sew(p.all)

static func _spring() -> Mesh:
	var p := Pieces.new()
	for i in 9:
		var ring := TorusMesh.new()
		ring.inner_radius = 0.085
		ring.outer_radius = 0.125
		ring.rings = 14
		ring.ring_segments = 5
		p.put(ring, Vector3(0, 0.06 + i * 0.125, 0), 2, Vector3(0.22 * (1.0 if i % 2 else -1.0), 0, 0))
	return Kit.sew(p.all)

## A price tag, as big as his chest.
static func _tag() -> Mesh:
	var p := Pieces.new()
	p.box(Vector3(0.86, 0.46, 0.05), Vector3(0.05, 0, 0), 2)
	p.box(Vector3(0.80, 0.40, 0.065), Vector3(0.05, 0, 0), 3)
	p.cyl(0.05, 0.08, Vector3(-0.29, 0.1, 0), 2, Vector3(PI / 2, 0, 0))
	return Kit.sew(p.all)

## One of the founders. They were all the same sort of man.
static func _head() -> Mesh:
	var p := Pieces.new()
	p.cyl(0.13, 0.26, Vector3(0, 0.0, -0.02), 1)
	p.ball(0.27, Vector3(0, 0.30, 0), 0, Vector3(0.86, 1.12, 0.98))
	p.box(Vector3(0.34, 0.07, 0.10), Vector3(0, 0.40, 0.21), 1, Vector3(0.2, 0, 0))
	p.ball(0.075, Vector3(0, 0.30, 0.30), 0, Vector3(0.8, 1.5, 1.2))
	for s in [-1.0, 1.0]:
		p.ball(0.045, Vector3(0.095 * s, 0.335, 0.225), 2, Vector3(1, 1, 0.6))
		p.ball(0.065, Vector3(0.235 * s, 0.30, 0.0), 1, Vector3(0.5, 1.2, 0.9))
		p.ball(0.12, Vector3(0.09 * s, 0.165, 0.20), 1, Vector3(1.15, 0.55, 0.7))      # the moustache
		p.ball(0.13, Vector3(0.20 * s, 0.20, 0.02), 1, Vector3(0.45, 1.4, 0.8))
	return Kit.sew(p.all)
