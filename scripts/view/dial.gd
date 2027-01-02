class_name Dial
extends Control
## A volume: ten printed bars. Click or drag along them.

signal turned(value: float)

var word := ""
var value := 1.0

func _init(label: String, start: float) -> void:
	word = label
	value = start
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.device != Pad.MADE_UP or e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
		turn_to(ceilf((e.position.x - size.x + 214.0) / 21.0) / 10.0)

func turn_to(v: float) -> void:
	v = clampf(snappedf(v, 0.1), 0.0, 1.0)
	if is_equal_approx(v, value): return
	value = v
	turned.emit(v)
	queue_redraw()

func _draw() -> void:
	Look.text(self, Look.head, Vector2(0, size.y * 0.5 + 10), word, 23, Look.PAPER_LIGHT)
	for i in 10:
		var r := Rect2(size.x - 210 + i * 21, size.y * 0.5 - 12, 14, 24)
		if i < roundi(value * 10): draw_rect(r, Look.PAPER_LIGHT)
		draw_rect(r, Look.PAPER_LIGHT, false, 1.5)
