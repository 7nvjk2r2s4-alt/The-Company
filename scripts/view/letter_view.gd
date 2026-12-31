class_name LetterView
extends Control
## His post, read at his speed, with him in the picture. Dot writes by hand. Raymond types.

signal closed

const SHEET := Vector2(84, 128)  # the top left corner; it is as long as the letter is
const WIDE := 560.0
const HANDS := {"Dot": preload("res://fonts/ReenieBeanie.ttf"), "": preload("res://fonts/SpecialElite-Regular.ttf")}
const PACE := 26.0                # letters a second
const REST := 0.85                # a breath between lines

var game: Node
var alone := false                # opened from the title page, so he isn't in the picture
var _letter := {}
var _age := 22
var _t := 0.0
var _said := 0
var _done := false

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false

func open(l: Dictionary, age: int) -> void:
	_letter = l
	_age = age
	_t = -0.7
	_said = 0
	_done = false
	visible = true
	game.sound.play("letter_open")

func _process(delta: float) -> void:
	if not visible: return
	_t += delta
	var n := _shown()
	if n > _said:
		if n / 3 > _said / 3: game.sound.play("pen", -10.0)
		_said = n
	if n >= _full() and not _done:
		_done = true
		_t = 0.0
	queue_redraw()

func _full() -> int:
	var n := 0
	for l in _letter.lines: n += l.length()
	return n

## How many letters he has read. He stops for a moment at the end of each line.
func _shown() -> int:
	if _done: return _full()
	var left := maxf(0.0, _t)
	var n := 0
	for l: String in _letter.lines:
		var need := l.length() / PACE
		if left < need: return n + int(left * PACE)
		n += l.length()
		left -= need + REST
		if left < 0.0: return n
	return n

func _gui_input(e: InputEvent) -> void:
	if not (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT): return
	accept_event()
	if not _done: _done = true; _t = 0.0
	elif _t > 0.4: shut()

func _unhandled_key_input(e: InputEvent) -> void:
	if visible and e is InputEventKey and e.pressed and e.keycode in [KEY_SPACE, KEY_ENTER, KEY_ESCAPE]:
		get_viewport().set_input_as_handled()
		if _done: shut()
		else: _done = true

func shut() -> void:
	visible = false
	closed.emit()

func _draw() -> void:
	if alone: draw_rect(Rect2(0, 0, 1280, 720), Look.PAPER)
	var slide := 1.0 - pow(1.0 - clampf((_t + 0.7) * 2.2 if not _done else 1.0, 0.0, 1.0), 3.0)
	var hand: Font = HANDS.get(_letter.get("from", ""), HANDS[""])
	var own: bool = _letter.get("from", "") == "Dot"
	var size := 37 if own else 23
	var high := 78.0 + 62.0 + 96.0
	for l: String in _letter.lines: high += hand.get_multiline_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, WIDE - 88.0, size).y + 14.0
	draw_set_transform(Vector2(SHEET.x + WIDE * 0.5, SHEET.y + high * 0.5 + 640.0 * (1.0 - slide)), -0.018)
	var r := Rect2(-WIDE * 0.5, -high * 0.5, WIDE, high)
	Look.hatch(self, Look.shape_of(Rect2(r.position + Vector2(9, 11), r.size)), 0.5, Color(Look.INK, 0.7), 3.4, -0.5)
	draw_rect(r, Color("fffaf0"))
	draw_rect(r, Look.INK, false, 1.5)
	var ink := Color("2b4a8c") if own else Color("2a2622")
	var x := r.position.x + 44.0
	var y := r.position.y + 78.0
	Look.text(self, hand, Vector2(r.end.x - 40, y), _letter.date, size - 5, ink, 2)
	y += 62.0
	var left := _shown()
	for l: String in _letter.lines:
		if left <= 0: break
		var part := l.substr(0, left)
		left -= l.length()
		_lines(hand, Vector2(x, y), l, part, r.size.x - 88.0, size, ink)
		y += hand.get_multiline_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 88.0, size).y + 14.0
	if _done:
		Look.text(self, hand, Vector2(r.end.x - 44, r.end.y - 38), _letter.from.trim_suffix(" at the depot"), size + 3, ink, 2)
	draw_set_transform(Vector2.ZERO)
	if _done and _t > 0.5:
		var a := clampf((_t - 0.5) * 2.0, 0.0, 1.0)
		var mark := Story.postmark(_letter, _age) if not alone else ""
		var at := Vector2(SHEET.x + 22, SHEET.y + high + 56)
		var w := Look.wide(Look.head, mark, 20)
		if mark != "": draw_rect(Rect2(at + Vector2(-12, -26), Vector2(w + 24, 38)), Color(Look.PAPER_LIGHT, a))
		Look.text(self, Look.head, at, mark, 20, Color(Look.INK, a))

## Breaks lines where the finished text will break them, so words never jump down as they are written.
func _lines(font: Font, at: Vector2, whole: String, part: String, width: float, size: int, ink: Color) -> void:
	var y := at.y
	var used := 0
	var line := ""
	for word in whole.split(" "):
		var next := word if line == "" else line + " " + word
		if Look.wide(font, next, size) > width:
			draw_string(font, Vector2(at.x, y), part.substr(used, line.length()), HORIZONTAL_ALIGNMENT_LEFT, -1, size, ink)
			used += line.length() + 1
			y += font.get_height(size)
			line = word
		else: line = next
	draw_string(font, Vector2(at.x, y), part.substr(used), HORIZONTAL_ALIGNMENT_LEFT, -1, size, ink)
