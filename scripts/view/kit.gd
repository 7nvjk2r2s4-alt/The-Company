class_name Kit
extends RefCounted
## Materials and small helpers for building 3D things out of simple shapes.
##
## There are three ways to print something, and each one means something:
##   print_pale    the building. Thin lines in the floor's own color.
##   print_heavy   anything that takes money. Near-black, with an outline.
##   paint         the person, their things, and the money. The only solid color in the world.

const INK_SHADER := preload("res://shaders/ink.gdshader")
const LINE_SHADER := preload("res://shaders/outline.gdshader")
enum { ROUND, BOX, UPRIGHT }

static var _pale := {}
static var _outlines := {}

static func print_pale(color: Color, tone := 0.42, paper := Look.PAPER) -> ShaderMaterial:
	var key := [color, tone, paper]
	if _pale.has(key): return _pale[key]
	var m := _ink(paper, paper.lerp(color, tone), 0.8, 6.0)
	m.set_shader_parameter("world_lines", true)
	_pale[key] = m
	return m

static func print_heavy(paper := Look.PAPER_LIGHT, ink := Look.INK, hidden := Color.BLACK, weight := 1.05) -> ShaderMaterial:
	var m := _ink(paper, ink, weight, 4.6)
	m.set_shader_parameter("hidden", hidden)
	m.set_meta("line", hidden)
	return m

## The same ink laid on so thick that only the highlights are paper: hats, handles, iron.
static func print_dark(hidden := Color.BLACK) -> ShaderMaterial:
	var m := _ink(Look.PAPER_LIGHT, Look.INK, 1.7, 4.2)
	m.set_shader_parameter("deep", 1.0)
	m.set_shader_parameter("hidden", hidden)
	m.set_meta("line", hidden)
	return m

static func paint(color: Color) -> ShaderMaterial:
	var m := _ink(color, Look.INK, 1.0, 4.0)
	m.set_shader_parameter("solid", 1.0)
	m.set_meta("line", Color.BLACK)
	return m

static func _ink(paper: Color, ink: Color, weight: float, spacing: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = INK_SHADER
	m.set_shader_parameter("paper", paper)
	m.set_shader_parameter("ink", ink)
	m.set_shader_parameter("weight", weight)
	m.set_shader_parameter("spacing", spacing)
	return m

## Flat color with no light on it: beams, floor marks, zones.
static func flat(color: Color, alpha := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(color, alpha)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if alpha < 1.0: m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m

## A sheet over the whole picture that draws a fine line round everything. Goes on the camera.
static func edges(ink: Color, strength := 0.8) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	var sheet := QuadMesh.new()
	sheet.size = Vector2(2, 2)
	n.mesh = sheet
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/edges.gdshader")
	m.set_shader_parameter("ink", ink)
	m.set_shader_parameter("strength", strength)
	m.render_priority = -100
	n.material_override = m
	n.position.z = -5.0
	n.extra_cull_margin = 1000.0
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n

static func outline(form: int, hidden := Color.BLACK, width := 1.6) -> ShaderMaterial:
	var key := [form, hidden, width]
	if not _outlines.has(key):
		var m := ShaderMaterial.new()
		m.shader = LINE_SHADER
		m.set_shader_parameter("form", form)
		m.set_shader_parameter("hidden", hidden)
		m.set_shader_parameter("width", width)
		_outlines[key] = m
	return _outlines[key]

## The Courier's own outline: black, then a rim of bare paper round that, and they show through whatever is
## in front of them. Nobody else gets this.
static func his_outline() -> ShaderMaterial:
	if _outlines.has("his"): return _outlines.his
	var line := outline(ROUND, Color.BLACK, 1.3).duplicate() as ShaderMaterial
	var rim := line.duplicate() as ShaderMaterial
	rim.set_shader_parameter("ink", Look.PAPER_LIGHT)
	rim.set_shader_parameter("width", 3.6)
	line.set_shader_parameter("push", 0.05)
	rim.set_shader_parameter("push", 0.42)
	var through := ShaderMaterial.new()
	through.shader = preload("res://shaders/overprint.gdshader")
	line.next_pass = rim
	rim.next_pass = through
	_outlines["his"] = line
	return line

static func add(parent: Node, mesh: Mesh, pos: Vector3, material: Material, form := ROUND) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.position = pos
	n.material_override = material
	if material is ShaderMaterial:
		if material.has_meta("line"):
			n.material_override = material
			n.material_overlay = outline(form, material.get_meta("line"))
	else: n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(n)
	return n

static func box(parent: Node, size: Vector3, pos: Vector3, material: Material) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = size
	return add(parent, m, pos, material, BOX)

static func cyl(parent: Node, r: float, h: float, pos: Vector3, material: Material, top := -1.0) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.bottom_radius = r
	m.top_radius = r if top < 0.0 else top
	m.height = h
	m.radial_segments = 28
	m.rings = 1
	return add(parent, m, pos, material, UPRIGHT)

static func ball(parent: Node, r: float, pos: Vector3, material: Material) -> MeshInstance3D:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = 28
	m.rings = 14
	return add(parent, m, pos, material)

static func pill(parent: Node, r: float, h: float, pos: Vector3, material: Material) -> MeshInstance3D:
	var m := CapsuleMesh.new()
	m.radius = r
	m.height = h
	m.radial_segments = 18
	return add(parent, m, pos, material)

static func ring(parent: Node, r: float, thick: float, pos: Vector3, material: Material) -> MeshInstance3D:
	var m := TorusMesh.new()
	m.inner_radius = r - thick
	m.outer_radius = r + thick
	m.rings = 48
	m.ring_segments = 8
	return add(parent, m, pos, material)

static func words(parent: Node, s: String, height: float, pos: Vector3, color: Color, font: Font = Look.head) -> Label3D:
	var l := Label3D.new()
	l.text = s
	l.font = font
	l.font_size = 96
	l.outline_size = 0
	l.pixel_size = height / 96.0
	l.modulate = color
	l.position = pos
	l.double_sided = false
	parent.add_child(l)
	return l

static func many(parent: Node, mesh: Mesh, count: int, material: ShaderMaterial) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = count
	mm.visible_instance_count = 0
	material.set_shader_parameter("vertex_paint", true)
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = material
	parent.add_child(n)
	return n

static func coin_mesh(r: float, h: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.bottom_radius = r
	m.top_radius = r
	m.height = h
	m.radial_segments = 14
	m.rings = 0
	return m

## Joins everything under a node that shares a material into one mesh, so the building draws in a few calls.
static func merge(root: Node3D) -> void:
	var tools := {}
	var used: Array[MeshInstance3D] = []
	for n: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if not n.material_override is ShaderMaterial or n.material_override.has_meta("line"): continue
		var st: SurfaceTool = tools.get(n.material_override)
		if st == null:
			st = SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			tools[n.material_override] = st
		var to := Transform3D.IDENTITY
		var up: Node = n
		while up != root:
			to = (up as Node3D).transform * to
			up = up.get_parent()
		for s in n.mesh.get_surface_count(): st.append_from(n.mesh, s, to)
		used.append(n)
	for n in used:
		for c in n.get_children():
			if not c in used:
				c.reparent(root)
		n.queue_free()
	for m in tools:
		var whole := MeshInstance3D.new()
		whole.mesh = tools[m].commit()
		whole.material_override = m
		root.add_child(whole)

## Stretch a one-metre box so it runs from a to b.
static func beam(n: MeshInstance3D, a: Vector3, b: Vector3, thick: float) -> void:
	var d := b - a
	if d.length() < 0.01: return
	var up := Vector3.UP if absf(d.normalized().y) < 0.98 else Vector3.RIGHT
	n.global_transform = Transform3D(Basis.looking_at(d, up) * Basis.from_scale(Vector3(thick, thick, d.length())), (a + b) * 0.5)
