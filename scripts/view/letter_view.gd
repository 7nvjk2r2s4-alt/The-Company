class_name LetterView
extends Control
## His post, read at his speed, with him in the picture. Dot writes by hand. Raymond types.

signal closed

const SHEET := Vector2(84, 128)  # the top left corner; it is as long as the letter is
const WIDE := 600.0
const HANDS := {"Dot": preload("res://fonts/ReenieBeanie.ttf"), "Lyle": preload("res://fonts/CedarvilleCursive.ttf"), "": preload("res://fonts/SpecialElite-Regular.ttf")}
const PACE := 32.0                # letters a second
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
	add_to_group("pad")

func pad_spots() -> Array[Rect2]: return []
func pad_hints() -> Array: return [["A", Story.UI.pad_on]] + ([["B", Story.UI.back]] if alone else [])

func open(l: Dictionary, age: int) -> void:
	_letter = l
	_age = age
	_t = -0.7
	_said = 0
	_done = false
	visible = true
	game.sound.play("letter_open")

func _process(delta: float) -> void:
	if not visible or game.front.visible or game.away: return
	_t += minf(delta, 0.05)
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
	hurry()

func _unhandled_key_input(e: InputEvent) -> void:
	if visible and not game.front.visible and e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_SPACE, KEY_ENTER]:
		get_viewport().set_input_as_handled()
		hurry()

## The first time, he reads the rest at once. After that you put it down.
func hurry() -> void:
	if _done:
		if _t > 0.4: shut()
	elif _t > -0.3:                  # not the second half of a double click on the last page
		_done = true
		_t = 0.0

func shut() -> void:
	visible = false
	closed.emit()

func _draw() -> void:
	if alone:
		draw_rect(Rect2(0, 0, 1280, 720), Look.dark(0))
		Deco.stars(self, Rect2(60, 50, 1160, 400), 90, Color(Look.pale(0), 0.55))
		Deco.skyline(self, Rect2(36, 434, 1208, 250), 0, Vector2(40, 700), 0.2)
		Deco.frame(self, Rect2(20, 20, 1240, 680), Look.pale(0))
	var slide := 1.0 - pow(1.0 - clampf((_t + 0.7) * 2.2 if not _done else 1.0, 0.0, 1.0), 3.0)
	var hand: Font = HANDS.get(_letter.get("from", ""), HANDS[""])
	var own: bool = _letter.get("from", "") == "Dot"
	var yours: bool = _letter.get("from", "") == "Lyle"      # this one is to you
	var size := 37 if own else (27 if yours else 23)
	var high := 78.0 + (62.0 if not yours else 10.0) + 96.0
	for l: String in _letter.lines: high += hand.get_multiline_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, WIDE - 88.0, size).y + 14.0
	var top := clampf(640.0 - high, 14.0, SHEET.y)      # a long one starts higher up, so there's room for the line under it
	draw_set_transform(Vector2(SHEET.x + WIDE * 0.5, top + high * 0.5 + 640.0 * (1.0 - slide)), -0.018)
	var r := Rect2(-WIDE * 0.5, -high * 0.5, WIDE, high)
	Look.hatch(self, Look.shape_of(Rect2(r.position + Vector2(9, 11), r.size)), 0.5, Color(Look.INK, 0.7), 3.4, -0.5)
	if yours: _receipt_back(r)
	else:
		draw_rect(r, Color("fffaf0") if own else Color("efe9d4"))
		draw_rect(r, Look.INK, false, 1.5)
	if own: _folded(r)
	elif yours: pass
	else: _form(r)
	var ink := Color("2b4a8c") if own else (Look.COURIER.darkened(0.12) if yours else Color("2a2622"))
	var x := r.position.x + 44.0
	var y := r.position.y + 78.0
	if not yours: Look.text(self, hand, Vector2(r.end.x - 40, y), _letter.date, size - 5, ink, 2)
	y += 62.0 if not yours else 10.0
	var left := _shown()
	for l: String in _letter.lines:
		if left <= 0: break
		var part := l.substr(0, left)
		left -= l.length()
		_lines(hand, Vector2(x, y), l, part, r.size.x - 88.0, size, ink)
		y += hand.get_multiline_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 88.0, size).y + 14.0
	if _done:
		Look.text(self, hand, Vector2(r.end.x - 44, r.end.y - 38), _letter.from, size + 3, ink, 2)
	draw_set_transform(Vector2.ZERO)
	if _done and _t > 0.5:
		var a := clampf((_t - 0.5) * 2.0, 0.0, 1.0)
		var mark := Story.postmark(_letter, _age)
		var at := Vector2(SHEET.x + 22, top + high + 48)
		var w := Look.wide(Look.head, mark, 20)
		if mark != "": draw_rect(Rect2(at + Vector2(-12, -26), Vector2(w + 24, 38)), Color(Look.PAPER_LIGHT, a))
		Look.text(self, Look.head, at, mark, 20, Color(Look.INK, a))

## Dot's paper: folded in four to fit an envelope, and somebody has stood a mug on it.
func _folded(r: Rect2) -> void:
	var c := r.get_center()
	for i in 5:
		var soft := Color(0.45, 0.38, 0.28, 0.055 * (5 - i) / 5.0 * 2.0)
		draw_line(Vector2(c.x + i * 1.6, r.position.y), Vector2(c.x + i * 1.6, r.end.y), soft, 1.6)
		draw_line(Vector2(r.position.x, c.y + i * 1.6), Vector2(r.end.x, c.y + i * 1.6), soft, 1.6)
	draw_line(Vector2(c.x - 1, r.position.y), Vector2(c.x - 1, r.end.y), Color(1, 1, 1, 0.9), 1.5)
	draw_line(Vector2(r.position.x, c.y - 1), Vector2(r.end.x, c.y - 1), Color(1, 1, 1, 0.9), 1.5)
	var cup := Vector2(r.position.x + 92, r.end.y - 50)
	for i in 3: draw_arc(cup, 40.0 + i * 1.7, 0.4 + i * 0.5, 5.6 - i * 0.7, 48, Color(0.55, 0.36, 0.18, 0.20), 2.0 + i * 0.6, true)

## The back of one of your own receipts. The printing on the front shows through, backwards.
func _receipt_back(r: Rect2) -> void:
	var edge := PackedVector2Array()
	var n := int(r.size.x / 10.0)
	for i in n + 1: edge.append(Vector2(r.position.x + r.size.x * i / n, r.position.y + (7.0 if i % 2 else 0.0)))
	for i in range(n, -1, -1): edge.append(Vector2(r.position.x + r.size.x * i / n, r.end.y - (7.0 if i % 2 else 0.0)))
	draw_colored_polygon(edge, Look.PAPER_LIGHT)
	Look.outline(self, edge, Look.INK, 1.5)
	for i in 6:
		var y := r.position.y + 60.0 + i * (r.size.y - 110.0) / 5.0
		for k in 5: draw_rect(Rect2(r.end.x - 60 - k * 23 - (i * 7) % 11, y - 8, 14, 9), Color(Look.INK, 0.05))
		draw_rect(Rect2(r.position.x + 44, y - 8, 34, 9), Color(Look.INK, 0.05))

## The depot only has one kind of paper. It is a form, and he types across it.
func _form(r: Rect2) -> void:
	var rule := Color(Look.INK, 0.55)
	draw_rect(Rect2(r.position + Vector2(30, 22), Vector2(r.size.x - 60, 34)), rule, false, 1.2)
	Look.text(self, Look.number, r.position + Vector2(42, 45), "DEPOT", 17, Look.INK)
	Look.text(self, Look.body, r.position + Vector2(116, 45), "Reason for writing", 13, rule)
	draw_line(r.position + Vector2(250, 48), Vector2(r.end.x - 150, r.position.y + 48), rule, 1.0)
	for y in range(int(r.position.y) + 150, int(r.end.y) - 20, 26): draw_line(Vector2(r.position.x + 30, y), Vector2(r.end.x - 30, y), Color(rule, 0.16), 1.0)
	for i in 2: draw_circle(Vector2(r.position.x + 14, r.position.y + r.size.y * (0.25 + 0.5 * i)), 7.0, Look.PAPER_DARK, true, -1.0, true)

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
