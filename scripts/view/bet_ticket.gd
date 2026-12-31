class_name BetTicket
extends Ticket
## Hold or Bait. The one thing you are really deciding, so each has one big number and one line you can
## read from across the room.

var airmail := false
var amount := ""                  # the years he'd lose tonight
var before := ""                  # "up to", or nothing
var after := ""                   # "year" or "years"
var small := ""                   # what else is in it for you
var only := false                 # his first day: there's nothing to choose between yet

func _draw() -> void:
	var r := Rect2(Vector2(0, -5.0 * _up), size)
	var x := r.position.x + 16.0
	var top := r.position.y
	var wide := r.size.x - 32.0
	Look.hatch(self, Look.shape_of(Rect2(r.position + Vector2.ONE * (6.0 + 5.0 * _up), r.size)), 0.5, Color(Look.INK, 0.75), 3.0, -0.5)
	draw_rect(r, Look.PAPER_LIGHT)
	draw_rect(r, Look.INK, false, 2.0 + 2.0 * clampf(_up, 0.0, 1.0))
	if airmail: _edge(r)
	if only:
		Look.text(self, Look.number, Vector2(x, top + 82), big, 78, Look.INK)
		Look.block(self, Look.body, Vector2(x + 2, top + 116), line, wide, 18, Look.INK)
		return
	Look.text(self, Look.number, Vector2(x, top + 35), big, 28, Look.INK)
	if before != "":
		Look.text(self, Look.body, Vector2(x, top + 102), before, 18, Look.INK)
		x += Look.wide(Look.body, before, 18) + 6.0
	Look.text(self, Look.number, Vector2(x, top + 102), amount, 70, Look.INK)
	Look.text(self, Look.head, Vector2(x + Look.wide(Look.number, amount, 70) + 8.0, top + 102), after, 24, Look.INK)
	x = r.position.x + 16.0
	Look.block(self, Look.close, Vector2(x, top + 124), line, wide, 15, Look.INK)
	var said := Look.lines(Look.hand, small, 15, wide)
	for i in said.size(): Look.text(self, Look.hand, Vector2(x, top + 145 + i * 17), said[i], 15, Look.INK)

## His post goes on the gate as well, so this slip has an airmail edge.
func _edge(r: Rect2) -> void:
	var w := (r.size.x - 8.0) / 15
	var y := r.end.y - 11.0
	for i in 15: draw_colored_polygon(PackedVector2Array([Vector2(r.position.x + 6 + i * w, y), Vector2(r.position.x + 1 + i * w + w * 0.62, y), Vector2(r.position.x - 1 + i * w + w * 0.62, y + 6), Vector2(r.position.x + 4 + i * w, y + 6)]), Look.COURIER if i % 2 else Color("35506b"))
