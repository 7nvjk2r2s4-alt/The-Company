class_name ToolCard
extends Button
## One line in the shop: a tool, and what the next one costs.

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
	var col: Color = Look.TOOL_COLOR[kind]
	var dim := 1.0 if affordable else 0.35
	draw_rect(Rect2(Vector2.ZERO, size), Look.WALL_LIT if is_hovered() and affordable else Look.WALL)
	draw_rect(Rect2(0, 0, 3, size.y), Color(col, dim))
	Look.tool_icon(self, kind, Vector2(26, 20), 27, Color(col, dim))
	Look.text(self, Look.head, Vector2(50, 27), Defs.TOOLS[kind].name, 19, Color(Look.TEXT, dim))
	var words := str(price)
	Look.text(self, Look.mono, Vector2(size.x - 12, 27), words, 17, Look.GOLD if affordable else Look.ALERT, 2)
	Look.coin(self, Vector2(size.x - 24 - Look.mono.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x, 21), 7)
