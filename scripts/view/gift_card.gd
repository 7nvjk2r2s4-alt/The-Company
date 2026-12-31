class_name GiftCard
extends RefCounted
## His power-ups: painted scraps somebody handed him, torn round the edges. Nothing here came off the press.

const PAINT := [Color("e2472b"), Color("35506b"), Color("6fae8d"), Color("d98a2b"), Color("8d5a86")]

static func color_of(id: String) -> Color: return PAINT[absi(id.hash()) % PAINT.size()]

static func torn(r: Rect2, id: String, bite := 3.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = id.hash()
	var corners := Look.shape_of(r)
	for i in 4:
		var a := corners[i]
		var b := corners[(i + 1) % 4]
		var n := maxi(4, int(a.distance_to(b) / 12.0))
		for k in n: out.append(a.lerp(b, float(k) / n) + Vector2(rng.randf_range(-bite, bite), rng.randf_range(-bite, bite)) * 0.6)
	return out

static func scrap(ci: CanvasItem, r: Rect2, id: String, fade := 0.0) -> void:
	var shape := torn(r, id, minf(4.0, r.size.x * 0.06))
	ci.draw_colored_polygon(shape, color_of(id).lerp(Look.PAPER, fade))

static func face(ci: CanvasItem, r: Rect2, id: String, owned: int, a: float) -> void:
	if a <= 0.0: return
	var info := PowerUps.info(id)
	Look.hatch(ci, torn(Rect2(r.position + Vector2(5, 6), r.size), id), 0.5, Color(Look.INK, 0.6 * a), 3.0, -0.5)
	ci.draw_colored_polygon(torn(r, id), Color(color_of(id), a))
	Vignettes.his(ci, id, r.position + Vector2(32, 34), 34.0)
	var paper := Color("fffaf0", a)
	Look.block(ci, Look.head, r.position + Vector2(60, 24), info.name, r.size.x - 66, 16, paper)
	var words := PowerUps.words(id, owned)
	var small := 13
	while small > 11 and Look.body.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 22, small).y > r.size.y - 60: small -= 1
	Look.block(ci, Look.body, r.position + Vector2(12, 68), words, r.size.x - 22, small, paper)
	Look.text(ci, Look.hand, Vector2(r.end.x - 9, r.end.y + 15), info.from, 13, Color(Look.INK, a), 2)
