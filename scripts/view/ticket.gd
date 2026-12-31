class_name Ticket
extends Button
## Every button in the game: a printed slip you press. It lifts under the mouse and drops when pushed.

var big := ""                     # the word you read first
var line := ""                    # one short line under it
var note := ""                    # smaller print under that
var size_big := 26
var heavy := false                # printed solid black, for the thing you came to press
var pinned_color := Color.TRANSPARENT      # a stripe of real color, for things that are his
var flat_style := false           # just words, for menus and small controls
var on := false                   # the chosen one of a group
var middle := true
var price := 0                    # what pressing it costs you, if anything
var _up := 0.0

func _init(word := "", r := Rect2()) -> void:
	big = word
	position = r.position
	size = r.size
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for s in ["normal", "hover", "pressed", "disabled", "hover_pressed", "focus"]:
		add_theme_stylebox_override(s, StyleBoxEmpty.new())

func _process(delta: float) -> void:
	var want := 0.0 if disabled else (-0.6 if button_pressed or is_pressed() else (1.0 if is_hovered() else 0.0))
	_up = lerpf(_up, want, 1.0 - exp(-delta * 22.0))
	queue_redraw()

func _draw() -> void:
	var a := 0.4 if disabled else 1.0
	var ink := Color(Look.INK, a)
	if flat_style:
		var y := size.y * 0.5 + size_big * 0.34
		var x := size.x * 0.5 if middle else 0.0
		Look.text(self, Look.head, Vector2(x + (4.0 * _up if not middle else 0.0), y), big, size_big, ink, 1 if middle else 0)
		var w := Look.wide(Look.head, big, size_big)
		var left := x - (w * 0.5 if middle else 0.0)
		if on: draw_rect(Rect2(left, y + 6, w, 3), Look.INK)
		elif _up > 0.05: draw_rect(Rect2(left + 4.0 * _up, y + 6, w * clampf(_up, 0.0, 1.0), 2), Look.INK)
		if note != "": Look.text(self, Look.body, Vector2(size.x, y), note, 17, Color(Look.FADED, a), 2)
		return
	var r := Rect2(Vector2(0, -3.0 * _up), size)
	Look.slip(self, r, ink, Look.INK if heavy else Look.PAPER_LIGHT, 5.0 + 3.0 * _up)
	if heavy: draw_rect(r.grow(-4.0), Color(Look.PAPER, 0.6), false, 1.0)
	var word := Color(Look.PAPER_LIGHT, a) if heavy else ink
	if pinned_color.a > 0.0:
		for i in 12: draw_rect(Rect2(r.position + Vector2(6 + i * (r.size.x - 12) / 12.0, 6), Vector2((r.size.x - 12) / 12.0 - 4.0, 6)), pinned_color if i % 2 else Color("35506b"))
	var cx := r.position.x + r.size.x * 0.5
	if line == "":
		Look.text(self, Look.head, Vector2(cx, r.position.y + r.size.y * 0.5 + size_big * 0.34), big, size_big, word, 1)
		return
	var tag := Look.wide(Look.number, str(price), 18) + 32.0 if price > 0 else 0.0
	Look.text(self, Look.number, Vector2(cx - tag * 0.5, r.position.y + 14 + size_big), big, size_big, word, 1)
	var y2 := Look.block(self, Look.body, Vector2(r.position.x + 10, r.position.y + 36 + size_big), line, r.size.x - 20, 14, word, true)
	if price > 0:
		var w := Look.wide(Look.number, str(price), 18)
		Look.text(self, Look.number, Vector2(r.end.x - 13, r.position.y + 36), str(price), 18, word, 2)
		Look.coin(self, Vector2(r.end.x - w - 23, r.position.y + 30), 7)
	if note != "": Look.block(self, Look.head, Vector2(r.position.x + 10, y2 + 4), note, r.size.x - 20, 13, word, true)
