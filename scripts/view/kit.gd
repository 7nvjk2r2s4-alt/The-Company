class_name Kit
extends RefCounted
## Small helpers for building 3D props out of simple shapes.

static func mat(color: Color, glow := 0.0, alpha := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(color, alpha)
	m.roughness = 0.7
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow
	if alpha < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

static func add(parent: Node, mesh: Mesh, pos: Vector3, material: Material) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.position = pos
	n.material_override = material
	if material is StandardMaterial3D and material.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(n)
	return n

static func box(parent: Node, size: Vector3, pos: Vector3, material: Material) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = size
	return add(parent, m, pos, material)

static func cyl(parent: Node, r: float, h: float, pos: Vector3, material: Material, top := -1.0) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.bottom_radius = r
	m.top_radius = r if top < 0.0 else top
	m.height = h
	m.radial_segments = 24
	return add(parent, m, pos, material)

static func ball(parent: Node, r: float, pos: Vector3, material: Material) -> MeshInstance3D:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = 24
	m.rings = 12
	return add(parent, m, pos, material)

static func pill(parent: Node, r: float, h: float, pos: Vector3, material: Material) -> MeshInstance3D:
	var m := CapsuleMesh.new()
	m.radius = r
	m.height = h
	m.radial_segments = 16
	return add(parent, m, pos, material)

static func ring(parent: Node, r: float, thick: float, pos: Vector3, material: Material) -> MeshInstance3D:
	var m := TorusMesh.new()
	m.inner_radius = r - thick
	m.outer_radius = r + thick
	m.rings = 48
	m.ring_segments = 6
	return add(parent, m, pos, material)

static func words(parent: Node, s: String, height: float, pos: Vector3, color: Color) -> Label3D:
	var l := Label3D.new()
	l.text = s
	l.font = Look.head
	l.font_size = 96
	l.outline_size = 0
	l.pixel_size = height / 96.0
	l.modulate = color
	l.position = pos
	l.double_sided = false
	parent.add_child(l)
	return l

static func lamp(parent: Node, color: Color, energy: float, reach: float, pos: Vector3) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = reach
	l.light_specular = 0.15
	l.position = pos
	parent.add_child(l)
	return l

static func many(parent: Node, mesh: Mesh, count: int, material: StandardMaterial3D) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = count
	mm.visible_instance_count = 0
	material.vertex_color_use_as_albedo = true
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

## Stretch a one-metre box so it runs from a to b.
static func beam(n: MeshInstance3D, a: Vector3, b: Vector3, thick: float) -> void:
	var d := b - a
	if d.length() < 0.01: return
	var up := Vector3.UP if absf(d.normalized().y) < 0.98 else Vector3.RIGHT
	n.global_transform = Transform3D(Basis.looking_at(d, up) * Basis.from_scale(Vector3(thick, thick, d.length())), (a + b) * 0.5)
