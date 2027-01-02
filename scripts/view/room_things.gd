class_name RoomThings
extends RefCounted
## The one big thing in each room that gives it its name, in the corner no trap stands in. Which room has which is in
## Defs.ROOMS_ON. Each has a shape you know from above in a second, and one part of it that's lit, because most of the
## time the room's dark. They're printed on the building's own paper and go in with its walls, so they're free to draw.

const SPOT := Vector3(-1.98, 0, -2.3)      # from the middle of the room. Its front is towards +z

var pale: Material                # the three things they're made of
var dark: Material
var lamp: Material
var _n: Node3D

func build(under: Node3D, thing: String, dept := 0) -> void:
	_n = under
	match thing:
		"hatch": _hatch(dept == 2)
		"coats": _coats()
		"pigeonholes": _pigeonholes()
		"lift": _lift()
		"door": _door()
		"boiler": _boiler()
		"safe": _safe()
		"table": _table()
		"reels": _reels()
		"fan": _fan()
		"mainframe": _mainframe()
		"car": _car()
		"piano": _piano()
		"tank": _tank()
		"statue": _statue()

func _box(w: float, h: float, d: float, at: Vector3, m: Material) -> MeshInstance3D: return Kit.box(_n, Vector3(w, h, d), at, m)

func _tube(r: float, h: float, at: Vector3, m: Material, top := -1.0, sides := 18) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = r
	mesh.top_radius = r if top < 0.0 else top
	mesh.height = h
	mesh.radial_segments = sides
	mesh.rings = 0
	return Kit.add(_n, mesh, at, m)

## A coin on its edge, facing the room.
func _disc(r: float, thick: float, at: Vector3, m: Material, sides := 24) -> MeshInstance3D:
	var n := _tube(r, thick, at, m, -1.0, sides)
	n.rotation.x = PI / 2
	return n

func _blob(size: Vector3, at: Vector3, m: Material) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = 14
	mesh.rings = 6
	var n := Kit.add(_n, mesh, at, m)
	n.scale = size
	return n

## Somewhere to buy a tea. On the computer floor the shutter's down, and somebody's in there.
func _hatch(shut: bool) -> void:
	_box(1.9, 0.95, 0.5, Vector3(0, 0.475, 0.1), dark)
	_box(2.0, 0.09, 0.7, Vector3(0, 0.99, 0.16), pale)
	for i in 4: _box(0.05, 0.7, 0.06, Vector3(-0.72 + i * 0.48, 0.5, 0.36), pale)
	_box(1.9, 1.15, 0.2, Vector3(0, 1.6, -0.35), dark)
	_box(1.62, 0.68, 0.06, Vector3(0, 1.40, -0.22), lamp)
	if shut: for i in 6: _box(1.66, 0.085, 0.08, Vector3(0, 1.11 + i * 0.118, -0.20), dark)
	else:
		_tube(0.15, 0.42, Vector3(-0.56, 1.24, 0.02), dark, 0.13)      # the urn
		_blob(Vector3(0.24, 0.16, 0.24), Vector3(-0.56, 1.47, 0.02), pale)
		for i in 3: _tube(0.085, 0.10, Vector3(0.06 + i * 0.27, 1.08, 0.20), pale, 0.105, 10)
	for i in 7:                   # the awning
		var s := _box(0.285, 0.05, 0.74, Vector3(-0.855 + i * 0.285, 2.00, 0.0), pale if i % 2 else dark)
		s.rotation.x = 0.42
		_box(0.285, 0.12, 0.04, Vector3(-0.855 + i * 0.285, 1.79, 0.345), pale if i % 2 else dark)

## Coats with nobody in them, and light behind.
func _coats() -> void:
	_box(1.9, 2.1, 0.12, Vector3(0, 1.05, -0.5), dark)
	_box(1.7, 1.15, 0.05, Vector3(0, 1.05, -0.43), lamp)
	_box(1.96, 0.08, 0.56, Vector3(0, 1.78, -0.24), pale)
	for s: float in [-1.0, 1.0]: _box(0.1, 2.3, 0.14, Vector3(0.93 * s, 1.15, -0.02), dark)
	for i in 5:
		var x := -0.70 + i * 0.35
		var long := 0.95 + 0.16 * (i * 2 % 3)
		_tube(0.19, long, Vector3(x, 1.60 - long * 0.5, -0.12), dark if i % 2 == 0 else pale, 0.08, 7)
		if i == 3: continue       # somebody's gone home in the rain
		_tube(0.19, 0.03, Vector3(x, 1.84, -0.20), dark if i % 2 else pale, -1.0, 12)
		_tube(0.115, 0.15, Vector3(x, 1.93, -0.20), dark if i % 2 else pale, 0.10, 12)
	_tube(0.14, 0.46, Vector3(0.72, 0.23, 0.34), dark, 0.16, 10)      # umbrellas
	for i in 3: _tube(0.022, 0.8, Vector3(0.66 + i * 0.06, 0.62, 0.32 + 0.03 * i), pale, -1.0, 6).rotation = Vector3(0.10 * (i - 1), 0, 0.16 * (1 - i))

func _pigeonholes() -> void:
	_box(1.9, 2.05, 0.4, Vector3(0, 1.025, -0.38), dark)
	for i in 2: _box(1.3 - i * 0.6, 0.11, 0.34, Vector3(0, 2.10 + i * 0.11, -0.38), pale if i == 0 else dark)
	for y in 4: for x in 5:
		var at := Vector3(-0.72 + x * 0.36, 0.52 + y * 0.40, -0.175)
		_box(0.29, 0.31, 0.03, at, lamp)
		var full := (x * 7 + y * 5) % 4      # some of them never get emptied
		if full > 0: _box(0.25, 0.085 * full, 0.14, at + Vector3(0, -0.15 + 0.0425 * full, 0.05), pale)
	_box(2.0, 0.24, 0.52, Vector3(0, 0.12, -0.34), pale)
	for s in [[0.62, 0.34, 0.25], [0.18, 0.28, 0.33]]:       # and two sacks that haven't been opened
		_blob(Vector3(0.50, 0.62, 0.46) * (s[1] as float) / 0.32, Vector3(s[0], 0.27, s[2]), pale)
		_tube(0.05, 0.16, Vector3(s[0], 0.58 * (s[1] as float) / 0.32, s[2]), dark, 0.12, 8)

## It's been out of order since before he was born.
func _lift() -> void:
	_box(1.9, 2.0, 0.36, Vector3(0, 1.0, -0.4), dark)
	for s: float in [-1.0, 1.0]:
		_box(0.60, 1.56, 0.06, Vector3(0.315 * s, 0.80, -0.20), pale)
		for i in 3: _box(0.04, 1.40 - i * 0.22, 0.05, Vector3((0.12 + i * 0.16) * s, 0.74 - i * 0.08, -0.16), dark)
		for i in 2: _box(0.16 - i * 0.06, 2.3 + i * 0.22, 0.44, Vector3((0.87 + i * 0.03) * s, 1.15 + i * 0.11, -0.36), pale if i == 0 else dark)
	_box(0.05, 1.56, 0.03, Vector3(0, 0.80, -0.19), lamp)            # there's a light on in there
	_disc(0.80, 0.30, Vector3(0, 1.94, -0.40), dark)                 # which floor it's on
	_disc(0.68, 0.06, Vector3(0, 1.94, -0.24), lamp)
	_box(1.9, 0.34, 0.16, Vector3(0, 1.76, -0.20), dark)
	for i in 5:
		var a := PI * (i + 0.5) / 5.0
		_box(0.05, 0.16, 0.05, Vector3(cos(a) * 0.55, 1.94 + sin(a) * 0.55, -0.20), dark).rotation.z = a - PI / 2
	_box(0.07, 0.56, 0.06, Vector3(-0.16, 2.14, -0.17), dark).rotation.z = 0.66
	for s: float in [-1.0, 1.0]: _box(1.75, 0.17, 0.07, Vector3(0, 0.84, -0.06), pale).rotation.z = 0.52 * s

## Twice as big as it needs to be, and a keyhole you could climb through.
func _door() -> void:
	for i in 3: _box(1.9 - i * 0.1, 0.12, 0.9 - i * 0.16, Vector3(0, 0.06 + i * 0.12, -0.05 - i * 0.08), pale if i % 2 else dark)
	_box(1.8, 2.4, 0.3, Vector3(0, 1.3, -0.42), dark)
	for i in 2: _box(1.3 - i * 0.55, 0.14, 0.28, Vector3(0, 2.57 + i * 0.14, -0.42), pale if i == 0 else dark)
	for s: float in [-1.0, 1.0]:
		_box(0.62, 1.96, 0.08, Vector3(0.33 * s, 1.36, -0.24), pale)
		for y: float in [0.92, 1.96]: _box(0.34, 0.62, 0.06, Vector3(0.37 * s, y, -0.19), dark)
		_box(0.18, 2.5, 0.40, Vector3(0.83 * s, 1.30, -0.34), pale)
	_disc(0.30, 0.10, Vector3(0, 1.58, -0.16), dark)
	_box(0.44, 0.66, 0.10, Vector3(0, 1.24, -0.16), dark)
	_disc(0.20, 0.06, Vector3(0, 1.58, -0.10), lamp)
	var slot := _tube(0.20, 0.50, Vector3(0, 1.25, -0.115), lamp, 0.09, 4)
	slot.rotation.y = PI / 4
	slot.scale.z = 0.25

func _boiler() -> void:
	_tube(0.86, 0.16, Vector3(0, 0.08, -0.02), pale)
	_tube(0.76, 1.34, Vector3(0, 0.80, -0.02), dark)
	for y: float in [0.34, 1.30]: _tube(0.80, 0.10, Vector3(0, y, -0.02), pale)
	_blob(Vector3(1.50, 0.80, 1.50), Vector3(0, 1.46, -0.02), pale)
	_disc(0.46, 0.12, Vector3(0, 0.80, 0.74), pale)
	_disc(0.36, 0.08, Vector3(0, 0.80, 0.80), lamp)
	for i in 3: _box(0.07, 0.68, 0.05, Vector3(-0.19 + i * 0.19, 0.80, 0.85), dark)
	_tube(0.17, 1.0, Vector3(0, 2.10, -0.10), dark, -1.0, 12)          # the pipes go where you'd rather they didn't
	_tube(0.24, 0.12, Vector3(0, 2.56, -0.10), pale, -1.0, 12)
	for s: float in [-1.0, 1.0]:
		_tube(0.10, 1.9, Vector3(0.84 * s, 0.95, -0.36), pale, -1.0, 10)
		_tube(0.10, 0.84, Vector3(0.44 * s, 1.88, -0.36), pale, -1.0, 10).rotation.z = PI / 2
	_disc(0.16, 0.06, Vector3(-0.50, 1.46, 0.50), lamp, 14)

func _safe() -> void:
	_box(1.84, 0.18, 1.0, Vector3(0, 0.09, -0.06), pale)
	_box(1.70, 1.80, 0.86, Vector3(0, 1.08, -0.10), dark)
	_box(1.84, 0.12, 0.98, Vector3(0, 2.02, -0.08), pale)
	_disc(0.80, 0.06, Vector3(0, 1.06, 0.34), lamp)                   # it's never quite shut
	_disc(0.71, 0.16, Vector3(0, 1.06, 0.40), pale)
	_disc(0.52, 0.05, Vector3(0, 1.06, 0.50), dark)
	for i in 10:
		var a := i * TAU / 10.0
		_disc(0.045, 0.06, Vector3(cos(a) * 0.615, 1.06 + sin(a) * 0.615, 0.49), dark, 6)
	for i in 3: _box(0.80, 0.07, 0.07, Vector3(0, 1.06, 0.57), pale).rotation.z = i * PI / 3.0
	_disc(0.13, 0.14, Vector3(0, 1.06, 0.58), lamp, 12)
	for y: float in [0.62, 1.50]: _box(0.12, 0.30, 0.16, Vector3(-0.80, y, 0.36), pale)

## Far too many chairs.
func _table() -> void:
	for i in 5:
		var x := -0.76 + i * 0.38
		var tall := 1.62 if i == 2 else 1.28
		_box(0.28, tall, 0.09, Vector3(x, tall * 0.5, -0.50), dark)
		_box(0.17, 0.10, 0.11, Vector3(x, tall + 0.05, -0.50), pale)
	_box(1.9, 0.09, 0.66, Vector3(0, 0.80, 0.0), pale)
	_box(1.7, 0.10, 0.50, Vector3(0, 0.71, 0.0), dark)
	for s: float in [-1.0, 1.0]: _tube(0.14, 0.68, Vector3(0.62 * s, 0.34, 0.0), dark, 0.22, 10)
	for i in 3:                   # a reading lamp each, for the ones who matter
		var x := -0.62 + i * 0.62
		_tube(0.03, 0.30, Vector3(x, 0.98, -0.04), dark, -1.0, 6)
		_tube(0.21, 0.17, Vector3(x, 1.18, -0.04), lamp, 0.07, 12)
		_box(0.24, 0.02, 0.17, Vector3(x, 0.86, 0.20), dark)
	for i in 4: _box(0.28, 0.66, 0.08, Vector3(-0.57 + i * 0.38, 0.33, 0.50), dark)

## Two cabinets, as the racks are, so the little reels on them still turn (see Watchers). These are the big ones.
func _reels() -> void:
	_cabinets()
	for s: float in [-1.0, 1.0]:
		var at := Vector3(0.49 * s, 0.84, 0.30)
		_disc(0.44, 0.07, at, pale)
		_disc(0.36, 0.08, at + Vector3(0, 0, 0.02), lamp)
		for i in 3: _box(0.74, 0.11, 0.05, at + Vector3(0, 0, 0.08), dark).rotation.z = i * PI / 3.0 + s * 0.3
		_disc(0.12, 0.12, at + Vector3(0, 0, 0.08), pale, 12)

func _cabinets() -> void:
	for s: float in [-1.0, 1.0]:
		_box(0.93, 2.0, 0.80, Vector3(0.49 * s, 1.0, -0.12), dark)
		for k in 2: _box(0.62 - k * 0.3, 0.12, 0.66 - k * 0.2, Vector3(0.49 * s, 2.06 + k * 0.12, -0.12), pale if k == 0 else dark)

func _fan() -> void:
	_box(1.9, 2.0, 0.44, Vector3(0, 1.0, -0.32), dark)
	_box(2.0, 0.14, 0.60, Vector3(0, 0.07, -0.28), pale)
	_box(1.4, 0.13, 0.36, Vector3(0, 2.06, -0.32), pale)
	_disc(0.92, 0.10, Vector3(0, 1.06, -0.09), pale, 28)
	_disc(0.82, 0.06, Vector3(0, 1.06, -0.05), lamp, 28)
	for i in 5:
		var a := i * TAU / 5.0 + 0.2
		var blade := _box(0.36, 0.66, 0.05, Vector3(-sin(a) * 0.44, 1.06 + cos(a) * 0.44, 0.0), dark)
		blade.rotation = Vector3(0, 0.45, 0)
		blade.transform.basis = Basis(Vector3.BACK, a) * blade.transform.basis
	_disc(0.17, 0.16, Vector3(0, 1.06, 0.05), pale, 14)

## It knows what you did on Tuesday.
func _mainframe() -> void:
	_cabinets()
	for s: float in [-1.0, 1.0]:
		for y in 4: for x in 4:
			if (x * 3 + y * 5 + int(s)) % 4 != 1: _box(0.13, 0.10, 0.04, Vector3(0.49 * s + (x - 1.5) * 0.19, 0.38 + y * 0.22, 0.29), lamp)
	_box(0.30, 2.5, 0.60, Vector3(0, 1.25, -0.16), pale)
	_box(0.16, 2.8, 0.50, Vector3(0, 1.40, -0.16), dark)

func _car() -> void:
	_tube(0.96, 0.10, Vector3(0, 0.05, 0.0), dark, -1.0, 28)
	_tube(0.90, 0.05, Vector3(0, 0.12, 0.0), lamp, -1.0, 28)
	_tube(0.80, 0.08, Vector3(0, 0.14, 0.0), pale, -1.0, 28)
	var was := _n                 # it's parked at an angle, the way they always are
	_n = Node3D.new()
	was.add_child(_n)
	_n.position = Vector3(0, 0.18, 0)
	_n.rotation.y = 0.42
	_blob(Vector3(1.96, 0.62, 0.74), Vector3(0, 0.42, 0), dark)
	_blob(Vector3(1.05, 0.66, 0.60), Vector3(0.20, 0.70, 0), pale)
	_blob(Vector3(0.84, 0.36, 0.62), Vector3(0.22, 0.80, 0), dark)
	_box(1.1, 0.10, 0.10, Vector3(0.44, 0.78, 0), pale).rotation.z = -0.30      # a fin. It doesn't do anything
	for s: float in [-1.0, 1.0]:
		for x: float in [-0.58, 0.58]:
			_blob(Vector3(0.62, 0.48, 0.20), Vector3(x, 0.34, 0.32 * s), pale)
			_disc(0.19, 0.10, Vector3(x, 0.19, 0.37 * s), dark, 14)
		_disc(0.11, 0.08, Vector3(-0.84, 0.46, 0.22 * s), lamp, 12).rotation = Vector3(0, 0, PI / 2)
	_n = was

func _piano() -> void:
	_box(1.70, 0.26, 0.56, Vector3(-0.05, 0.84, 0.10), dark)
	_tube(0.56, 0.26, Vector3(-0.30, 0.84, -0.12), dark)
	_tube(0.40, 0.24, Vector3(0.42, 0.84, -0.06), dark)
	_box(1.56, 0.05, 0.20, Vector3(-0.05, 0.90, 0.46), lamp)          # the keys
	for i in 9: _box(0.05, 0.03, 0.13, Vector3(-0.72 + i * 0.168, 0.935, 0.43), dark)
	for s: float in [-1.0, 1.0]: _tube(0.05, 0.74, Vector3(0.68 * s - 0.05, 0.37, 0.28), pale, 0.09, 8)
	_tube(0.05, 0.74, Vector3(-0.1, 0.37, -0.5), pale, 0.09, 8)
	var lid := _box(1.60, 0.06, 1.15, Vector3(-0.05, 1.42, -0.40), pale)      # up, as if anybody was going to play it
	lid.rotation = Vector3(0.98, 0, 0)
	_box(0.04, 0.62, 0.04, Vector3(0.62, 1.22, -0.10), dark).rotation.x = -0.1
	_box(0.56, 0.30, 0.05, Vector3(-0.05, 1.12, 0.20), pale).rotation.x = -0.3

func _tank() -> void:
	_box(1.9, 0.56, 0.72, Vector3(0, 0.28, -0.16), dark)
	for i in 3: _box(1.94, 0.045, 0.78, Vector3(0, 0.20 + i * 0.12, -0.16), pale)
	_box(1.80, 1.06, 0.56, Vector3(0, 1.10, -0.16), lamp)
	for s: float in [-1.0, 1.0]: _box(0.08, 1.10, 0.66, Vector3(0.91 * s, 1.11, -0.16), pale)
	_box(1.94, 0.14, 0.74, Vector3(0, 1.70, -0.16), dark)
	_box(1.20, 0.12, 0.50, Vector3(0, 1.83, -0.16), pale)
	_blob(Vector3(0.78, 0.44, 0.10), Vector3(-0.22, 1.20, 0.14), dark)      # there's only the one. It's big
	_tube(0.24, 0.30, Vector3(0.28, 1.20, 0.14), dark, 0.02, 4).rotation = Vector3(0, 0, PI / 2)
	_blob(Vector3(0.09, 0.09, 0.05), Vector3(-0.46, 1.25, 0.19), pale)
	for i in 4: _tube(0.05, 0.34 + 0.14 * (i % 2), Vector3(0.42 + i * 0.13, 0.76 + 0.07 * (i % 2), 0.14), dark, 0.0, 5)

## He's pointing at the top floor. He started there.
func _statue() -> void:
	for i in 3: _box(1.5 - i * 0.28, 0.20, 1.06 - i * 0.16, Vector3(0, 0.10 + i * 0.20, -0.06), pale if i % 2 else dark)
	_box(0.78, 0.42, 0.62, Vector3(0, 0.80, -0.06), pale)
	_box(0.50, 0.14, 0.03, Vector3(0, 0.82, 0.27), lamp)
	_tube(0.30, 0.80, Vector3(0, 1.38, -0.06), dark, 0.22, 10)        # a long coat. His head turns (see Watchers)
	_blob(Vector3(0.68, 0.42, 0.42), Vector3(0, 1.76, -0.06), dark)
	_tube(0.085, 0.70, Vector3(0.44, 2.12, -0.02), dark, 0.07, 8).rotation.z = -0.62
	_disc(0.26, 0.07, Vector3(0.72, 2.56, 0.0), lamp, 20)             # holding up the first coin he ever took
	_disc(0.16, 0.10, Vector3(0.72, 2.56, 0.0), dark, 4)
