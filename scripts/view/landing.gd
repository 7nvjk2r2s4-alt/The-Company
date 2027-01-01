class_name Landing
extends Control
## The top of the stairs. There's no lift, but there is a sign, and you decide which arm of it he believes.
## Two departments, one arm each. The stairs and the post are in OverheadView; the arms are drawn here.

signal sent(dept: int)

const ARM := Vector2(438, 112)
const POINT := 46.0               # how much of the arm is arrowhead

var game: Node
var _arms: Array[Button] = []
var _t := 0.0
var _gone := -1.0                 # seconds since you chose
var _pick := -1

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	add_to_group("pad")
	for i in 2:
		var b := Arm.new()
		b.left = i == 0
		b.size = ARM
		b.pivot_offset = Vector2(ARM.x - 34 if i == 0 else 34.0, ARM.y * 0.5)
		b.pressed.connect(func(): choose(i))
		add_child(b)
		_arms.append(b)

func open(depts: Array) -> void:
	for i in 2:
		_arms[i].dept = depts[i]
		_arms[i].disabled = false
	_t = 0.0
	_gone = -1.0
	_pick = -1
	visible = true
	_place(0.0)
	queue_redraw()

func ready_to_choose() -> bool: return visible and _pick < 0 and _t > 1.0

func pad_spots() -> Array[Rect2]: return Pad.buttons(self) if ready_to_choose() else ([] as Array[Rect2])

func choose(i: int) -> void:
	if not ready_to_choose(): return
	_pick = i
	_gone = 0.0
	for b in _arms: b.disabled = true
	game.sound.play("click")
	game.sound.play("sign")
	game.view.climb(i)

func _process(delta: float) -> void:
	if not visible: return
	var dt := minf(delta, 0.05)
	if game.front.visible or game.away: return
	_t += dt
	if _gone >= 0.0:
		_gone += dt
		if _gone > 1.5:
			visible = false
			sent.emit(_arms[_pick].dept)
			return
	_place(dt)

func _draw() -> void:
	var ink := Look.pale(game.view.floor_no)
	draw_rect(Rect2(7, 7, 1266, 706), Color(ink, 0.8), false, 2.0)
	draw_rect(Rect2(12, 12, 1256, 696), Color(ink, 0.4), false, 1.0)

## Each arm hangs from its bolt on the post. They drop into place, and the one you don't pick lets go.
func _place(_dt: float) -> void:
	for i in 2:
		var b := _arms[i]
		var bolt: Vector2 = game.view.on_screen(game.view.post_top() - Vector3(0, 0.75 + i * 1.12, 0))
		b.position = bolt - b.pivot_offset
		var side := -1.0 if i == 0 else 1.0
		var k := clampf((_t - 0.35 - i * 0.18) * 1.5, 0.0, 1.0)
		var swing := (1.0 - k) * (1.0 - k) * cos(k * 9.0) * 1.3 + 0.02
		if _gone >= 0.0: swing = lerpf(0.02, -0.07, minf(1.0, _gone * 5.0)) if i == _pick else 0.02 + 1.25 * (1.0 - exp(-_gone * 5.0) * cos(_gone * 11.0))
		else: swing -= 0.04 * b._up
		b.rotation = swing * side
		b.modulate.a = clampf((_t - 0.3) * 5.0, 0.0, 1.0)

## One arm of the sign: a painted board with a point on the end.
class Arm extends Ticket:
	var left := true
	var dept := 0

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var shape := PackedVector2Array([Vector2(POINT, 0), Vector2(w, 0), Vector2(w, h), Vector2(POINT, h), Vector2(0, h * 0.5)]) if left else PackedVector2Array([Vector2(0, 0), Vector2(w - POINT, 0), Vector2(w, h * 0.5), Vector2(w - POINT, h), Vector2(0, h)])
		var under := PackedVector2Array()
		for p in shape: under.append(p + Vector2(8, 10 + 3.0 * _up))
		Look.hatch(self, under, 0.5, Color(Look.INK, 0.75), 3.2, -0.5)
		draw_colored_polygon(shape, Look.PAPER_LIGHT)
		for i in 3: draw_line(Vector2(POINT, h * (0.25 + 0.25 * i)), Vector2(w - POINT, h * (0.25 + 0.25 * i) + 1.5), Color(Look.PAPER_DARK, 0.55), 2.0, true)      # the grain of the board
		Look.outline(self, shape, Look.INK, 3.0 + 1.0 * maxf(0.0, _up))
		var at := Vector2(w - 34 if left else 34.0, h * 0.5)
		draw_circle(at, 9.0, Look.INK, true, -1.0, true)
		draw_circle(at - Vector2(1.5, 1.5), 5.0, Look.FADED, true, -1.0, true)
		draw_line(at - Vector2(4, 2), at + Vector2(4, 2), Look.INK, 2.0, true)
		var info: Dictionary = Defs.DEPTS[dept]
		var x := POINT + 12.0 if left else 62.0
		var wide := w - POINT - 74.0
		Look.text(self, Look.number, Vector2(x, 42), info.name, 29, Look.INK)
		Look.block(self, Look.body, Vector2(x, 67), info.rule_text, wide, 16, Look.INK)
