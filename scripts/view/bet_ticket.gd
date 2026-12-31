class_name BetTicket
extends Ticket
## Hold or Bait. The one thing you are really deciding, so it is the biggest number on the screen.

var amount := ""                  # the number
var unit := ""                    # what it is a number of; "" means coins
var under := ""                   # what it costs him

func _draw() -> void:
	var a := 0.4 if disabled else 1.0
	var r := Rect2(Vector2(0, -4.0 * _up), size)
	var hot := clampf(_up, 0.0, 1.0)
	var ink := Color(Look.INK, a)
	var paper := Look.PAPER_LIGHT
	Look.hatch(self, Look.shape_of(Rect2(r.position + Vector2.ONE * (6.0 + 5.0 * _up), r.size)), 0.5, Color(Look.INK, 0.75 * a), 3.0, -0.5)
	draw_rect(r, paper)
	draw_rect(r, ink, false, 2.0 + 2.0 * hot)
	var top := r.position.y
	if pinned_color.a > 0.0:                        # a Bait is his post, so it has an airmail edge
		var n := 13
		var w := (r.size.x - 8.0) / n
		for y in [top + 5.0, r.end.y - 11.0]:
			for i in n: draw_colored_polygon(PackedVector2Array([Vector2(r.position.x + 6 + i * w, y), Vector2(r.position.x + 1 + i * w + w * 0.62, y), Vector2(r.position.x - 1 + i * w + w * 0.62, y + 6), Vector2(r.position.x + 4 + i * w, y + 6)]), Color(pinned_color if i % 2 else Color("35506b"), a))
	Look.text(self, Look.number, Vector2(r.position.x + 16, top + 38), big, 28, ink)
	if price > 0: _stamp(Vector2(r.end.x - 44, top + 42), a)
	# the number
	var tall := 74
	var cx := r.position.x + r.size.x * 0.5
	var y0 := top + 110.0
	var before := "up to " if unit != "" else ""
	var lead := Look.wide(Look.body, before, 18) if unit != "" else 50.0
	var tail := Look.wide(Look.head, unit, 24) + 6.0 if unit != "" else 0.0
	while tall > 40 and lead + tail + Look.wide(Look.number, amount, tall) > r.size.x - 24.0: tall -= 2
	var span := Look.wide(Look.number, amount, tall)
	var x := cx - (lead + span + tail) * 0.5
	if unit == "": Look.coin(self, Vector2(x + 20, y0 - 25), 20)
	else: Look.text(self, Look.body, Vector2(x, y0), before, 18, ink)
	Look.text(self, Look.number, Vector2(x + lead, y0), amount, tall, ink)
	Look.text(self, Look.head, Vector2(x + lead + span + 6, y0), unit, 24, ink)
	if disabled and under != "":
		Look.block(self, Look.head, Vector2(r.position.x + 12, top + 134), under, r.size.x - 24.0, 14, Look.INK, true)
		return
	if line == "":
		if under != "": Look.text(self, Look.head, Vector2(cx, top + 144), under, _fit(Look.head, under, 16), ink, 1)
		return
	if under == "":
		Look.text(self, Look.body, Vector2(cx, top + 140), line, _fit(Look.body, Story.CALLS.bait.line, 15), ink, 1)
		return
	Look.text(self, Look.body, Vector2(cx, top + 135), line, _fit(Look.body, Story.CALLS.bait.line, 15), ink, 1)
	Look.text(self, Look.head, Vector2(cx, top + 157), under, _fit(Look.head, under, 15), ink, 1)

func _fit(font: Font, words: String, most: int) -> int:
	while most > 11 and Look.wide(font, words, most) > size.x - 20.0: most -= 1
	return most

## What it costs to send, as a stamp in the corner.
func _stamp(c: Vector2, a: float) -> void:
	var half := Vector2(26, 27)
	var edge := PackedVector2Array()
	var corners := Look.shape_of(Rect2(c - half, half * 2.0))
	for i in 4:
		for k in 8:
			var p := corners[i].lerp(corners[(i + 1) % 4], k / 8.0)
			edge.append(p.lerp(c, 0.0 if k % 2 else 0.10))
	draw_colored_polygon(edge, Color(Look.PAPER_DARK, a))
	Look.outline(self, edge, Color(Look.INK, a), 1.5)
	Look.text(self, Look.number, c + Vector2(0, 6), str(price), 24, Color(Look.INK, a), 1)
	Look.coin(self, c + Vector2(0, 16), 6)
