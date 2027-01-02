class_name Kit
extends RefCounted
## Materials and small helpers for building 3D things out of simple shapes.
##
## There are three ways to print something, and each one means something:
##   print_pale    the building. Thin lines in the floor's own color.
##   print_heavy   anything that takes money. Near-black, with an outline.
##   paint         him, his things, and the money. The only solid color in the world.

const INK_SHADER := preload("res://shaders/ink.gdshader")
const SITTER_SHADER := preload("res://shaders/ink_sitter.gdshader")      # for a portrait, which has a lamp of its own
const LINE_SHADER := preload("res://shaders/outline.gdshader")
enum { ROUND, BOX, UPRIGHT, BAKED }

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
	n.add_to_group("fine lines")
	n.visible = not Pace.plain
	return n

static func outline(form: int, hidden := Color.BLACK, width := 1.6, sewn := false, yields := false) -> ShaderMaterial:
	var key := [form, hidden, width, sewn, yields]
	if not _outlines.has(key):
		var m := ShaderMaterial.new()
		m.shader = LINE_SHADER
		m.set_shader_parameter("form", form)
		m.set_shader_parameter("hidden", hidden)
		m.set_shader_parameter("width", width)
		m.set_shader_parameter("sewn", sewn)
		m.set_shader_parameter("yields", yields)
		_outlines[key] = m
	return _outlines[key]

## The Courier's own outline: black, then a rim of bare paper round that, and they show through whatever is
## in front of them. Nobody else gets this.
static func his_outline() -> ShaderMaterial:
	_his()
	return _outlines.his

static func his_rim() -> ShaderMaterial:
	_his()
	return _outlines.rim

static func _his() -> void:
	if _outlines.has("his"): return
	var line := outline(ROUND, Color.BLACK, 1.3, true).duplicate() as ShaderMaterial
	var rim := line.duplicate() as ShaderMaterial
	rim.set_shader_parameter("ink", Look.PAPER_LIGHT)
	rim.set_shader_parameter("width", 3.6)
	line.set_shader_parameter("push", 0.05)
	rim.set_shader_parameter("push", 0.42)
	var through := ShaderMaterial.new()
	through.shader = preload("res://shaders/overprint.gdshader")
	rim.next_pass = through
	_outlines["his"] = line
	_outlines["rim"] = rim

static func add(parent: Node, mesh: Mesh, pos: Vector3, material: Material, form := ROUND) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.position = pos
	n.material_override = material
	if material is ShaderMaterial:
		if material.has_meta("line"):
			n.material_override = material
			n.material_overlay = outline(form, material.get_meta("line"))
	in_the_sun(n)
	parent.add_child(n)
	return n

## Anything printed throws a shadow. `still` if it never moves, which costs nothing after the first frame.
static func in_the_sun(n: GeometryInstance3D, still := false) -> void:
	var m := n.material_override as ShaderMaterial
	n.layers = SunMap.SEEN | (0 if m == null or m.shader != INK_SHADER else (SunMap.STILL if still else SunMap.MOVING))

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

## Changes the color of some words, once. In a blackout it's the press that says what color they are (see Press._sign_painter).
static func ink_words(l: Label3D, color: Color) -> void:
	if l.get_meta("ink", Color.BLACK) == color: return
	l.set_meta("ink", color)
	l.modulate = color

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
	in_the_sun(n)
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

# --- Joining things up ----------------------------------------------------------
# Every separate piece costs a draw for its paper, one for its outline, one for the sun and one for its
# shadow. So anything that moves as one is sewn into one mesh, and the thread carries what each piece was
# made of: ink.gdshader reads it back when `sewn` is on.

const SEWN_FORMAT := Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT | Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT
const RIGGED_FORMAT := SEWN_FORMAT | Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT | Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM3_SHIFT

## Sews pieces into one mesh. Each piece is {mesh, at: Transform3D, coat: which color, and optionally
## weight, deep, lift, line (how thick its outline is, 0 to 1), form, bone}. `rough` is how far, in metres,
## a surface may stray from its model: nobody can see half a millimetre from up here.
static func sew(pieces: Array, rigged := false, rough := 0.006) -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var ink := PackedFloat32Array()
	var out := PackedFloat32Array()
	var rest := PackedFloat32Array()
	var rest_n := PackedFloat32Array()
	var bones := PackedInt32Array()
	var pull := PackedFloat32Array()
	var tris := PackedInt32Array()
	for p in pieces:
		var to: Transform3D = p.at
		var turn := to.basis.orthonormalized()
		var form: int = p.get("form", ROUND)
		var own := [p.get("weight", 1.0), p.get("deep", 0.0), p.get("lift", 0.0), p.get("line", 1.0)]
		var coat := float(p.get("coat", 0))
		for s in (p.mesh as Mesh).get_surface_count():
			var a: Array = p.mesh.surface_get_arrays(s)
			var pts: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var ns: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
			var shades: Variant = a[Mesh.ARRAY_COLOR]
			var uvs: Variant = a[Mesh.ARRAY_TEX_UV]
			# Only the corners this version of it uses. The rest would be sent to the graphics card for nothing.
			var place := PackedInt32Array()
			place.resize(pts.size())
			place.fill(-1)
			for i in _corners(p.mesh, s, a[Mesh.ARRAY_INDEX], rough):
				if place[i] >= 0:
					tris.append(place[i])
					continue
				place[i] = v.size()
				tris.append(place[i])
				v.append(to * pts[i])
				n.append(turn * ns[i])
				c.append(shades[i] if shades != null else Color.WHITE)
				uv.append(uvs[i] if uvs != null else Vector2.ZERO)
				var d := ns[i]
				if form == BOX: d = pts[i].sign()
				elif form == UPRIGHT:
					var flat := Vector2(pts[i].x, pts[i].z + 0.00001).normalized()
					d = Vector3(flat.x, signf(pts[i].y), flat.y)
				d = turn * d
				ink.append_array(own)
				out.append_array([d.x, d.y, d.z, coat])
				if rigged:
					rest.append_array([pts[i].x, pts[i].y, pts[i].z])
					rest_n.append_array([ns[i].x, ns[i].y, ns[i].z])
					bones.append_array([p.bone, 0, 0, 0])
					pull.append_array([1.0, 0.0, 0.0, 0.0])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = n
	arrays[Mesh.ARRAY_COLOR] = c
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_CUSTOM0] = ink
	arrays[Mesh.ARRAY_CUSTOM1] = out
	arrays[Mesh.ARRAY_INDEX] = tris
	if rigged:
		arrays[Mesh.ARRAY_CUSTOM2] = rest
		arrays[Mesh.ARRAY_CUSTOM3] = rest_n
		arrays[Mesh.ARRAY_BONES] = bones
		arrays[Mesh.ARRAY_WEIGHTS] = pull
	var whole := ArrayMesh.new()
	whole.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, RIGGED_FORMAT if rigged else SEWN_FORMAT)
	return whole

## The roughest version of a surface that still looks the same. Blender's models come with a few.
static func _corners(mesh: Mesh, s: int, full: PackedInt32Array, rough: float) -> PackedInt32Array:
	if not mesh is ArrayMesh: return full
	var info := RenderingServer.mesh_get_surface(mesh.get_rid(), s)
	var best := PackedByteArray()
	for l in info.get("lods", []): if l.edge_length <= rough: best = l.index_data
	if best.is_empty() or info.vertex_count > 65535: return full
	var out := PackedInt32Array()
	@warning_ignore("integer_division")
	for i in best.size() / 2: out.append(best.decode_u16(i * 2))
	return out

## The one material a sewn thing needs. `coats` are the colors its pieces are printed on or painted in.
static func sewn_ink(coats: PackedColorArray, solid := false, hidden := Color("6a50e0")) -> ShaderMaterial:
	var m := _ink(coats[0], Look.INK, 1.0, 4.4)
	m.set_shader_parameter("sewn", true)
	m.set_shader_parameter("solid", 1.0 if solid else 0.0)
	m.set_shader_parameter("hidden", hidden if not solid else Color.BLACK)
	set_coats(m, coats)
	return m

static func set_coats(m: ShaderMaterial, coats: PackedColorArray) -> void:
	var all := coats.duplicate()
	all.resize(12)
	m.set_shader_parameter("coats", all)

## The shadow of a stamp on its way down.
static func coming() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/coming.gdshader")
	return m

## A sewn mesh, standing somewhere, with its outline.
static func stand(parent: Node, mesh: Mesh, pos: Vector3, m: ShaderMaterial, width := 1.6) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = pos
	node.material_override = m
	if width > 0.0: node.material_overlay = outline(BAKED, m.get_shader_parameter("hidden"), width, true, m.get_shader_parameter("yields") == true)
	in_the_sun(node)
	parent.add_child(node)
	return node

## Takes everything under `root` that has an outline and sews it into one thing. All paint, or all engraving.
static func join(root: Node3D, width := 1.6) -> MeshInstance3D:
	var pieces := []
	var coats := PackedColorArray()
	var used: Array[MeshInstance3D] = []
	var solid := false
	for n: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		var m := n.material_override as ShaderMaterial
		if m == null or not m.has_meta("line"): continue
		var paper: Color = m.get_shader_parameter("paper")
		var coat := coats.find(paper)
		if coat < 0:
			coat = coats.size()
			coats.append(paper)
		var over := n.material_overlay as ShaderMaterial
		solid = m.get_shader_parameter("solid") == 1.0
		pieces.append({"mesh": n.mesh, "at": _down_to(n, root), "coat": coat, "weight": m.get_shader_parameter("weight"), "deep": _or0(m, "deep"), "lift": _or0(m, "lift"),
			"line": 0.0 if over == null else 1.0, "form": ROUND if over == null else over.get_shader_parameter("form")})
		used.append(n)
	for n in used: n.get_parent().remove_child(n); n.queue_free()
	if solid: for i in coats.size(): coats[i].a = 0.0      # paint, and none of it worn down to an engraving
	var node := stand(root, sew(pieces), Vector3.ZERO, sewn_ink(coats, solid), width)
	return node

static func _or0(m: ShaderMaterial, what: String) -> float:
	var x: Variant = m.get_shader_parameter(what)
	return x if x != null else 0.0

static func _down_to(n: Node3D, root: Node3D) -> Transform3D:
	var to := Transform3D.IDENTITY
	var up: Node = n
	while up != root:
		to = (up as Node3D).transform * to
		up = up.get_parent()
	return to

## The same thing many times over in one go: doors, card readers, loose paper.
static func crowd(parent: Node, mesh: Mesh, places: Array, m: Material, width := 0.0) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = places.size()
	for i in places.size(): mm.set_instance_transform(i, places[i])
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = m
	if width > 0.0: n.material_overlay = outline(BAKED, (m as ShaderMaterial).get_shader_parameter("hidden"), width, true)
	in_the_sun(n)
	parent.add_child(n)
	return n

## Joins everything under a node that shares a material into one mesh, so the building draws in a few calls.
## If it's `still`, the sides that face away go, and what's left is in order, nearest first, so what's hidden behind a wall
## is never worked out: the camera and the sun are always on the same side of this building.
static func merge(root: Node3D, still := false) -> void:
	var tools := {}
	var used: Array[MeshInstance3D] = []
	for n: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if not n.material_override is ShaderMaterial or n.material_override.has_meta("line"): continue
		var st: SurfaceTool = tools.get(n.material_override)
		if st == null:
			st = SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			tools[n.material_override] = st
		for s in n.mesh.get_surface_count(): st.append_from(n.mesh, s, _down_to(n, root))
		used.append(n)
	for n in used:
		for c in n.get_children():
			if not c in used:
				c.reparent(root)
		n.queue_free()
	for m in tools:
		var whole := MeshInstance3D.new()
		whole.mesh = _seen_sides(tools[m]) if still else tools[m].commit()
		whole.material_override = m
		in_the_sun(whole, still)
		root.add_child(whole)

const TOWARDS_US := Vector3(-0.5417, 0.6428, 0.5417)      # where the camera is, from anywhere in here
static func _seen_sides(st: SurfaceTool) -> ArrayMesh:
	var a := st.commit_to_arrays()
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var order: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var new_at := PackedInt32Array()
	new_at.resize(v.size())
	new_at.fill(-1)
	var keep := PackedInt32Array()
	var faces := PackedInt64Array()      # how far away it is, then which one it is
	for i in range(0, order.size(), 3):
		var away := true
		for k in 3:
			var d := n[order[i + k]]
			away = away and d.x > -0.05 and d.y < 0.05 and d.z < 0.05
		if away: continue
		var nearer := (v[order[i]] + v[order[i + 1]] + v[order[i + 2]]).dot(TOWARDS_US)
		faces.append((int((3000.0 - nearer) * 1000.0) << 24) | i)
	faces.sort()
	for f in faces: for k in 3: keep.append(order[(f & 0xffffff) + k])
	var v2 := PackedVector3Array()
	var n2 := PackedVector3Array()
	for i in keep.size():
		var old := keep[i]
		if new_at[old] < 0:
			new_at[old] = v2.size()
			v2.append(v[old])
			n2.append(n[old])
		keep[i] = new_at[old]
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = v2
	out[Mesh.ARRAY_NORMAL] = n2
	out[Mesh.ARRAY_INDEX] = keep
	var whole := ArrayMesh.new()
	whole.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
	return whole

## Stretch a one-metre box so it runs from a to b.
static func beam(n: MeshInstance3D, a: Vector3, b: Vector3, thick: float) -> void:
	var d := b - a
	if d.length() < 0.01: return
	var up := Vector3.UP if absf(d.normalized().y) < 0.98 else Vector3.RIGHT
	n.global_transform = Transform3D(Basis.looking_at(d, up) * Basis.from_scale(Vector3(thick, thick, d.length())), (a + b) * 0.5)
