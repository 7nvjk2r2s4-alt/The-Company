class_name ShopLine
extends Button
## One line of the price list: a trap, and what the next one costs. Press it and drag it into a room.

var kind := ""
var price := 0
var affordable := true

func _init(k: String) -> void:
	kind = k
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for s in ["normal", "hover", "pressed", "disabled", "hover_pressed"]:
		add_theme_stylebox_override(s, StyleBoxEmpty.new())

func _process(_d: float) -> void: queue_redraw()

func _draw() -> void:
	var ink := Color(Look.INK, 1.0 if affordable else 0.38)
	var hot := is_hovered() and affordable
	if hot: draw_rect(Rect2(Vector2(2, 1), size - Vector2(4, 3)), Look.INK)
	var c := Look.PAPER_LIGHT if hot else ink
	Look.tool_icon(self, kind, Vector2(24, size.y * 0.5), 26, c)
	Look.text(self, Look.head, Vector2(48, size.y * 0.5 + 6), Defs.TOOLS[kind].name, 16, c)
	var words := str(price)
	Look.text(self, Look.number, Vector2(size.x - 14, size.y * 0.5 + 6), words, 18, c, 2)
	var from := 54.0 + Look.wide(Look.head, Defs.TOOLS[kind].name, 16)
	var to := size.x - 40.0 - Look.wide(Look.number, words, 18)
	var x := from
	while x < to:                                  # leader dots, like a menu
		draw_circle(Vector2(x, size.y * 0.5 + 5), 1.1, Color(c, 0.6), true, -1.0, true)
		x += 7.0
	Look.coin(self, Vector2(to + 13, size.y * 0.5), 7)
