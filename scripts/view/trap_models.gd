class_name TrapModels
extends RefCounted
## The nine traps that came with the nine couriers, built out of simple shapes like the television and the telephone:
## steps, fins and rounded shoulders, as if the Company had bought everything in the same good year.
## TrapProps.build() calls build(). TrapShow moves the parts.

const DOOR_R := 0.72              # the Revolving Door, before it's scaled
const DOOR_H := 1.78
const TURRET := Vector3(0, 1.36, 0)
const BEAM := Vector3(0, 1.20, 0.10)
const PAN := Vector3(0.52, -0.40, 0)
const GLASS := Vector3(0, 1.20, 0)
const DRAWER := Vector3(0, 1.36, 0.02)
const CARD := Vector3(0, 0.97, 0.245)
const TUBE := Vector3(0, 0.86, 0.275) # the middle of the Algorithm's screen
const PEN := Vector3(0.16, 1.16, 0.20)

static func _wood(grade: int, weight := 1.3) -> ShaderMaterial: return Kit.print_heavy(TrapProps.paper(grade), Look.INK, Color.BLACK, weight)
static func _white() -> ShaderMaterial: return Kit.print_heavy(Color("fffaf0"), Look.INK, Color.BLACK, 0.7)

## Three steps up, each smaller than the last.
static func _steps(n: Node3D, r: float, a: Material, b: Material) -> void:
	Kit.cyl(n, r, 0.07, Vector3(0, 0.035, 0), b)
	Kit.cyl(n, r * 0.80, 0.07, Vector3(0, 0.105, 0), a)
	Kit.cyl(n, r * 0.60, 0.06, Vector3(0, 0.17, 0), b)

## A cylinder lying on its side, facing us.
static func _dial(n: Node3D, r: float, deep: float, at: Vector3, m: Material, top := -1.0) -> MeshInstance3D:
	var d := Kit.cyl(n, r, deep, at, m, top)
	d.rotation.x = PI / 2
	return d

static func _part(root: Node3D, key: String, make: Callable, at: Vector3, yields := false) -> Array:
	var n := Node3D.new()
	root.add_child(n)
	n.position = at
	return [n, TrapProps._stand(n, key, make, Vector3.ZERO, yields).material_override]

## A form, or a strip of one, with its own number of lines on it.
static func _sheet(parent: Node3D, size: Vector2, at: Vector3, rows := 5.0) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = size
	var s := Kit.add(parent, q, at, null)
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/sheet.gdshader")
	m.set_shader_parameter("rows", rows)
	s.material_override = m
	return s

## A row, or a frame, of little bulbs on one sheet, so a hundred of them cost one draw.
static func _bulbs(parent: Node3D, size: Vector2, at: Vector3, across: float, down: float, frame := false) -> ShaderMaterial:
	var q := QuadMesh.new()
	q.size = size
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/bulbs.gdshader")
	m.set_shader_parameter("count", Vector2(across, down))
	m.set_shader_parameter("frame", 1.0 if frame else 0.0)
	Kit.add(parent, q, at, null).material_override = m
	return m

static func build(root: Node3D, kind: String, grade: int, p: Dictionary) -> void:
	var key := "%s%d" % [kind, grade]
	var inks: Array = p.inks
	match kind:
		"camera":
			inks.append(TrapProps._stand(root, key, _post.bind(grade)).material_override)
			var t := _part(root, "turret%d" % grade, _turret.bind(grade), TURRET)
			p.turret = t[0]
			inks.append(t[1])
			p.ticket = _sheet(root, Vector2(0.20, 0.42), Vector3(0, 1.0, 0.16), 4.0)
			p.ticket.visible = false
			p.mouth = _spot(root, Vector3(0, 1.3, 0.2))
		"tax":
			inks.append(TrapProps._stand(root, key, _scales.bind(grade), Vector3.ZERO, true).material_override)
			p.words = Kit.words(root, "%d%%" % roundi(Defs.TAX_SHARE * Defs.strength(kind, grade) * 100.0), 0.215, Vector3(0, 1.665, 0.155), Look.INK, Look.number)
			var b := _part(root, "beam%d" % grade, _beam.bind(grade), BEAM)
			p.beam = b[0]
			inks.append(b[1])
			p.pans = []
			for s in [-1.0, 1.0]:
				var pan := _part(root, "pan%d" % grade, _pan.bind(grade), BEAM + PAN * Vector3(s, 1, 1))
				p.pans.append(pan[0])
			p.pile = Kit.cyl(p.pans[1], 0.15, 1.0, Vector3(0, 0.03, 0), Kit.paint(Look.GOLD))
			p.pile.visible = false
			p.mouth = p.pans[1]
		"revolve":
			inks.append(TrapProps._stand(root, key, _doorway.bind(grade), Vector3.ZERO, true).material_override)
			var w := _part(root, "wings%d" % grade, _wings.bind(grade), Vector3.ZERO)
			p.wings = w[0]
			for i in 4:
				var pane := QuadMesh.new()
				pane.size = Vector2(DOOR_R - 0.10, DOOR_H - 0.16)
				var turn := Basis(Vector3.UP, i * PI / 2)
				Kit.add(p.wings, pane, turn * Vector3((DOOR_R - 0.02) * 0.5, DOOR_H * 0.5, 0), _glass(0.20)).basis = turn
			p.sign = Kit.words(root, "WAY UP", 0.15, Vector3(0, DOOR_H + 0.075, DOOR_R + 0.085), Look.PAPER_LIGHT if grade < 3 else Look.INK, Look.head)
		"late":
			inks.append(TrapProps._stand(root, key, _plinth.bind(grade), Vector3.ZERO, true).material_override)
			p.words = Kit.words(root, "0", 0.34, Vector3(0, 0.29, 0.335), Look.INK, Look.number)
			var g := _part(root, "hourglass%d" % grade, _hourglass.bind(grade), GLASS, true)
			p.glass_node = g[0]
			inks.append(g[1])
			for s in [-1.0, 1.0]: Kit.cyl(p.glass_node, 0.285 if s < 0.0 else 0.035, 0.46, Vector3(0, s * 0.235, 0), _glass(0.26), 0.035 if s < 0.0 else 0.285)
			p.sand = [Kit.cyl(p.glass_node, 0.25, 1.0, Vector3.ZERO, Kit.paint(Look.GOLD), 0.03), Kit.cyl(p.glass_node, 0.02, 1.0, Vector3.ZERO, Kit.paint(Look.GOLD), 0.25)]
			for s in p.sand: s.material_overlay = null
			p.stream = Kit.box(p.glass_node, Vector3(0.025, 0.44, 0.025), Vector3(0, -0.20, 0), Kit.flat(Look.GOLD))
			p.mouth = _spot(root, GLASS + Vector3(0, 0.5, 0))
		"clock":
			inks.append(TrapProps._stand(root, key, _punch_clock.bind(grade), Vector3.ZERO, true).material_override)
			p.words = Kit.words(root, str(roundi(Defs.SHIFT * Defs.strength(kind, grade))), 0.30, Vector3(0, 1.235, 0.285), Look.INK, Look.number)
			p.hand = Kit.box(root, Vector3(0.035, 0.10, 0.02), Vector3(0, 1.34, 0.28), Kit.flat(Look.OXBLOOD))
			p.card = _sheet(root, Vector2(0.24, 0.34), CARD, 4.0)
			var l := _part(root, "arm%d" % grade, _lever.bind(grade), Vector3(0.43, 0.90, 0.05))
			p.lever = l[0]
			inks.append(l[1])
		"records":
			inks.append(TrapProps._stand(root, key, _cabinet.bind(grade), Vector3.ZERO, true).material_override)
			var d := _part(root, "drawer%d" % grade, _drawer.bind(grade), DRAWER, true)
			p.drawer = d[0]
			inks.append(d[1])
			p.words = Kit.words(root, "0", 0.24, Vector3(0, 1.865, 0.125), Look.INK, Look.number)
			p.pages = []
			for i in 3:
				p.pages.append(_sheet(root, Vector2(0.30, 0.40), Vector3.ZERO))
				p.pages[i].visible = false
			p.mouth = p.drawer
		"algorithm":
			inks.append(TrapProps._stand(root, key, _machine.bind(grade), Vector3.ZERO, true).material_override)
			p.reels = []
			for s in [-1.0, 1.0]:
				var r := _part(root, "reel%d" % grade, _reel.bind(grade), Vector3(s * 0.25, 1.32, 0.285))
				p.reels.append(r[0])
			p.tube = Kit.box(root, Vector3(0.66, 0.36, 0.02), TUBE, Kit.flat(Color("07100f")))
			p.words = Kit.words(root, "0", 0.29, TUBE + Vector3(0, 0, 0.02), Look.PAPER_LIGHT, Look.number)
			p.bulbs = _bulbs(root, Vector2(0.72, 0.18), Vector3(0, 0.46, 0.29), 10.0, 3.0)
			p.mouth = _spot(root, TUBE)
		"sale":
			inks.append(TrapProps._stand(root, key, _podium.bind(grade), Vector3.ZERO, true).material_override)
			var g := _part(root, "goods%d" % grade, _goods.bind(grade), Vector3(0, 0.72, 0.10))
			p.goods = g[0]
			inks.append(g[1])
			p.bulbs = _bulbs(root, Vector2(1.42, 0.62), Vector3(0, 1.62, -0.115), 15.0, 7.0, true)
			p.words = Kit.words(root, "SALE", 0.35, Vector3(0, 1.62, -0.10), Look.INK, Look.number)
			p.price = Kit.words(root, str(roundi(Defs.SALE_AMOUNT * Defs.strength(kind, grade))), 0.24, Vector3(0, 0.155, 0.545), Look.INK, Look.number)
			p.mouth = p.goods
		"contract":
			inks.append(TrapProps._stand(root, key, _lectern.bind(grade), Vector3.ZERO, true).material_override)
			_sheet(root, Vector2(0.60, 0.58), Vector3(0, 1.145, 0.10), 6.0).rotation.x = -PI / 2 + 0.52
			_sheet(root, Vector2(0.56, 0.86), Vector3(0, 0.55, 0.46), 9.0).rotation.x = -0.10
			_sheet(root, Vector2(0.56, 0.62), Vector3(0, 0.03, 0.80), 6.0).rotation = Vector3(-PI / 2, 0, 0.0)
			p.seal = _dial(root, 0.085, 0.02, Vector3(0.14, 0.24, 0.505), Kit.flat(Look.OXBLOOD))
			var q := _part(root, "pen%d" % grade, _pen.bind(grade), PEN)
			p.pen = q[0]
			inks.append(q[1])
			p.mouth = _spot(root, Vector3(0, 1.1, 0.2))

static func _spot(root: Node3D, at: Vector3) -> Node3D:
	var n := Node3D.new()
	root.add_child(n)
	n.position = at
	return n

static func _glass(alpha: float) -> StandardMaterial3D: return Kit.flat(Look.PAPER_LIGHT, alpha)

# --- The Speed Camera ---------------------------------------------------------

static func _post(n: Node3D, grade: int) -> void:
	var steel := _wood(grade)
	var black := TrapProps._black(grade)
	_steps(n, 0.42, steel, black)
	Kit.cyl(n, 0.075, 1.10, Vector3(0, 0.74, 0), black, 0.05)
	for y in [0.42, 0.52, 0.62]: Kit.cyl(n, 0.105, 0.035, Vector3(0, y, 0), steel)
	Kit.cyl(n, 0.13, 0.05, Vector3(0, 1.27, 0), steel, 0.17)

static func _turret(n: Node3D, grade: int) -> void:
	var steel := _wood(grade)
	var black := TrapProps._black(grade)
	Kit.ball(n, 0.10, Vector3.ZERO, black)
	Kit.box(n, Vector3(0.50, 0.40, 0.44), Vector3(0, 0.26, -0.04), steel)
	var back := _dial(n, 0.20, 0.50, Vector3(0, 0.26, -0.22), steel, 0.06)      # a streamlined tail
	back.rotation.x = -PI / 2
	for x in [-0.15, 0.0, 0.15]: Kit.box(n, Vector3(0.028, 0.10, 0.50), Vector3(x, 0.48, -0.10), black)
	_dial(n, 0.215, 0.07, Vector3(0, 0.26, 0.20), black)
	_dial(n, 0.165, 0.16, Vector3(0, 0.26, 0.28), steel, 0.19)
	_dial(n, 0.135, 0.03, Vector3(0, 0.26, 0.365), _white())
	_dial(n, 0.062, 0.03, Vector3(0, 0.26, 0.38), black)
	# and the flash, in a dish
	_dial(n, 0.075, 0.13, Vector3(0.43, 0.38, 0.06), black, 0.20)
	Kit.ball(n, 0.085, Vector3(0.43, 0.38, 0.14), _white())
	Kit.box(n, Vector3(0.20, 0.04, 0.05), Vector3(0.32, 0.38, 0.0), black)

# --- Income Tax ---------------------------------------------------------------

static func _scales(n: Node3D, grade: int) -> void:
	var brass := _wood(grade)
	var black := TrapProps._black(grade)
	_steps(n, 0.50, brass, black)
	Kit.cyl(n, 0.10, 1.02, Vector3(0, 0.70, 0), brass, 0.07)
	for i in 6:
		var a := i * TAU / 6.0
		Kit.box(n, Vector3(0.02, 0.86, 0.02), Vector3(cos(a) * 0.10, 0.66, sin(a) * 0.10), black)
	Kit.ball(n, 0.10, Vector3(0, 1.20, 0), black)
	# the sun comes up behind the rate
	_dial(n, 0.38, 0.07, Vector3(0, 1.66, 0), black)
	_dial(n, 0.335, 0.05, Vector3(0, 1.66, 0.05), _white())
	for i in 9:
		var a := PI * (0.04 + 0.92 * i / 8.0)
		var ray := Kit.box(n, Vector3(0.055, 0.20 if i % 2 else 0.30, 0.04), Vector3(cos(a), sin(a), 0) * (0.45 if i % 2 else 0.50) + Vector3(0, 1.66, 0), black if i % 2 else brass)
		ray.rotation.z = a - PI / 2

static func _beam(n: Node3D, grade: int) -> void:
	var black := TrapProps._black(grade)
	Kit.box(n, Vector3(1.08, 0.055, 0.05), Vector3.ZERO, black)
	_dial(n, 0.085, 0.10, Vector3.ZERO, _wood(grade))
	for s in [-1.0, 1.0]: Kit.ball(n, 0.05, Vector3(s * 0.53, 0, 0), black)

static func _pan(n: Node3D, grade: int) -> void:
	var black := TrapProps._black(grade)
	for i in 3:
		var a := i * TAU / 3.0 + 0.5
		var chain := Kit.cyl(n, 0.011, 0.44, Vector3(cos(a) * 0.105, 0.20, sin(a) * 0.105), black)
		chain.basis = Basis(Vector3(-sin(a), 0, cos(a)), 0.48)
	Kit.cyl(n, 0.13, 0.055, Vector3(0, -0.005, 0), _wood(grade), 0.24)

# --- The Revolving Door -------------------------------------------------------

static func _doorway(n: Node3D, grade: int) -> void:
	var brass := _wood(grade)
	var black := TrapProps._black(grade)
	var r := DOOR_R + 0.08
	Kit.cyl(n, r, 0.04, Vector3(0, 0.02, 0), black)
	Kit.cyl(n, r, 0.15, Vector3(0, DOOR_H + 0.075, 0), black)
	Kit.cyl(n, r * 0.84, 0.09, Vector3(0, DOOR_H + 0.19, 0), brass)
	Kit.cyl(n, r * 0.62, 0.08, Vector3(0, DOOR_H + 0.27, 0), black)
	Kit.cyl(n, r * 0.38, 0.08, Vector3(0, DOOR_H + 0.35, 0), brass)
	Kit.ball(n, 0.10, Vector3(0, DOOR_H + 0.44, 0), black)
	# the two curved sides, as far as you can see them: a row of thin posts each
	for side in [0.0, PI]:
		for i in 5:
			var a: float = side + PI * 0.5 + (i - 2) * 0.27
			Kit.cyl(n, 0.030 if i in [0, 4] else 0.014, DOOR_H, Vector3(sin(a) * r * 0.97, DOOR_H * 0.5, cos(a) * r * 0.97), black)

static func _wings(n: Node3D, grade: int) -> void:
	var black := TrapProps._black(grade)
	Kit.cyl(n, 0.035, DOOR_H, Vector3(0, DOOR_H * 0.5, 0), black)
	for i in 4:
		var turn := Basis(Vector3.UP, i * PI / 2)
		var l := DOOR_R - 0.02
		for y in [0.08, DOOR_H * 0.46, DOOR_H - 0.06]: Kit.box(n, Vector3(l, 0.05, 0.03), turn * Vector3(l * 0.5, y, 0), black).basis = turn
		Kit.box(n, Vector3(0.04, DOOR_H - 0.06, 0.03), turn * Vector3(l, DOOR_H * 0.5, 0), black).basis = turn

# --- The Late Fee ---------------------------------------------------------------

static func _plinth(n: Node3D, grade: int) -> void:
	var stone := _wood(grade)
	var black := TrapProps._black(grade)
	Kit.box(n, Vector3(1.02, 0.07, 0.72), Vector3(0, 0.035, 0), black)
	Kit.box(n, Vector3(0.90, 0.46, 0.60), Vector3(0, 0.28, 0), stone)
	Kit.box(n, Vector3(0.68, 0.36, 0.04), Vector3(0, 0.29, 0.305), _white())
	Kit.box(n, Vector3(0.98, 0.06, 0.68), Vector3(0, 0.53, 0), black)
	Kit.box(n, Vector3(0.72, 0.06, 0.50), Vector3(0, 0.59, 0), stone)

## Around its own middle, because it gets turned over.
static func _hourglass(n: Node3D, grade: int) -> void:
	var brass := _wood(grade)
	var black := TrapProps._black(grade)
	for s in [-1.0, 1.0]:
		Kit.cyl(n, 0.37, 0.06, Vector3(0, s * 0.50, 0), black)
		Kit.cyl(n, 0.30, 0.05, Vector3(0, s * 0.555, 0), brass)
	for i in 4:
		var a := i * TAU / 4.0 + PI / 4
		Kit.cyl(n, 0.022, 0.98, Vector3(cos(a) * 0.325, 0, sin(a) * 0.325), black)
		Kit.ball(n, 0.042, Vector3(cos(a) * 0.325, 0, sin(a) * 0.325), brass)
	Kit.ring(n, 0.055, 0.02, Vector3.ZERO, black)

# --- The Time Clock ---------------------------------------------------------------

static func _punch_clock(n: Node3D, grade: int) -> void:
	var steel := _wood(grade)
	var black := TrapProps._black(grade)
	Kit.box(n, Vector3(0.92, 0.07, 0.56), Vector3(0, 0.035, 0), black)
	Kit.box(n, Vector3(0.78, 1.18, 0.42), Vector3(0, 0.66, 0), steel)
	_dial(n, 0.39, 0.42, Vector3(0, 1.25, 0), steel)
	# a bell, and wings on its shoulders
	Kit.ball(n, 0.13, Vector3(0, 1.69, 0), black)
	Kit.cyl(n, 0.16, 0.03, Vector3(0, 1.655, 0), steel)
	for s in [-1.0, 1.0]: for i in 3: Kit.box(n, Vector3(0.05 + 0.05 * i, 0.05, 0.30), Vector3(s * (0.41 + 0.025 * i), 1.06 - i * 0.10, 0), black)
	_dial(n, 0.345, 0.05, Vector3(0, 1.27, 0.215), black)
	_dial(n, 0.295, 0.05, Vector3(0, 1.27, 0.235), _white())
	for i in 12:
		var a := i * TAU / 12.0
		Kit.box(n, Vector3(0.022, 0.05 if i % 3 else 0.075, 0.02), Vector3(sin(a) * 0.255, 1.27 + cos(a) * 0.255, 0.262), black).rotation.z = -a
	# where the card goes in, and a rack of everybody else's
	Kit.box(n, Vector3(0.40, 0.09, 0.07), Vector3(0, 0.82, 0.235), black)
	for i in 4:
		for y in [0.30, 0.52]:
			Kit.box(n, Vector3(0.13, 0.13, 0.03), Vector3(-0.255 + i * 0.17, y + 0.04, 0.225), _white())
			Kit.box(n, Vector3(0.155, 0.07, 0.05), Vector3(-0.255 + i * 0.17, y - 0.02, 0.235), black)

static func _lever(n: Node3D, grade: int) -> void:
	var black := TrapProps._black(grade)
	Kit.box(n, Vector3(0.05, 0.06, 0.34), Vector3(0, 0, 0.14), black)
	Kit.ball(n, 0.075, Vector3(0, 0, 0.33), _wood(grade))

# --- Old Records ----------------------------------------------------------------

static func _cabinet(n: Node3D, grade: int) -> void:
	var steel := _wood(grade)
	var black := TrapProps._black(grade)
	Kit.box(n, Vector3(0.90, 0.07, 0.72), Vector3(0, 0.035, 0), black)
	Kit.box(n, Vector3(0.80, 1.10, 0.60), Vector3(0, 0.62, 0), steel)
	for x in [-0.385, 0.385]: Kit.box(n, Vector3(0.03, 0.40, 0.60), Vector3(x, 1.36, 0), steel)      # round the one that opens
	Kit.box(n, Vector3(0.80, 0.40, 0.03), Vector3(0, 1.36, -0.285), black)
	Kit.box(n, Vector3(0.88, 0.07, 0.68), Vector3(0, 1.585, 0), black)
	Kit.box(n, Vector3(0.68, 0.06, 0.50), Vector3(0, 1.65, 0), steel)
	Kit.box(n, Vector3(0.62, 0.32, 0.08), Vector3(0, 1.85, 0.06), black)
	Kit.box(n, Vector3(0.55, 0.25, 0.04), Vector3(0, 1.85, 0.10), _white())
	for y in [0.27, 0.62, 0.97]: _front(n, Vector3(0, y, 0.31), steel, black)

static func _front(n: Node3D, at: Vector3, steel: Material, black: Material) -> void:
	Kit.box(n, Vector3(0.72, 0.31, 0.035), at, steel)
	Kit.box(n, Vector3(0.24, 0.09, 0.02), at + Vector3(0, 0.07, 0.022), _white())
	Kit.box(n, Vector3(0.26, 0.035, 0.07), at + Vector3(0, -0.06, 0.05), black)

static func _drawer(n: Node3D, grade: int) -> void:
	var steel := _wood(grade)
	var black := TrapProps._black(grade)
	_front(n, Vector3(0, 0, 0.29), steel, black)
	for x in [-0.34, 0.34]: Kit.box(n, Vector3(0.02, 0.22, 0.54), Vector3(x, -0.03, 0.01), black)
	Kit.box(n, Vector3(0.68, 0.02, 0.54), Vector3(0, -0.14, 0.01), black)
	for i in 6: Kit.box(n, Vector3(0.60, 0.27, 0.018), Vector3(0.02 * (i % 3 - 1), 0.0 + 0.02 * (i % 2), -0.20 + i * 0.075), _white())

# --- The Algorithm --------------------------------------------------------------

static func _machine(n: Node3D, grade: int) -> void:
	var steel := _wood(grade)
	var black := TrapProps._black(grade)
	Kit.box(n, Vector3(1.24, 0.08, 0.64), Vector3(0, 0.04, 0), black)
	Kit.box(n, Vector3(1.10, 1.26, 0.52), Vector3(0, 0.70, 0), steel)
	# round shoulders
	Kit.box(n, Vector3(0.70, 0.22, 0.52), Vector3(0, 1.43, 0), steel)
	for s in [-1.0, 1.0]: _dial(n, 0.21, 0.52, Vector3(s * 0.34, 1.33, 0), steel)
	for i in 3: Kit.box(n, Vector3(0.66 - i * 0.18, 0.05, 0.40 - i * 0.09), Vector3(0, 1.565 + i * 0.05, 0), black if i % 2 == 0 else steel)
	Kit.cyl(n, 0.018, 0.40, Vector3(0, 1.84, 0), black)
	for y in [1.76, 1.86, 1.96]: Kit.cyl(n, 0.10 - (y - 1.76) * 0.25, 0.022, Vector3(0, y, 0), steel)
	Kit.ball(n, 0.06, Vector3(0, 2.06, 0), black)
	Kit.box(n, Vector3(0.80, 0.48, 0.05), TUBE - Vector3(0, 0, 0.03), black)
	Kit.box(n, Vector3(0.82, 0.26, 0.04), Vector3(0, 0.46, 0.26), black)
	Kit.box(n, Vector3(0.50, 0.07, 0.05), Vector3(0, 0.22, 0.27), black)
	for s in [-1.0, 1.0]: for i in 4: Kit.box(n, Vector3(0.05, 0.035, 0.40), Vector3(s * 0.57, 0.42 + i * 0.13, 0), black)

static func _reel(n: Node3D, grade: int) -> void:
	var black := TrapProps._black(grade)
	_dial(n, 0.195, 0.05, Vector3.ZERO, black)
	_dial(n, 0.165, 0.03, Vector3(0, 0, 0.022), _white())
	_dial(n, 0.05, 0.06, Vector3(0, 0, 0.03), black)
	for i in 3: Kit.box(n, Vector3(0.05, 0.16, 0.03), Vector3(sin(i * TAU / 3.0), cos(i * TAU / 3.0), 0) * 0.095 + Vector3(0, 0, 0.03), black).rotation.z = -i * TAU / 3.0

# --- The Flash Sale ---------------------------------------------------------------

static func _podium(n: Node3D, grade: int) -> void:
	var stone := _wood(grade)
	var black := TrapProps._black(grade)
	Kit.cyl(n, 0.60, 0.07, Vector3(0, 0.035, 0), black)
	Kit.cyl(n, 0.53, 0.20, Vector3(0, 0.15, 0), _white())
	Kit.cyl(n, 0.42, 0.14, Vector3(0, 0.32, 0), black)
	Kit.cyl(n, 0.33, 0.12, Vector3(0, 0.45, 0), stone)
	for s in [-1.0, 1.0]:
		Kit.cyl(n, 0.04, 1.30, Vector3(s * 0.55, 0.68, -0.20), black)
		for i in 3: Kit.cyl(n, 0.065, 0.03, Vector3(s * 0.55, 1.02 + i * 0.07, -0.20), stone)
	Kit.box(n, Vector3(1.48, 0.68, 0.10), Vector3(0, 1.62, -0.18), black)
	for i in 3: Kit.box(n, Vector3(1.0 - i * 0.30, 0.07, 0.08), Vector3(0, 1.99 + i * 0.07, -0.18), stone if i % 2 == 0 else black)

## Something with fins on it. He doesn't know what it does either.
static func _goods(n: Node3D, grade: int) -> void:
	var black := TrapProps._black(grade)
	var white := _white()
	var hull := Kit.pill(n, 0.17, 0.74, Vector3(0, 0.05, 0), black)
	hull.rotation.z = PI / 2
	for x in [-0.15, -0.03, 0.20]: Kit.cyl(n, 0.180, 0.05 if x < 0.0 else 0.10, Vector3(x, 0.05, 0), white).rotation.z = PI / 2
	var nose := Kit.cyl(n, 0.09, 0.20, Vector3(0.42, 0.05, 0), white, 0.015)
	nose.rotation.z = -PI / 2
	for i in 3:
		var turn := Basis(Vector3.RIGHT, i * TAU / 3.0)
		Kit.box(n, Vector3(0.24, 0.24, 0.03), turn * Vector3(0, 0.20, 0) + Vector3(-0.31, 0.05, 0), white).basis = turn

# --- The Non-Compete ---------------------------------------------------------------

static func _lectern(n: Node3D, grade: int) -> void:
	var wood := _wood(grade)
	var black := TrapProps._black(grade)
	Kit.box(n, Vector3(0.92, 0.08, 0.62), Vector3(0, 0.04, 0), black)
	Kit.box(n, Vector3(0.74, 0.07, 0.48), Vector3(0, 0.115, 0), wood)
	Kit.box(n, Vector3(0.44, 0.80, 0.30), Vector3(0, 0.54, 0), wood)
	for x in [-0.16, 0.0, 0.16]: Kit.box(n, Vector3(0.05, 0.78, 0.34), Vector3(x, 0.54, 0), black)
	Kit.box(n, Vector3(0.62, 0.07, 0.42), Vector3(0, 0.96, 0), black)
	var top := Kit.box(n, Vector3(0.92, 0.07, 0.68), Vector3(0, 1.10, 0.08), wood)
	top.rotation.x = 0.52
	var lip := Kit.box(n, Vector3(0.92, 0.09, 0.05), Vector3(0, 0.955, 0.38), black)
	lip.rotation.x = 0.52
	# wings either side, like the front of a big car
	for s in [-1.0, 1.0]: for i in 3: Kit.box(n, Vector3(0.04, 0.40 - i * 0.11, 0.30), Vector3(s * (0.26 + i * 0.075), 0.72 + i * 0.045, 0), black if i % 2 else wood)

static func _pen(n: Node3D, grade: int) -> void:
	var black := TrapProps._black(grade)
	Kit.cyl(n, 0.006, 0.10, Vector3(0, 0.05, 0), _wood(grade), 0.028)
	Kit.cyl(n, 0.032, 0.42, Vector3(0, 0.31, 0), black, 0.022)
	Kit.cyl(n, 0.036, 0.03, Vector3(0, 0.13, 0), _wood(grade))
