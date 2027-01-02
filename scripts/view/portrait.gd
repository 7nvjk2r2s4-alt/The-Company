class_name Portrait
extends Control
## The Courier's face, where the face goes on a note. The ring round it has one mark for each year
## from 22 to 70, and it fills as they are spent.

const FACE := Vector2(148, 184)

var age := 22.0                   # what the picture shows; it eases towards `years`
var years := 22.0                 # what it should show
var maybe := 0.0                  # years gone by on this visit, and the part of one he's in the middle of
var ink := Look.INK
var mood := ""
var name_of := ""                 # what the band across the bottom calls him
var _band := Control.new()
var hurt := 0.0
var bare := false: set = _set_bare       # no oval, no ring: a man, not a note
var _him := Courier3D.new()
var _port := SubViewport.new()
var _cam := Camera3D.new()
var _face := TextureRect.new()
var _t := 0.0
var _pop := 0.0
var until := Defs.END_AGE         # the age that fills the ring
const BEATS := 1.0 / 15.0         # he's drawn fifteen times a second, as in a cartoon. It costs a quarter as much, and it suits him
var _since := 1.0
var _shown := []                  # what the ring and the band say now

func _ready() -> void:
	size = FACE + Vector2(48, 48)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_port.size = Vector2i(FACE * 2.0)
	_port.own_world_3d = true
	_port.transparent_bg = true
	_port.msaa_3d = Viewport.MSAA_4X
	_port.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_port)
	var sun := DirectionalLight3D.new()
	sun.light_specular = 0.0
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 6.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL      # or he\'s drawn four more times for it
	_port.add_child(sun)
	sun.look_at_from_position(Vector3(-3, 5, 5), Vector3.ZERO)
	_him.seated = true
	_port.add_child(_him)
	_him.rotation.y = -0.45
	_cam.fov = 20.0
	_cam.near = 0.5
	_port.add_child(_cam)
	_cam.look_at_from_position(Vector3(0, 1.80, 3.9), Vector3(0, 1.62, 0))
	_face.texture = _port.get_texture()
	_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_face.size = FACE
	_face.position = (size - FACE) * 0.5
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/oval.gdshader")
	_face.material = m
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_face)
	_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_band.draw.connect(_draw_band)
	add_child(_band)

func _set_bare(yes: bool) -> void:
	bare = yes
	_him.painted = yes
	(_face.material as ShaderMaterial).set_shader_parameter("bare", yes)

## Somebody else's face, for the title note.
func as_stranger(yes: bool) -> void:
	mood = "calm" if yes else ""
	_him.set_disguise(yes)
	if yes: jump(70)

## The last portrait, and the only one he sits up straight for: dead centre, filling the oval.
func as_banknote() -> void:
	_him.upright = true
	_him.pure = true
	_him.rotation.y = -0.30
	_cam.look_at_from_position(Vector3(0, 1.86, 3.1), Vector3(0, 1.66, 0))

func as_himself() -> void:
	_him.upright = false
	_him.pure = false
	_him.rotation.y = -0.45
	_cam.look_at_from_position(Vector3(0, 1.80, 3.9), Vector3(0, 1.62, 0))

## Another year has gone by.
func pop() -> void: _pop = 1.0

func jump(to: float) -> void:
	years = to
	age = to

func _process(delta: float) -> void:
	_t += delta
	_pop = maxf(0.0, _pop - delta * 2.0)
	hurt = maxf(0.0, hurt - delta * 2.5)
	age = lerpf(age, minf(years + int(maybe), until), 1.0 - exp(-delta * 5.0))
	_since += delta
	if not is_visible_in_tree():
		_since = 1.0
		return
	_face.scale = Vector2.ONE * (1.0 + 0.06 * _pop)
	_face.pivot_offset = FACE * 0.5
	var now := [bare, size, until, int(years), int((years + maybe) * 40.0), name_of, roundi(age)]
	if now != _shown:
		_shown = now
		queue_redraw()
		_band.queue_redraw()
	if _since < BEATS: return
	_him.age = age
	_him.mood = mood
	_him.pose(null, 0, minf(_since, 0.1), _t, hurt, 0.0)
	_since = 0.0
	(_face.material as ShaderMaterial).set_shader_parameter("ink", ink)
	_port.render_target_update_mode = SubViewport.UPDATE_ONCE

func _draw() -> void:
	if bare: return
	var c := size * 0.5
	var r := FACE * 0.5
	Look.fill(self, Look.round_shape(c, r + Vector2(22, 22), 72), Look.PAPER_LIGHT)
	Look.outline(self, Look.round_shape(c, r + Vector2(22, 22), 72), Look.INK, 2.0)
	Look.outline(self, Look.round_shape(c, r + Vector2(3, 3), 72), Look.INK, 2.5)
	var span := float(until - Defs.START_AGE)
	for i in int(span):
		var a := -PI * 0.5 + TAU * (i + 0.5) / span
		var d := Vector2.from_angle(a)
		var spent := i < years - Defs.START_AGE
		var going := 0.0 if spent else clampf(years + maybe - Defs.START_AGE - i, 0.0, 1.0)
		draw_line(c + d * (r + Vector2(7, 7)), c + d * (r + Vector2(18, 18)), Look.INK if spent else Color(Look.INK, 0.28), 5.0 if spent else 1.5, true)
		if going > 0.0: draw_line(c + d * (r + Vector2(7, 7)), c + d * (r + Vector2.ONE * lerpf(7.0, 18.0, going)), Look.COURIER, 5.0, true)

## His name and age, on a ribbon across the bottom of the oval.
func _draw_band() -> void:
	if name_of == "": return
	var words := Story.UI.age % [name_of, roundi(age)]
	var w := maxf(150.0, Look.wide(Look.head, words, 20) + 34.0)
	var r := Rect2(size.x * 0.5 - w * 0.5, size.y - 34, w, 34)
	for s in [-1.0, 1.0]:
		var x: float = r.get_center().x + s * w * 0.5
		var tail := PackedVector2Array([Vector2(x - s * 16, r.position.y + 7), Vector2(x + s * 20, r.position.y + 7), Vector2(x + s * 11, r.position.y + 24), Vector2(x + s * 20, r.position.y + 41), Vector2(x - s * 16, r.position.y + 41)])
		Look.fill(_band, tail, Look.PAPER_DARK)
		Look.outline(_band, tail, Look.INK, 2.0)
	Look.slip(_band, r, Look.INK, Look.PAPER_LIGHT, 0.0)
	Look.text(_band, Look.head, Vector2(r.get_center().x, r.position.y + 24), words, 20, Look.INK, 1)
