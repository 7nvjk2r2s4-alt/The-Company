class_name TrapProps
extends RefCounted
## The five traps, and the few things that belong to one floor. Modelled in Blender
## (tools/blender/traps.py): everything the Company owns is turned or milled, like the parts of a press.

const MODEL := preload("res://art/traps.glb")

static var _meshes := {}          # part name -> {mesh, at}

## Adds every part of one thing under `root`. Returns the parts by the last word of their names.
static func assemble(root: Node3D, thing: String, inks: Dictionary) -> Dictionary:
	if _meshes.is_empty():
		var model: Node = MODEL.instantiate()
		for n: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false): _meshes[String(n.name)] = {"mesh": n.mesh, "at": n.position}
		model.free()
	var out := {}
	for n: String in _meshes:
		var words := n.split("_")
		if words[0] != thing: continue
		var m := MeshInstance3D.new()
		m.mesh = _meshes[n].mesh
		m.position = _meshes[n].at
		m.material_override = inks[words[1]]
		if words[1] != "ink": m.material_overlay = Kit.outline(Kit.ROUND, inks[words[1]].get_meta("line"), 1.4)
		root.add_child(m)
		out[words[2]] = m
	return out

static func _plain() -> ShaderMaterial:
	var m := Kit.print_heavy(Color("fffaf0"), Look.INK, Color("5a4ad0"))
	m.set_shader_parameter("lift", 0.9)
	return m

static func _inks() -> Dictionary:
	return {"paper": Kit.print_heavy(Look.PAPER_LIGHT, Look.INK, Color("7a5cff")), "dark": Kit.print_dark(Color("3a2a9a")),
		"plain": _plain(), "ink": Kit.flat(Look.INK), "gift": Kit.paint(Color("d98a2b"))}

## Builds one trap under `root` and returns the parts that move, plus the inks that light up when it bites.
static func build(root: Node3D, kind: String) -> Dictionary:
	var inks := _inks()
	var p := {"inks": [inks.paper, inks.dark]}
	match kind:
		"subscription":
			root.rotation.y = OverheadView.FACE_CAM
			p.needle = assemble(root, kind, inks).needle
		"loan":
			root.rotation.y = OverheadView.FACE_CAM
			assemble(root, kind, inks)
			Kit.words(root, "0%", 0.64, Vector3(0, 1.45, 0.05), Look.INK, Look.number)
			Kit.words(root, "for now", 0.2, Vector3(0, 1.03, 0.05), Look.INK, Look.hand)
		"paperwork":
			root.rotation.y = OverheadView.FACE_CAM
			assemble(root, kind, inks)
		"bill":
			p.head = Node3D.new()
			root.add_child(p.head)
			p.head.position.y = 2.1
			p.head.rotation.y = OverheadView.FACE_CAM
			assemble(p.head, kind, inks)
			Kit.words(p.head, "PAST DUE", 0.21, Vector3(0, 0.20, 0.66), Look.INK, Look.number)
		"collector":
			p.head = Node3D.new()
			root.add_child(p.head)
			assemble(p.head, kind, inks)
			# the face turns on its own, on top of the coat
			p.face = Node3D.new()
			p.head.add_child(p.face)
			p.face.position = Vector3(0, 1.44, 0)
			for m in p.head.get_children(): if m is MeshInstance3D and m.position.y > 1.3: m.reparent(p.face)
	return p

## A reader by a door that charges him, on the floor with badge readers.
static func badge_reader(root: Node3D) -> void: assemble(root, "badge", _inks())

## A present with nobody's name on it.
static func gift(root: Node3D) -> void: assemble(root, "gift", _inks())
