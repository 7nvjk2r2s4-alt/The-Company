class_name TrapProps
extends RefCounted
## The first five traps, and the few things that belong to one floor. The stamp and the sign are modelled in Blender
## (tools/blender/traps.py). The television, the telephone and the desk are built here out of simple shapes, and
## the other nine are in trap_models.gd.

const MODEL := preload("res://art/traps.glb")

static var _parts := {}           # part name -> {mesh, at}
static var _sewn := {}            # which parts -> one mesh

## What each kind of part is made of, by the second word of its name: weight, deep, lift, coat, line.
const MADE_OF := {"paper": [1.05, 0.0, 0.0, 0, 1.0], "dark": [1.7, 1.0, 0.0, 0, 1.0], "plain": [1.05, 0.0, 0.9, 1, 1.0], "ink": [1.05, 0.0, 0.0, 2, 0.0], "gift": [1.0, 0.0, 0.0, 0, 1.0]}

static func _load() -> void:
	if not _parts.is_empty(): return
	var model: Node = MODEL.instantiate()
	for n: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false): _parts[String(n.name)] = {"mesh": n.mesh, "at": n.position}
	model.free()

## One mesh out of every part of a thing whose name ends in one of `only` (or in none of `but`), around `middle`.
static func sewn(thing: String, only: Array = [], but: Array = [], middle := Vector3.ZERO) -> ArrayMesh:
	var key := [thing, only, but]
	if _sewn.has(key): return _sewn[key]
	_load()
	var pieces := []
	for n: String in _parts:
		var words := n.split("_")
		if words[0] != thing or words[2] in but or not (only.is_empty() or words[2] in only): continue
		var made: Array = MADE_OF[words[1]]
		pieces.append({"mesh": _parts[n].mesh, "at": Transform3D(Basis.IDENTITY, _parts[n].at - middle), "weight": made[0], "deep": made[1], "lift": made[2], "coat": made[3], "line": made[4]})
	_sewn[key] = Kit.sew(pieces)
	return _sewn[key]

static func ink() -> ShaderMaterial: return Kit.sewn_ink(coats(0))

## What a trap's made of says how rare it is: ordinary paper, paper in the floor's ink, silver, and gold.
static func paper(grade: int) -> Color: return [Look.PAPER_LIGHT, Color("a9cdb4"), Color("a7b9c6"), Look.GOLD][grade]

static var _made := {}            # things built out of simple shapes, sewn once each -> [mesh, coats]

## Sews together whatever `make` puts under a node, the first time it's asked for, and stands one up.
static func _stand(parent: Node3D, key: String, make: Callable, at := Vector3.ZERO, yields := false) -> MeshInstance3D:
	if not _made.has(key):
		var n := Node3D.new()
		make.call(n)
		var whole := Kit.join(n)
		_made[key] = [whole.mesh, whole.material_override.get_shader_parameter("coats")]
		n.free()
	var on := PackedColorArray()
	for c: Color in _made[key][1]: on.append(Color(c, 0.0))      # its own color, with the lines cut into it
	var m := Kit.sewn_ink(on)
	m.set_shader_parameter("yields", yields)
	return Kit.stand(parent, _made[key][0], at, m, 1.4)

const PHONE_TOP := Vector3(0, 0.80, 0)      # the top of the little table
const ON_HOOK := Vector3(0, 1.28, 0)        # where the handset lies
const SCREEN := Vector3(-0.13, 0.90, 0.37)  # the middle of the picture
const CHAIR := Vector3(0, 0, -0.52)         # where he sits, behind the desk

const RATE := 0.56                # how tall the number on a Loan Offer is
const SMALL_PRINT := "*It went up while you were reading\nthis. And this. And this bit down\nhere. You can stop any time you\nlike. It can't."
## How much of it has been printed by the time he owes this much: the lot, at 120%.
static func small_print(owing: float) -> String: return SMALL_PRINT.left(ceili(owing / 1.2 * SMALL_PRINT.length()))

## Builds one trap under `root` and returns the parts that move, plus the inks that light up when it bites.
static func build(root: Node3D, kind: String, grade := 0) -> Dictionary:
	var p := {"inks": []}
	root.rotation.y = OverheadView.FACE_CAM if kind not in ["bill"] else 0.0
	var key := "%s%d" % [kind, grade]
	match kind:
		"subscription":
			var tv := _stand(root, key, _television.bind(grade), Vector3.ZERO, true)
			var quad := QuadMesh.new()
			quad.size = Vector2(0.76, 0.57)
			p.screen = Kit.add(root, quad, SCREEN, null)
			var glass := ShaderMaterial.new()
			glass.shader = preload("res://shaders/tv.gdshader")
			if grade == 3: glass.set_shader_parameter("glow", Look.GOLD_LIGHT)
			p.screen.material_override = glass
			p.glass = glass
			p.inks.append(tv.material_override)
		"loan":
			var m := _printed(kind, grade, true)
			Kit.stand(root, sewn(kind), Vector3.ZERO, m, 1.4)
			# What he owes has put this much on every charge, and it goes up for as long as he stands there. So does the small print.
			p.words = Kit.words(root, "+0%", RATE, Vector3(0, 1.55, 0.05), Look.INK, Look.number)
			Kit.words(root, "on every charge*", 0.14, Vector3(0, 1.21, 0.05), Look.INK, Look.hand)
			p.small = Kit.words(root, "", 0.055, Vector3(-0.55, 1.12, 0.05), Look.INK, Look.body)
			p.small.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			p.small.vertical_alignment = VERTICAL_ALIGNMENT_TOP
			p.small.line_spacing = -16.0
			p.inks.append(m)
		"paperwork":
			var desk := _stand(root, key, _desk.bind(grade))
			Kit.words(root, "FORMS", 0.17, Vector3(0, 0.37, 0.552), Look.INK, Look.number)
			p.pages = []
			for i in 3:
				var page := QuadMesh.new()
				page.size = Vector2(0.24, 0.32)
				var sheet := ShaderMaterial.new()
				sheet.shader = preload("res://shaders/sheet.gdshader")
				p.pages.append(Kit.add(root, page, Vector3.ZERO, null))
				p.pages[i].material_override = sheet
			p.inks.append(desk.material_override)
		"bill":
			var m := _printed(kind, grade, false)
			p.head = Node3D.new()
			root.add_child(p.head)
			p.head.position.y = 2.1
			p.head.rotation.y = OverheadView.FACE_CAM
			Kit.stand(p.head, sewn(kind), Vector3.ZERO, m, 1.4)
			p.words = Kit.words(p.head, "PAST DUE", 0.21, Vector3(0, 0.20, 0.66), Look.INK, Look.number)
			p.inks.append(m)
		"collector":
			var stand := _stand(root, "table%d" % grade, _table.bind(grade), Vector3.ZERO, true)
			p.phone = Node3D.new()
			root.add_child(p.phone)
			p.phone.position = PHONE_TOP
			p.phone.scale = Vector3.ONE * 1.22
			var set := _stand(p.phone, "phone%d" % grade, _phone.bind(grade), Vector3.ZERO, true)
			p.handset = Node3D.new()
			root.add_child(p.handset)
			p.handset.position = ON_HOOK
			var ear := _stand(p.handset, "handset%d" % grade, _handset.bind(grade))
			p.inks.append_array([stand.material_override, set.material_override, ear.material_override])
		_: TrapModels.build(root, kind, grade, p)
	return p

## A trap modelled in Blender, on the paper its rarity calls for.
static func _printed(kind: String, grade: int, yields: bool) -> ShaderMaterial:
	var m := Kit.sewn_ink(coats(grade))
	m.set_shader_parameter("yields", yields)
	return m

static func coats(grade: int) -> PackedColorArray: return PackedColorArray([Color(paper(grade), 0.0 if grade > 0 else 1.0), Color("fffaf0"), Look.INK])

## The Company's black, unless it's one of the gold ones.
static func _black(grade: int) -> ShaderMaterial: return Kit.print_dark() if grade < 3 else Kit.print_heavy(Look.GOLD)

## A set from about 1961, on splayed legs, with a pair of rabbit's ears.
static func _television(n: Node3D, grade: int) -> void:
	var wood := Kit.print_heavy(paper(grade), Look.INK, Color.BLACK, 1.35)
	var black := _black(grade)
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			var leg := Kit.cyl(n, 0.028, 0.52, Vector3(x * 0.46, 0.24, z * 0.20), black, 0.045)
			leg.rotation = Vector3(-z * 0.20, 0, x * 0.22)
	Kit.box(n, Vector3(1.24, 0.84, 0.60), Vector3(0, 0.90, 0), wood)
	Kit.box(n, Vector3(1.32, 0.05, 0.68), Vector3(0, 1.335, 0), wood)
	Kit.box(n, Vector3(0.88, 0.69, 0.06), Vector3(SCREEN.x, SCREEN.y, 0.32), black)
	for y in [1.10, 0.94]:
		var knob := Kit.cyl(n, 0.062, 0.07, Vector3(0.46, y, 0.33), black)
		knob.rotation.x = PI / 2
	for i in 5: Kit.box(n, Vector3(0.17, 0.018, 0.02), Vector3(0.46, 0.79 - i * 0.045, 0.305), black)
	Kit.ball(n, 0.075, Vector3(0, 1.37, -0.05), black)
	for s in [-1.0, 1.0]:
		var ear := Kit.cyl(n, 0.013, 0.66, Vector3(s * 0.19, 1.66, -0.05), black)
		ear.rotation.z = -s * 0.56
		Kit.ball(n, 0.034, Vector3(s * 0.19, 1.66, -0.05) + Vector3(s * sin(0.56), cos(0.56), 0) * 0.33, black)

static func _table(n: Node3D, grade: int) -> void:
	var wood := Kit.print_heavy(paper(grade), Look.INK, Color.BLACK, 1.35)
	Kit.cyl(n, 0.46, 0.06, Vector3(0, 0.77, 0), wood)
	Kit.cyl(n, 0.075, 0.70, Vector3(0, 0.40, 0), wood, 0.05)
	Kit.ball(n, 0.10, Vector3(0, 0.42, 0), wood)
	Kit.cyl(n, 0.32, 0.07, Vector3(0, 0.035, 0), wood, 0.20)

## A telephone with a dial and a cord. The handset's by itself, because it goes a long way.
static func _phone(n: Node3D, grade: int) -> void:
	var black := _black(grade)
	var body := Kit.cyl(n, 0.36, 0.27, Vector3(0, 0.135, 0), black, 0.19)
	body.scale = Vector3(1.0, 1.0, 0.92)
	Kit.box(n, Vector3(0.34, 0.07, 0.13), Vector3(0, 0.29, -0.02), black)
	for s in [-1.0, 1.0]: for z in [-0.07, 0.05]: Kit.box(n, Vector3(0.045, 0.12, 0.035), Vector3(s * 0.15, 0.36, z), black)
	var tilt := Basis(Vector3.RIGHT, 1.02)
	var face := Vector3(0, 0.165, 0.255)
	Kit.cyl(n, 0.158, 0.03, face, Kit.print_heavy(Color("fffaf0"))).basis = tilt
	Kit.cyl(n, 0.060, 0.045, face + tilt.y * 0.01, black).basis = tilt
	for i in 9:
		var a := i * TAU / 11.0 + 2.0
		Kit.cyl(n, 0.021, 0.02, face + tilt * Vector3(cos(a) * 0.109, 0.016, sin(a) * 0.109), black).basis = tilt

static func _handset(n: Node3D, grade: int) -> void:
	var black := _black(grade)
	var bar := Kit.pill(n, 0.056, 0.56, Vector3(0, 0.045, 0), black)
	bar.rotation.z = PI / 2
	for s in [-1.0, 1.0]:
		Kit.cyl(n, 0.118, 0.10, Vector3(s * 0.285, -0.02, 0), black, 0.08)

## A desk with a chair behind it. Everything on it is exactly where it should be.
static func _desk(n: Node3D, grade: int) -> void:
	var wood := Kit.print_heavy(paper(grade), Look.INK, Color.BLACK, 1.25)
	var black := _black(grade)
	var white := Kit.print_heavy(Color("fffaf0"))
	Kit.box(n, Vector3(1.50, 0.07, 0.72), Vector3(0, 0.575, 0.20), wood)
	for x in [-0.53, 0.53]:
		Kit.box(n, Vector3(0.36, 0.54, 0.60), Vector3(x, 0.27, 0.20), wood)
		for y in [0.42, 0.26, 0.10]: Kit.box(n, Vector3(0.12, 0.028, 0.03), Vector3(x, y, 0.515), black)
	Kit.box(n, Vector3(0.72, 0.40, 0.04), Vector3(0, 0.36, 0.52), white)
	# in on one side, out on the other
	for s in [-1.0, 1.0]:
		Kit.box(n, Vector3(0.36, 0.03, 0.42), Vector3(s * 0.52, 0.63, 0.24), black)
		for e in [-1.0, 1.0]: Kit.box(n, Vector3(0.025, 0.10, 0.42), Vector3(s * 0.52 + e * 0.17, 0.665, 0.24), black)
	Kit.box(n, Vector3(0.27, 0.16, 0.35), Vector3(0.52, 0.72, 0.24), white)
	# the stamp he isn't allowed to touch
	Kit.box(n, Vector3(0.13, 0.05, 0.10), Vector3(0.20, 0.635, 0.42), black)
	Kit.cyl(n, 0.018, 0.08, Vector3(0.20, 0.70, 0.42), black)
	Kit.ball(n, 0.036, Vector3(0.20, 0.755, 0.42), black)
	Kit.box(n, Vector3(0.42, 0.05, 0.40), CHAIR + Vector3(0, 0.29, 0.02), wood)
	Kit.box(n, Vector3(0.42, 0.34, 0.045), CHAIR + Vector3(0, 0.60, -0.20), wood)
	for x in [-0.17, 0.17]:
		for z in [-0.17, 0.17]: Kit.cyl(n, 0.02, 0.28, CHAIR + Vector3(x, 0.14, z), black)
		Kit.cyl(n, 0.017, 0.40, CHAIR + Vector3(x, 0.47, -0.19), black)

## A present with nobody's name on it.
static func gift(root: Node3D) -> void:
	Kit.stand(root, sewn("gift", ["ribbon"]), Vector3.ZERO, ink(), 1.4)
	Kit.stand(root, sewn("gift", ["box"]), Vector3.ZERO, Kit.sewn_ink(PackedColorArray([Color(Color("d98a2b"), 0.0)]), true), 1.4)
