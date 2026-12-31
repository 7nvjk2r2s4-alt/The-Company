class_name TrapProps
extends RefCounted
## The five traps, and the few things that belong to one floor. Modelled in Blender
## (tools/blender/traps.py): everything the Company owns is turned or milled, like the parts of a press.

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

static func ink() -> ShaderMaterial: return Kit.sewn_ink(PackedColorArray([Look.PAPER_LIGHT, Color("fffaf0"), Look.INK]))

## Builds one trap under `root` and returns the parts that move, plus the inks that light up when it bites.
static func build(root: Node3D, kind: String) -> Dictionary:
	var m := ink()
	var p := {"inks": [m]}
	m.set_shader_parameter("yields", kind in ["paperwork", "subscription"])
	match kind:
		"subscription":
			root.rotation.y = OverheadView.FACE_CAM
			Kit.stand(root, sewn(kind, [], ["needle"]), Vector3.ZERO, m, 1.4)
			_load()
			p.needle = Kit.add(root, _parts.subscription_ink_needle.mesh, _parts.subscription_ink_needle.at, Kit.flat(Look.INK))
		"loan":
			root.rotation.y = OverheadView.FACE_CAM
			Kit.stand(root, sewn(kind), Vector3.ZERO, m, 1.4)
			Kit.words(root, "0%", 0.64, Vector3(0, 1.45, 0.05), Look.INK, Look.number)
			Kit.words(root, "for now", 0.2, Vector3(0, 1.03, 0.05), Look.INK, Look.hand)
		"paperwork":
			root.rotation.y = OverheadView.FACE_CAM
			Kit.stand(root, sewn(kind), Vector3.ZERO, m, 1.4)
		"bill":
			p.head = Node3D.new()
			root.add_child(p.head)
			p.head.position.y = 2.1
			p.head.rotation.y = OverheadView.FACE_CAM
			Kit.stand(p.head, sewn(kind), Vector3.ZERO, m, 1.4)
			p.words = Kit.words(p.head, "PAST DUE", 0.21, Vector3(0, 0.20, 0.66), Look.INK, Look.number)
		"collector":
			p.head = Node3D.new()
			root.add_child(p.head)
			Kit.stand(p.head, sewn(kind, ["coat", "buttons", "collar"]), Vector3.ZERO, m, 1.4)
			# the face turns on its own, on top of the coat
			p.face = Kit.stand(p.head, sewn(kind, [], ["coat", "buttons", "collar"], Vector3(0, 1.44, 0)), Vector3(0, 1.44, 0), m, 1.4)
	return p

## A present with nobody's name on it.
static func gift(root: Node3D) -> void:
	Kit.stand(root, sewn("gift", ["ribbon"]), Vector3.ZERO, ink(), 1.4)
	Kit.stand(root, sewn("gift", ["box"]), Vector3.ZERO, Kit.sewn_ink(PackedColorArray([Color(Color("d98a2b"), 0.0)]), true), 1.4)
