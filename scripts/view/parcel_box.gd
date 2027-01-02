class_name ParcelBox
extends Node3D
## A cardboard box on the floor with a frown on it, and the thing that comes out of it. What's in the boxes is made here
## too, in his own size, so the same model can come up out of the cardboard and then be something he has on.
## It's for him, so it's in solid color. The shop's mark is ours: one mouth, turned down.

const CARD := Color("c89a61")
const TAPE := Color("e6d3ab")
const SIDE := 0.62                # how wide a box is, and it's a bit less than that high
const HIGH := 0.50
const SPOT := Vector3(-1.0, 0, -1.0)      # where in a room, from the middle: the one corner no trap stands in
const OPENS := 0.28               # seconds for the lid, and then for the thing to get to him
const FLIES := 0.62

var id := ""
var _flaps: Array[Node3D] = []
var _lid: Node3D
var _prize: Node3D                # on its way to him
var _open := -1.0                 # seconds since he bought it, or -1

## The mark, `w` across: a mouth turned down, with a crease at each corner of it. Two or three shapes to fill in.
static func frown(w: float) -> Array[PackedVector2Array]:
	var h := w * 0.5
	var lip := PackedVector2Array()
	var under := PackedVector2Array()
	for i in 17:
		var u := i / 8.0 - 1.0
		var y := w * 0.33 * absf(u) ** 2.2
		lip.append(Vector2(u * h, y))
		under.append(Vector2(u * h * 0.985, y + w * 0.155 * (1.0 - u * u)))
	under.reverse()
	lip.append_array(under)
	var all: Array[PackedVector2Array] = [lip]
	for s in [-1.0, 1.0]:
		var at := Vector2(s * h * 0.99, w * 0.335)
		var along := Vector2(s * 0.90, -0.42).normalized() * w * 0.085
		var thick := along.orthogonal().normalized() * w * 0.026
		all.append(PackedVector2Array([at - along - thick, at + along * 1.15 - thick, at + along * 1.15 + thick, at - along + thick]))
	return all

## The same mark printed flat on paper.
static func print_frown(ci: CanvasItem, at: Vector2, w: float, color: Color) -> void:
	for shape in frown(w):
		for i in shape.size(): shape[i] += at
		Look.fill(ci, shape, color)

static var _mark: ArrayMesh

static func _mark_mesh() -> ArrayMesh:
	if _mark: return _mark
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for shape in frown(1.0):
		for i in Geometry2D.triangulate_polygon(shape): st.add_vertex(Vector3(shape[i].x, -shape[i].y, 0))
	_mark = st.commit()
	return _mark

func _init(what: String) -> void:
	id = what
	rotation.y = OverheadView.FACE_CAM + 0.30
	var card := Kit.paint(CARD)
	Kit.box(self, Vector3(SIDE, HIGH, SIDE), Vector3(0, HIGH * 0.5, 0), card)
	Kit.join(self, 1.5)
	for face in [[Vector3(0, 0, SIDE * 0.5 + 0.004), 0.0], [Vector3(-SIDE * 0.5 - 0.004, 0, 0), -PI / 2]]:
		var side := Node3D.new()
		side.position = face[0]
		side.rotation.y = face[1]
		add_child(side)
		Kit.words(side, Parcels.SHOP.to_upper(), 0.175, Vector3(0, HIGH * 0.70, 0), Look.INK, Look.sign).double_sided = true
		Kit.add(side, _mark_mesh(), Vector3(0, HIGH * 0.47, 0), Kit.flat(Look.INK)).scale = Vector3.ONE * 0.44
	_lid = Node3D.new()
	_lid.position.y = HIGH
	add_child(_lid)
	for z in [-1.0, 1.0]: Kit.box(_lid, Vector3(SIDE - 0.01, 0.034, SIDE * 0.5 - 0.004), Vector3(0, 0.017, z * SIDE * 0.25), card)
	Kit.box(_lid, Vector3(SIDE + 0.012, 0.012, 0.11), Vector3(0, 0.038, 0), Kit.paint(TAPE))
	for x in [-1.0, 1.0]: Kit.box(_lid, Vector3(0.008, 0.14, 0.11), Vector3(x * (SIDE * 0.5 + 0.006), -0.030, 0), Kit.paint(TAPE)).material_overlay = null
	Kit.join(_lid, 1.5)

## Two short flaps, and the two long ones that meet over them. Nobody sees there are four until it's opened.
func open() -> void:
	_open = 0.0
	_lid.visible = false
	Kit.box(self, Vector3(SIDE - 0.05, 0.01, SIDE - 0.05), Vector3(0, HIGH + 0.003, 0), Kit.flat(Color("3b2a1c")))      # the dark inside
	for i in 4:
		var hinge := Node3D.new()
		hinge.position = Vector3.BACK.rotated(Vector3.UP, i * PI / 2.0) * SIDE * 0.5 + Vector3(0, HIGH, 0)
		hinge.rotation.y = i * PI / 2.0
		add_child(hinge)
		var flap := Node3D.new()
		hinge.add_child(flap)
		Kit.box(flap, Vector3(SIDE - 0.01, 0.022, SIDE * 0.5 - 0.004), Vector3(0, 0.012 + 0.012 * (i % 2), -SIDE * 0.25), Kit.paint(CARD))
		_flaps.append(flap)
	_prize = thing(id)
	add_child(_prize)
	_prize.scale = Vector3.ONE * 0.01
	_prize.position.y = HIGH

func opened() -> bool: return _open >= 0.0

## Lifts the lid, and brings up what's inside. Once it's his, or it's standing where it's going to stand, `got` is called.
func advance(dt: float, to: Vector3, got: Callable) -> void:
	if _open < 0.0: return
	var was := _open
	_open += dt
	var k := clampf(_open / OPENS, 0.0, 1.0)
	for i in 4: _flaps[i].rotation.x = (1.95 + 0.25 * (i % 2)) * (1.0 - pow(1.0 - clampf(k * 1.25 - 0.25 * (1 - i % 2), 0.0, 1.0), 2.0))
	if _prize == null: return
	var up := smoothstep(0.0, 1.0, clampf((_open - OPENS * 0.5) / 0.34, 0.0, 1.0))
	var over := smoothstep(0.0, 1.0, clampf((_open - FLIES) / 0.26, 0.0, 1.0))
	var top := to_global(Vector3(0, HIGH + (0.75 if id != "cutout" else 0.0) * up, 0))
	_prize.scale = Vector3.ONE * maxf(0.01, up) * lerpf(1.15, 1.0, over) / (scale.x if id == "cutout" else 1.0)
	_prize.global_position = top.lerp(to, over) + Vector3(0, 0.35 * sin(PI * over), 0)
	_prize.rotation.y = -0.3 + 0.5 * (1.0 - up)
	if over >= 1.0 and was < _open:
		_prize.queue_free()
		_prize = null
		got.call()

# --- What's in them ----------------------------------------------------------

const PINK := Color("e79aa0")
const WOOL := Color("5d93a5")
const LEDGER := Color("4d7d62")
const FELT := Color("3a3134")
const TIN := Color("d8d2c4")
const HOT := Color("ff8a3c")

## One of them, in his own metres, round its own middle.
static func thing(what: String) -> Node3D:
	var n := Node3D.new()
	match what:
		"hat":
			Kit.ball(n, 0.205, Vector3(0, 0.03, 0), Kit.paint(FELT)).scale = Vector3(1, 0.96, 1.05)
			Kit.cyl(n, 0.213, 0.06, Vector3(0, 0.04, 0), Kit.paint(Color("a08f7f")))
			Kit.cyl(n, 0.275, 0.026, Vector3.ZERO, Kit.paint(FELT), 0.29)
		"phones":
			var band := Kit.ring(n, 0.27, 0.026, Vector3(0, 0.0, 0), Kit.paint(FELT))
			band.rotation.x = PI / 2.0
			for s in [-1.0, 1.0]:
				Kit.cyl(n, 0.115, 0.07, Vector3(s * 0.262, -0.03, 0), Kit.paint(TIN)).rotation.z = PI / 2.0
				Kit.cyl(n, 0.075, 0.035, Vector3(s * 0.305, -0.03, 0), Kit.paint(WOOL)).rotation.z = PI / 2.0
		"wrap":
			Kit.cyl(n, 0.17, 0.42, Vector3.ZERO, Kit.paint(Color("cfe6ea")))
			Kit.cyl(n, 0.06, 0.44, Vector3.ZERO, Kit.paint(CARD))
			for i in 30: Kit.ball(n, 0.035, Vector3(cos(i * 1.257) * 0.17, -0.16 + 0.08 * (i % 5), sin(i * 1.257 + 0.3 * (i % 5)) * 0.17), Kit.paint(Color("eefafb")))
		"pig":
			Kit.ball(n, 0.15, Vector3.ZERO, Kit.paint(PINK)).scale = Vector3(0.92, 0.9, 1.2)
			Kit.cyl(n, 0.052, 0.06, Vector3(0, -0.005, 0.19), Kit.paint(PINK.darkened(0.12))).rotation.x = PI / 2.0
			for x in [-1.0, 1.0]:
				Kit.cyl(n, 0.04, 0.07, Vector3(x * 0.075, 0.14, 0.09), Kit.paint(PINK.darkened(0.12)), 0.008)
				Kit.ball(n, 0.016, Vector3(x * 0.06, 0.05, 0.165), Kit.paint(FELT)).material_overlay = null
				for z in [-0.09, 0.09]: Kit.cyl(n, 0.035, 0.08, Vector3(x * 0.075, -0.14, z), Kit.paint(PINK))
			Kit.box(n, Vector3(0.022, 0.012, 0.09), Vector3(0, 0.136, -0.02), Kit.paint(FELT)).material_overlay = null
		"knit":
			Kit.ball(n, 0.13, Vector3(0, -0.06, 0), Kit.paint(WOOL))
			for i in 3: Kit.ring(n, 0.128, 0.012, Vector3(0, -0.06, 0), Kit.paint(WOOL.darkened(0.28))).rotation = Vector3(0.5 * i, 0, 0.9 * i + 0.4)
			for s in [-1.0, 1.0]:
				var q := Kit.cyl(n, 0.013, 0.46, Vector3(s * 0.05, 0.06, 0), Kit.paint(Look.PAPER_LIGHT))
				q.rotation.z = s * 0.55
				Kit.ball(q, 0.028, Vector3(0, 0.24, 0), Kit.paint(FELT))
		"cream":
			Kit.cyl(n, 0.15, 0.13, Vector3(0, -0.05, 0), Kit.paint(Look.PAPER_LIGHT))
			Kit.cyl(n, 0.16, 0.07, Vector3(0, 0.05, 0), Kit.paint(WOOL.lightened(0.25)))
		"invoice":
			Kit.box(n, Vector3(0.24, 0.32, 0.045), Vector3.ZERO, Kit.paint(LEDGER))
			Kit.box(n, Vector3(0.215, 0.29, 0.02), Vector3(0.004, -0.004, 0.03), Kit.paint(Look.PAPER_LIGHT))
			for i in 4: Kit.box(n, Vector3(0.15, 0.014, 0.006), Vector3(0, 0.07 - i * 0.045, 0.042), Kit.paint(FELT)).material_overlay = null
			Kit.cyl(n, 0.013, 0.30, Vector3(0.155, 0.02, 0.02), Kit.paint(Look.GOLD_DARK))
		"heater":
			Kit.box(n, Vector3(0.62, 0.40, 0.14), Vector3(0, 0.27, 0), Kit.paint(TIN))
			Kit.box(n, Vector3(0.50, 0.27, 0.02), Vector3(0, 0.28, 0.07), Kit.paint(FELT))
			for i in 3: Kit.cyl(n, 0.022, 0.46, Vector3(0, 0.20 + i * 0.08, 0.095), Kit.paint(HOT)).rotation.z = PI / 2.0
			for x in [-0.2, 0.2]: Kit.box(n, Vector3(0.05, 0.07, 0.26), Vector3(x, 0.035, 0), Kit.paint(FELT))
		"cutout":
			var flat := Courier3D.new()      # it's of him, and about as thick as a cereal box
			flat.cut_out = true
			n.add_child(flat)
			return n
	Kit.join(n, 1.4)
	return n

# --- The same things on a label ----------------------------------------------

## A little picture of it, in the same colors and a black line, `s` across.
static func picture(ci: CanvasItem, what: String, c: Vector2, s: float) -> void:
	var line := maxf(1.5, s * 0.028)
	var at := func(x: float, y: float) -> Vector2: return c + Vector2(x, y) * s
	var solid := func(pts: PackedVector2Array, color: Color) -> void:
		Look.fill(ci, pts, color)
		Look.outline(ci, pts, Look.INK, line)
	var oval := func(x: float, y: float, rx: float, ry: float, color: Color) -> void: solid.call(Look.round_shape(at.call(x, y), Vector2(rx, ry) * s, 28), color)
	var slab := func(x: float, y: float, w: float, h: float, color: Color) -> void: solid.call(Look.shape_of(Rect2(at.call(x - w * 0.5, y - h * 0.5), Vector2(w, h) * s)), color)
	match what:
		"hat":
			solid.call(Look.round_shape(at.call(0, 0.12), Vector2(0.28, 0.36) * s, 24, PI, TAU), FELT)
			slab.call(0, 0.08, 0.56, 0.09, Color("9a8a7c"))
			oval.call(0, 0.16, 0.44, 0.075, FELT)
		"phones":
			Look.arc(ci, at.call(0, 0.02), 0.31 * s, PI, TAU, Look.INK, s * 0.10)
			for x in [-1.0, 1.0]:
				oval.call(x * 0.31, 0.12, 0.12, 0.18, TIN)
				oval.call(x * 0.34, 0.12, 0.06, 0.11, WOOL)
		"wrap":
			solid.call(PackedVector2Array([at.call(-0.16, 0.30), at.call(0.42, 0.34), at.call(0.42, -0.14), at.call(-0.16, -0.20)]), Color("cfe6ea"))
			oval.call(-0.18, 0.05, 0.16, 0.26, Color("cfe6ea"))
			oval.call(-0.18, 0.05, 0.06, 0.10, CARD)
			for i in 12: Look.disc(ci, at.call(0.06 + 0.11 * (i % 4), -0.08 + 0.13 * floorf(i / 4.0)), s * 0.036, Look.PAPER_LIGHT)
			for i in 12: Look.arc(ci, at.call(0.06 + 0.11 * (i % 4), -0.08 + 0.13 * floorf(i / 4.0)), s * 0.036, 0, TAU, Look.INK, 1.0)
		"pig":
			for x in [-0.18, 0.14]: slab.call(x, 0.26, 0.10, 0.16, PINK)
			oval.call(-0.02, 0.04, 0.36, 0.26, PINK)
			solid.call(PackedVector2Array([at.call(0.10, -0.16), at.call(0.20, -0.34), at.call(0.26, -0.12)]), PINK.darkened(0.12))
			oval.call(0.34, 0.06, 0.08, 0.10, PINK.darkened(0.12))
			Look.disc(ci, at.call(0.20, -0.03), s * 0.03, Look.INK)
			ci.draw_line(at.call(-0.16, -0.17), at.call(0.02, -0.19), Look.INK, line * 2.0)
		"knit":
			for x in [-1.0, 1.0]:
				ci.draw_line(at.call(x * 0.30, -0.38), at.call(-x * 0.16, 0.30), Look.INK, s * 0.055, true)
				Look.disc(ci, at.call(x * 0.30, -0.38), s * 0.05, Look.INK)
			oval.call(0, 0.12, 0.28, 0.27, WOOL)
			for i in 3: Look.arc(ci, at.call(-0.16 + 0.12 * i, 0.36), 0.34 * s, -1.9 + 0.2 * i, -0.9 + 0.1 * i, WOOL.darkened(0.4), line)
		"cream":
			slab.call(0, 0.14, 0.52, 0.34, Look.PAPER_LIGHT)
			slab.call(0, -0.12, 0.58, 0.18, WOOL.lightened(0.25))
			print_frown(ci, at.call(0, 0.08), 0.24 * s, Look.INK)
		"invoice":
			slab.call(0, 0, 0.58, 0.76, LEDGER)
			slab.call(0.02, 0.02, 0.48, 0.64, Look.PAPER_LIGHT)
			for i in 4: ci.draw_line(at.call(-0.14, -0.16 + 0.12 * i), at.call(0.18, -0.16 + 0.12 * i), Look.INK, line)
		"heater":
			for x in [-0.28, 0.28]: slab.call(x, 0.32, 0.08, 0.12, FELT)
			slab.call(0, 0, 0.84, 0.54, TIN)
			slab.call(0, 0, 0.68, 0.36, FELT)
			for i in 3: ci.draw_line(at.call(-0.29, -0.11 + 0.11 * i), at.call(0.29, -0.11 + 0.11 * i), HOT, s * 0.05)
		"cutout":
			solid.call(PackedVector2Array([at.call(0.06, 0.40), at.call(0.34, 0.40), at.call(0.12, 0.02)]), CARD)
			slab.call(-0.06, 0.22, 0.20, 0.36, Color("35506b"))
			slab.call(-0.06, -0.06, 0.32, 0.32, Look.COURIER)
			oval.call(-0.06, -0.30, 0.14, 0.14, Courier3D.SKIN)
			solid.call(Look.round_shape(at.call(-0.06, -0.32), Vector2(0.145, 0.13) * s, 16, PI, TAU), Courier3D.HAIR[0])
