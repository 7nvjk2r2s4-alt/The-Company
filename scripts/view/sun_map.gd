class_name SunMap
extends Node3D
## Where the sun gets to. The engine's own shadows draw everything again for the sun's camera and then again to add its
## light, every frame, and that was most of what the game cost. Here the building's shadow is drawn once, when the
## floor opens, and only the things that move are drawn again. The shaders read both (see sun.gdshaderinc).

const TOWARDS := Vector3(-4.2, 8.0, 5.4)      # as in sun.gdshaderinc and note_paper.gdshader
const SEEN := 1                   # the layers: what we see,
const STILL := 2                  # what stands still in the sun,
const MOVING := 4                 # and what doesn't
const FAR := 64.0

var _still := _map(2048, STILL, 27.0)
var _moving := _map(1024, MOVING, 27.0)

func _ready() -> void:
	for m in [_still, _moving]: add_child(m)
	look(Vector3.ZERO, 27.0)
	_still.render_target_update_mode = SubViewport.UPDATE_ONCE
	_show_to(_still, "sun_still")
	_show_to(_moving, "sun_moving")

## The map of what moves only has to reach as far as the camera does.
func look(at: Vector3, wide: float) -> void:
	_aim(_moving, at, wide, "sun_moving_at")
	if _still.get_child_count() > 0 and not has_meta("set"):
		set_meta("set", true)
		_aim(_still, Vector3.ZERO, 27.0, "sun_still_at")

func _map(fine: int, layer: int, wide: float) -> SubViewport:
	var m := SubViewport.new()
	m.size = Vector2i(fine, fine)
	m.msaa_3d = Viewport.MSAA_DISABLED
	m.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	m.positional_shadow_atlas_size = 0
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = wide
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

func _aim(m: SubViewport, at: Vector3, wide: float, place: String) -> void:
	var cam: Camera3D = m.get_child(0)
	var turn := Basis.looking_at(-TOWARDS)
	# It only ever moves by whole squares of the map, or the edges of the shadows would crawl.
	var square := wide / m.size.x
	var on: Vector3 = (turn.inverse() * at).snapped(Vector3.ONE * square)
	cam.size = wide
	cam.global_transform = Transform3D(turn, turn * on + TOWARDS.normalized() * 30.0)
	# From a place in the building to how far across the map it is, how far down it, and how deep.
	var flat := Transform3D(Basis.from_scale(Vector3(1.0 / wide, -1.0 / wide, -1.0 / FAR)), Vector3(0.5, 0.5, 0.0))
	RenderingServer.global_shader_parameter_set(place, flat * cam.global_transform.affine_inverse())

func _show_to(m: SubViewport, map: String) -> void: RenderingServer.global_shader_parameter_set(map, m.get_texture())
