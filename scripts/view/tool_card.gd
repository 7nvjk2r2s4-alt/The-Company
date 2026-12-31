class_name ToolCard
extends Button
## One tool in the tray, or one choice of new tool.

var kind := ""
var count := 0
var compact := false
var row := false      # a slim strip instead of a tall card

func _init(k: String, is_choice := false) -> void:
	kind = k
	compact = is_choice
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for s in ["normal", "hover", "pressed", "disabled", "hover_pressed"]:
		add_theme_stylebox_override(s, StyleBoxEmpty.new())

func _process(_d: float) -> void: queue_redraw()

func _draw() -> void:
	var empty := count <= 0 and not compact
	var col: Color = Look.TOOL_COLOR[kind]
	var hot := is_hovered() and not disabled and not empty
	var r := Rect2(Vector2.ZERO, size)
	draw_rect(r, Look.WALL_LIT if hot else Look.WALL)
	if row and not compact:
		var dim := 0.35 if empty else 1.0
		draw_rect(Rect2(0, 0, 3, size.y), Color(col, dim))
		Look.tool_icon(self, kind, Vector2(26, 20), 27, Color(col, dim))
		Look.text(self, Look.head, Vector2(50, 27), Defs.TOOLS[kind].name, 19, Color(Look.TEXT, dim))
		Look.text(self, Look.mono, Vector2(size.x - 12, 27), "x%d" % count, 17, Color(Look.TEXT, dim), 2)
		return
	draw_rect(Rect2(0, 0, size.x, 3), Color(col, 0.25 if empty else 1.0))
	var a := 0.35 if empty else 1.0
	var info: Dictionary = Defs.TOOLS[kind]
	if compact:
		Look.tool_icon(self, kind, Vector2(size.x * 0.5, 34), 38, col)
		Look.text(self, Look.head, Vector2(size.x * 0.5, 78), info.name, 18, Look.TEXT, 1)
		return
	Look.tool_icon(self, kind, Vector2(36, 42), 44, Color(col, a))
	Look.text(self, Look.mono, Vector2(size.x - 14, 40), "x%d" % count, 20, Color(Look.TEXT, a), 2)
	Look.text(self, Look.head, Vector2(12, 92), info.name, 20, Color(Look.TEXT, a))
	draw_multiline_string(Look.body, Vector2(12, 112), info.does, HORIZONTAL_ALIGNMENT_LEFT, size.x - 20, 15, 4, Color(Look.MUTED, a))
	Look.text(self, Look.head, Vector2(12, size.y - 10), info.tip, 15, Color(col, a))
