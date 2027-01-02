class_name SunMap
extends Node3D
## Where the sun gets to. The engine's own shadows draw everything again for the sun's camera and then again to add its
## light, every frame, and that was most of what the game cost. Here the building's shadow is drawn once, when the
## floor opens, and only the things that move are drawn again. The shaders read both (see sun.gdshaderinc).
##
## There are two maps of what moves, and they take turns: a browser won't draw on a map that's being read. So a shadow
## is always one frame old.

const TOWARDS := Vector3(-4.2, 8.0, 5.4)      # as in sun.gdshaderinc and note_paper.gdshader
const SEEN := 1                   # the layers: what we see,
const STILL := 2                  # what stands still in the sun,
const MOVING := 4                 # and what doesn't
const FAR := 64.0
const WIDE := 27.0                # metres across a map: the whole building

static var _nothing: ImageTexture      # a map with nothing in the way
var _still := _map(2048, STILL)
var _moving: Array[SubViewport] = [_map(1024, MOVING), _map(1024, MOVING)]
var _frames := 0

func _ready() -> void:
	if _nothing == null:
		var bare := Image.create(2, 2, false, Image.FORMAT_RGBA8)
		bare.fill(Color.WHITE)
		_nothing = ImageTexture.create_from_image(bare)
	for map in ["sun_still", "sun_moving"]: RenderingServer.global_shader_parameter_set(map, _nothing)
	for m in _moving + [_still]:
		add_child(m)
		var cam: Camera3D = m.get_child(0)
		cam.global_transform = Transform3D(Basis.looking_at(-TOWARDS), TOWARDS.normalized() * 30.0)
	# From a place in the building to how far across the map it is, how far down it, and how deep.
	var flat := Transform3D(Basis.from_scale(Vector3(1.0 / WIDE, -1.0 / WIDE, -1.0 / FAR)), Vector3(0.5, 0.5, 0.0))
	RenderingServer.global_shader_parameter_set("sun_at", flat * (_still.get_child(0) as Camera3D).global_transform.affine_inverse())

func _process(_delta: float) -> void:
	if get_viewport().disable_3d: return
	_frames += 1
	if _frames == 1: _still.render_target_update_mode = SubViewport.UPDATE_ONCE
	if _frames == 2: RenderingServer.global_shader_parameter_set("sun_still", _still.get_texture())
	if _frames > 1: RenderingServer.global_shader_parameter_set("sun_moving", _moving[_frames % 2].get_texture())
	_moving[(_frames + 1) % 2].render_target_update_mode = SubViewport.UPDATE_ONCE

func _map(fine: int, layer: int) -> SubViewport:
	var m := SubViewport.new()
	m.size = Vector2i(fine, fine)
	m.msaa_3d = Viewport.MSAA_DISABLED
	m.render_target_update_mode = SubViewport.UPDATE_DISABLED
	m.positional_shadow_atlas_size = 0
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = WIDE
	cam.near = 0.1
	cam.far = FAR
	cam.cull_mask = layer
	var blank := Environment.new()
	blank.background_mode = Environment.BG_COLOR
	blank.background_color = Color.WHITE
	blank.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	cam.environment = blank
	m.add_child(cam)
	return m
