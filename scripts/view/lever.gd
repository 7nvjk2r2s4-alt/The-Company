class_name Lever
extends Ticket
## The lever that puts a finished note back under the plate. Ten little notes show how many come out better.

var good := 4                     # out of ten
var words := ""
var _pull := 0.0

func pull() -> void: _pull = 1.0

func _process(delta: float) -> void:
	super(delta)
	_pull = maxf(0.0, _pull - delta * 1.1)

func _draw() -> void:
	var a := 0.4 if disabled else 1.0
	var ink := Color(Look.PAPER_LIGHT, a)
	var iron := Color(Color("35433f"), a)
	var steel := Color(Color("8d9a95"), a)
	var pivot := Vector2(44, 62)
	# the arm: up at rest, dips when you touch it, down past the post when you pull it
	var turn := -0.62 + 0.28 * clampf(_up, 0.0, 1.0) - 1.75 * sin(PI * clampf(_pull, 0.0, 1.0))
	var tip := pivot + Vector2.from_angle(turn - PI * 0.5) * 60.0
	draw_rect(Rect2(pivot.x - 5, 0, 10, 62), iron)
	draw_colored_polygon(Look.round_shape(pivot, Vector2(24, 24), 28), iron)
	draw_arc(pivot, 19.0, 0, TAU, 30, steel, 2.0, true)
	draw_line(pivot, tip, iron, 11.0, true)
	draw_line(pivot, tip, steel, 4.0, true)
	draw_circle(pivot, 7.0, steel, true, -1.0, true)
	draw_circle(tip, 14.0, iron, true, -1.0, true)
	draw_circle(tip, 11.5, Color(Look.GOLD if not disabled else Look.PAPER_DARK, a), true, -1.0, true)
	draw_circle(tip - Vector2(4, 4), 3.0, Color(Look.GOLD_LIGHT, a), true, -1.0, true)
	var x := 94.0
	Look.text(self, Look.number, Vector2(x, 30), big, 16, ink)
	if _up > 0.05: draw_rect(Rect2(x, 35, Look.wide(Look.number, big, 16) * clampf(_up, 0.0, 1.0), 2), ink)
	Look.coin(self, Vector2(size.x - 14 - Look.wide(Look.number, str(price), 20) - 14, 48), 8)
	Look.text(self, Look.number, Vector2(size.x - 14, 55), str(price), 20, ink, 2)
	for i in 10:
		var r := Rect2(x + i * 19, 44, 15, 10)
		if i < good:
			draw_rect(r, Color(Look.PAPER_LIGHT, a))
			draw_circle(r.get_center(), 2.4, Look.INK, true, -1.0, true)
		else:
			draw_line(r.position + Vector2(1, 2), r.end - Vector2(1, 1), ink, 3.5, true)
			draw_line(r.position + Vector2(3, 8), r.end - Vector2(2, 8), ink, 2.5, true)
	for i in 2: Look.text(self, Look.body, Vector2(x, 74 + i * 17), words.get_slice(". ", i).trim_suffix(".") + ".", 15, ink)
