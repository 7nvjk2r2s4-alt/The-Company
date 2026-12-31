class_name BetTicket
extends Ticket
## Hold or Bait. The one thing you are really deciding, so each has one big number and one line you can
## read from across the room.

var amount := ""                  # the number
var before := ""                  # "+" or "up to"
var only := false                 # his first day: there's no packet yet, so nothing to put a number on
var after: Array = []             # what it's a number of, on one line or two

func _draw() -> void:
	var a := 0.4 if disabled else 1.0
	var r := Rect2(Vector2(0, -5.0 * _up), size)
	var hot := clampf(_up, 0.0, 1.0)
	var ink := Color(Look.INK, a)
	Look.hatch(self, Look.shape_of(Rect2(r.position + Vector2.ONE * (6.0 + 5.0 * _up), r.size)), 0.5, Color(Look.INK, 0.75 * a), 3.0, -0.5)
	draw_rect(r, Look.PAPER_LIGHT)
	draw_rect(r, ink, false, 2.0 + 2.0 * hot)
	var top := r.position.y
	if pinned_color.a > 0.0:                        # his post is on the gate as well, so it has an airmail edge
		var n := 15
		var w := (r.size.x - 8.0) / n
		for y in [r.end.y - 11.0]:
			for i in n: draw_colored_polygon(PackedVector2Array([Vector2(r.position.x + 6 + i * w, y), Vector2(r.position.x + 1 + i * w + w * 0.62, y), Vector2(r.position.x - 1 + i * w + w * 0.62, y + 6), Vector2(r.position.x + 4 + i * w, y + 6)]), Color(pinned_color if i % 2 else Color("35506b"), a))
	if only:
		Look.text(self, Look.number, Vector2(r.position.x + 18, top + 84), big, 78, ink)
		Look.text(self, Look.body, Vector2(r.position.x + 20, r.end.y - 34), line, 19, ink)
		return
	Look.text(self, Look.number, Vector2(r.position.x + 16, top + 40), big, 32, ink)
	# the number, with its words stacked beside it
	var tall := 76
	var y0 := top + 110.0
	var small := 18 if before.length() > 1 else tall - 14
	var lead := Look.wide(Look.body if small == 18 else Look.number, before, small) + (6.0 if small == 18 else 0.0)
	if after.is_empty(): return
	var word := 21
	var too_wide := func() -> bool: return lead + 8.0 + after.map(func(t): return Look.wide(Look.head, t, word)).max() + Look.wide(Look.number, amount, tall) > r.size.x - 28.0
	while tall > 60 and too_wide.call(): tall -= 2
	while word > 16 and too_wide.call(): word -= 1
	while tall > 44 and too_wide.call(): tall -= 2
	var span := Look.wide(Look.number, amount, tall)
	var x := r.position.x + 16.0
	Look.text(self, Look.body if small == 18 else Look.number, Vector2(x, y0), before, small, ink)
	Look.text(self, Look.number, Vector2(x + lead, y0), amount, tall, ink)
	for i in after.size(): Look.text(self, Look.head, Vector2(x + lead + span + 9, y0 - (after.size() - 1 - i) * 24.0), after[i], word, ink)
	var fits := 18
	while fits > 15 and Look.wide(Look.body, line, fits) > r.size.x - 32.0: fits -= 1
	Look.text(self, Look.body, Vector2(x, r.end.y - 24), line, fits, ink)
