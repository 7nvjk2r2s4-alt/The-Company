class_name Pigeonhole
extends Ticket
## One hole of the sorting rack in the post room. Dark if nothing ever got to him, and nobody says so.
## If something did, it's standing in there: airmail from Dot, plain brown from Raymond.

var letter := {}
var got := false
var _lean := 0.0

func _init(l := {}, read := false, r := Rect2()) -> void:
	super("", r)
	letter = l
	got = read
	disabled = not read
	clip_contents = true
	_lean = 0.018 * ((String(l.id).hash() % 9) - 4)

func _draw() -> void:
	# the hole: lighter at the front edge, black at the back
	draw_rect(Rect2(Vector2.ZERO, size), Look.INK)
	var back := Rect2(16, 10, size.x - 32, size.y - 26)
	draw_rect(back, Color("0b1110"))
	for i in 7: draw_line(Vector2(0, size.y - 1 - i * 2.4), Vector2(size.x, size.y - 1 - i * 2.4), Color(Look.PAPER_DARK, 0.42 - i * 0.055), 1.2)
	for c in [[Vector2.ZERO, back.position], [Vector2(size.x, 0), Vector2(back.end.x, back.position.y)], [Vector2(0, size.y), Vector2(back.position.x, back.end.y)], [size, back.end]]: draw_line(c[0], c[1], Color(Look.PAPER_DARK, 0.30), 1.0, true)
	if not got: return
	var typed: bool = letter.from != "Dot"
	var ink := Color("2a2622") if typed else Color("2b4a8c")
	var hand: Font = LetterView.HANDS["" if typed else "Dot"]
	var e := Vector2(148, 88)
	draw_set_transform(Vector2(size.x * 0.5 + _lean * 90.0, size.y - e.y * 0.5 - 3 - 7.0 * maxf(0.0, _up)), _lean)
	var r := Rect2(-e * 0.5, e)
	draw_rect(Rect2(r.position + Vector2(5, -3), r.size), Color(0, 0, 0, 0.5))
	draw_rect(r, Color("c9a572") if typed else Color("fffaf0"))
	if not typed:
		for i in 13:
			var x := r.position.x + 3 + i * (r.size.x - 4) / 13.0
			var c := Color("35506b") if i % 2 else Look.COURIER
			for y in [r.position.y + 2, r.end.y - 7]: draw_rect(Rect2(x, y, 7, 5), c)
	else:
		for s in [-1.0, 1.0]: draw_line(Vector2(s * r.size.x * 0.5, r.position.y), Vector2(0, r.position.y + 26), Color(Look.INK, 0.35), 1.2, true)      # the flap, from behind
	draw_rect(r, Look.INK, false, 1.5)
	Look.text(self, hand, Vector2(r.position.x + 14, 14 if typed else 18), "Lyle", 28 if typed else 46, ink)
	# the postmark
	var date: PackedStringArray = String(letter.date).split(" ")
	var mark := Vector2(r.end.x - 34, -2)
	draw_arc(mark, 25.0, 0, TAU, 40, Color(Look.INK, 0.75), 1.6, true)
	draw_arc(mark, 21.0, 0, TAU, 40, Color(Look.INK, 0.45), 1.0, true)
	Look.text(self, Look.number, mark + Vector2(0, 2), date[0], 18, Color(Look.INK, 0.85), 1)
	Look.text(self, Look.head, mark + Vector2(0, 14), date[1].left(3), 11, Color(Look.INK, 0.85), 1)
	draw_set_transform(Vector2.ZERO)

## The backs of your own receipts, folded once and stood on top of the rack. These are to you.
class Receipt extends Ticket:
	func _draw() -> void:
		draw_set_transform(Vector2(size.x * 0.5, size.y * 0.5 - 5.0 * maxf(0.0, _up)), 0.05 if get_index() % 2 else -0.04)
		var r := Rect2(-size * 0.5, size)
		var paper := PackedVector2Array([r.position + Vector2(0, 5), Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
		draw_colored_polygon(paper, Look.PAPER_LIGHT)
		Look.outline(self, paper, Look.INK, 1.5)
		draw_line(Vector2(r.position.x, r.end.y - 12), Vector2(r.end.x, r.end.y - 12), Color(Look.INK, 0.25), 1.0)
		for i in 3: draw_rect(Rect2(r.position.x + 12, r.position.y + 14 + i * 12, 22 + i * 7, 5), Color(Look.INK, 0.06))
		Look.text(self, LetterView.HANDS["Lyle"], Vector2(0, 8), "To you", 23, Look.COURIER.darkened(0.12), 1)
