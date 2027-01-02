class_name GiftCard
extends RefCounted
## His power-ups: things people gave him. None of it came off the press. Each one is the bit of paper it really came
## on: a brown tag, a bus ticket, a photocopied leaflet, a page out of somebody's exercise book. Your notes have an
## engraving on the left. His have a picture on the right that somebody painted, and who it's from in their own writing.

const PAINT := [Color("d9582f"), Color("35506b"), Color("5f9f7f"), Color("d98a2b"), Color("8d5a86")]
const SHAPES := {"raise": "card", "glasses": "slip", "bea": "torn", "credit": "leaflet", "reflexes": "ticket", "insurance": "leaflet",
	"hustle": "card", "strike": "badge", "limit": "torn", "smarts": "torn", "cash_back": "slip", "fund": "cloth", "walkout": "badge",
	"autopay": "slip", "cards": "leaflet", "master_key": "tag", "loophole": "torn"}

## What each of them is made of. The colors of cheap paper, and never the Company's.
const STOCK := {"card": Color("fbf3e2"), "cloth": Color("e9d9c3"), "tag": Color("cf9f63"), "leaflet": Color("f0d774"), "ticket": Color("eeb394"),
	"badge": Color("f6ead6"), "torn": Color("f3f0e2"), "slip": Color("f4f1ea")}
## His sister signs hers, and the sock says who it's from in his own hand. Everybody else's is printed.
const HANDS := {"raise": [preload("res://fonts/ReenieBeanie.ttf"), 29], "cards": [preload("res://fonts/ReenieBeanie.ttf"), 27], "fund": [preload("res://fonts/CedarvilleCursive.ttf"), 20], "bea": [preload("res://fonts/CedarvilleCursive.ttf"), 20]}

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

static func outline_of(r: Rect2, id: String) -> PackedVector2Array:
	var p := r.position
	var e := r.end
	var out := PackedVector2Array()
	match SHAPES.get(id, "torn"):
		"tag":              # a luggage tag, with the corners cut where the string goes
			var c := r.size.y * 0.30
			return PackedVector2Array([Vector2(p.x + c, p.y), Vector2(e.x, p.y), e, Vector2(p.x + c, e.y), Vector2(p.x, e.y - c), Vector2(p.x, p.y + c)])
		"ticket":           # a bus ticket, with a bite out of each end
			var bite := r.size.y * 0.13
			var mid := r.get_center().y
			out.append_array([p, Vector2(e.x, p.y)])
			for i in 9: out.append(Vector2(e.x, mid) + Vector2.from_angle(-PI / 2 - PI * i / 8.0) * bite)
			out.append_array([e, Vector2(p.x, e.y)])
			for i in 9: out.append(Vector2(p.x, mid) + Vector2.from_angle(PI / 2 - PI * i / 8.0) * bite)
			return out
		"slip":             # torn off a roll
			var n := maxi(4, int(r.size.x / 11.0))
			for i in n + 1: out.append(Vector2(p.x + r.size.x * i / n, p.y + (r.size.y * 0.05 if i % 2 else 0.0)))
			for i in range(n, -1, -1): out.append(Vector2(p.x + r.size.x * i / n, e.y - (r.size.y * 0.05 if i % 2 else 0.0)))
			return out
		"cloth":            # cut out with bad scissors
			return PackedVector2Array([p + Vector2(4, 5), Vector2(p.x + r.size.x * 0.4, p.y - 1), Vector2(e.x - 3, p.y + 4), Vector2(e.x + 2, r.get_center().y), Vector2(e.x - 5, e.y - 3), Vector2(p.x + r.size.x * 0.55, e.y + 2), Vector2(p.x + 3, e.y - 5), Vector2(p.x - 2, r.get_center().y + 6)])
		"badge":            # printed for the night shift, with round corners
			var k := r.size.y * 0.24
			for q in [[Vector2(e.x - k, p.y + k), -PI / 2], [e - Vector2(k, k), 0.0], [Vector2(p.x + k, e.y - k), PI / 2], [p + Vector2(k, k), PI]]:
				for i in 7: out.append(q[0] + Vector2.from_angle(q[1] + PI * 0.5 * i / 6.0) * k)
			return out
		"card", "leaflet": return Look.shape_of(r)
	return torn(r, id, minf(4.0, r.size.x * 0.06))

## A small one, for the row of things he's got.
static func scrap(ci: CanvasItem, r: Rect2, id: String, fade := 0.0) -> void:
	Look.fill(ci, outline_of(r, id), color_of(id).lerp(Look.PAPER, fade))

static func face(ci: CanvasItem, r: Rect2, id: String, owned: int, a: float, brief := false) -> void:
	if a <= 0.0: return
	var info := PowerUps.info(id)
	var kind: String = SHAPES.get(id, "torn")
	var body := outline_of(r, id)
	var under := PackedVector2Array()
	for p in body: under.append(p + Vector2(5, 6))
	Look.hatch(ci, under, 0.5, Color(Look.INK, 0.6 * a), 3.0, -0.5)
	var stock: Color = STOCK[kind]
	Look.fill(ci, body, Color(stock, a))
	var ink := Color(Look.INK, a)
	var dark := Color(stock.darkened(0.22), a)
	var left := r.position.x + 15.0
	var right := r.end.x - 14.0
	match kind:
		"tag":                # brown, with string
			var hole := Vector2(r.position.x + 15, r.get_center().y)
			Look.thread(ci, PackedVector2Array([hole, hole + Vector2(-22, -16), hole + Vector2(-30, -42), hole + Vector2(-14, -50)]), Color(Look.PAPER, a), 2.0)
			Look.disc(ci, hole, 8.0, dark)
			Look.disc(ci, hole, 4.5, Color(Look.INK, 0.8 * a))
			left += 20.0
		"cloth":              # a corner of a tea towel
			for i in 3:
				for x: float in [r.position.x + 9.0 + i * 5.0, r.end.x - 10.0 - i * 5.0]: ci.draw_line(Vector2(x, r.position.y + 4), Vector2(x, r.end.y - 4), Color(Look.COURIER, [0.5, 0.25, 0.12][i] * a), 2.5)
				for y: float in [r.position.y + 9.0 + i * 5.0, r.end.y - 9.0 - i * 5.0]: ci.draw_line(Vector2(r.position.x + 3, y), Vector2(r.end.x - 4, y), Color(Look.COURIER, [0.5, 0.25, 0.12][i] * a), 2.5)
			left += 12.0; right -= 12.0
		"leaflet":            # folded in three and pushed through the door
			for i in [1, 2]:
				var x: float = r.position.x + r.size.x * i / 3.0
				ci.draw_rect(Rect2(x, r.position.y, 9, r.size.y), Color(dark, 0.35 * a))
				ci.draw_line(Vector2(x, r.position.y), Vector2(x, r.end.y), Color(dark, 0.9 * a), 1.2)
		"ticket":             # perforated, and numbered like every other one on the roll
			for x: float in [r.position.x + 20, r.end.x - 20]: ci.draw_dashed_line(Vector2(x, r.position.y + 4), Vector2(x, r.end.y - 4), Color(ink, 0.35 * a), 1.5, 4.0)
			left += 13.0; right -= 13.0
		"badge":
			Look.thread(ci, _closed(outline_of(r.grow(-5.0), id)), Color(Look.COURIER, a), 4.0)
			left += 6.0; right -= 6.0
		"card": ci.draw_line(Vector2(r.position.x + 5, r.position.y), Vector2(r.position.x + 5, r.end.y), Color(dark, 0.8 * a), 2.0)
		"torn":               # out of an exercise book
			for y in range(int(r.position.y) + 24, int(r.end.y) - 4, 19): ci.draw_line(Vector2(r.position.x + 3, y), Vector2(r.end.x - 3, y), Color("7fa3bd", 0.45 * a), 1.0)
			ci.draw_line(Vector2(left + 1, r.position.y + 2), Vector2(left + 1, r.end.y - 2), Color(Look.COURIER, 0.5 * a), 1.0)
			left += 9.0
		"slip": for i in (1 if brief else 2): ci.draw_line(Vector2(left, r.position.y + [44, 112][i]), Vector2(right, r.position.y + [44, 112][i]), Color(ink, 0.3 * a), 1.0)
	# the picture: a dab of one color, and what it is on top
	var at := Vector2(right - 28.0, r.position.y + 79.0) if not brief else Vector2(right - 24.0, r.get_center().y + 2.0)
	Look.fill(ci, _dab(at, 30.0 if not brief else 26.0, id), Color(color_of(id), a))
	Vignettes.his(ci, id, at, 42.0 if not brief else 37.0)
	var width := at.x - 36.0 - left
	# Who it's from matters more than what it does.
	var pen: Font = HANDS[id][0] if HANDS.has(id) else Look.hand
	var who: int = HANDS[id][1] if HANDS.has(id) else 18
	var blue := Color("2b4a8a", a) if HANDS.has(id) else ink
	if brief:               # stuck in the album: no room for what it does, and he knows
		if kind in ["cloth", "ticket"]: left -= 9.0
		width = at.x - 29.0 - left
		var lines := [info.name]
		if Look.wide(Look.head, info.name, 17) > width:
			var cut: int = info.name.rfind(" ")
			while Look.wide(Look.head, info.name.left(cut), 16) > width: cut = info.name.rfind(" ", cut - 1)
			lines = [info.name.left(cut), info.name.substr(cut + 1)]
		var y := r.get_center().y - (8.0 if lines.size() == 1 else 17.0)
		for l: String in lines:
			Look.text(ci, Look.head, Vector2(left, y), l, 17 if lines.size() == 1 else 16, ink)
			y += 19.0
		who = mini(who, 16 if not HANDS.has(id) else 20)
		while Look.wide(pen, info.from, who) > width and who > 11: who -= 1
		Look.text(ci, pen, Vector2(left, y + 7.0), info.from, who, blue)
		return
	var s := 21
	while Look.wide(Look.head, info.name, s) > right - left and s > 14: s -= 1
	Look.text(ci, Look.head, Vector2(left, r.position.y + 36), info.name, s, ink)
	var words := PowerUps.words(id, owned)
	var small := 16
	while small > 13 and Look.body.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, width, small).y > 68.0: small -= 1
	Look.block(ci, Look.body, Vector2(left, r.position.y + 61), words, width, small, ink)
	while Look.wide(pen, info.from, who) > right - left and who > 13: who -= 1
	Look.text(ci, pen, Vector2(right, r.end.y - 14), info.from, who, blue, 2)

## One push of a brush, never quite round.
static func _dab(c: Vector2, r: float, id: String) -> PackedVector2Array:
	var out := PackedVector2Array()
	var h := float(absi(id.hash()) % 100)
	for i in 28:
		var t := TAU * i / 28.0
		out.append(c + Vector2.from_angle(t) * r * (1.0 + 0.045 * sin(t * 3.0 + h) + 0.035 * sin(t * 5.0 + h * 2.0)))
	return out

## How rare it is, on a paper sticker over the top edge: a word, and a gold star for each step up.
static func sticker(ci: CanvasItem, r: Rect2, id: String, a: float) -> void:
	var rarity: int = PowerUps.info(id).rarity
	var word: String = PowerUps.RARITY[rarity].name
	var wide := Look.wide(Look.head, word, 16) + 30.0 + 19.0 * (rarity + 1)
	var s := Rect2(r.position.x + 16, r.position.y - 17, wide, 28)
	ci.draw_rect(Rect2(s.position + Vector2(3, 4), s.size), Color(Look.INK, 0.35 * a))
	ci.draw_rect(s, Color(Look.GOLD if rarity == PowerUps.LEGENDARY else Color("fffaf0"), a))
	ci.draw_rect(s, Color(Look.INK, a), false, 1.5)
	for i in rarity + 1: star(ci, Vector2(s.position.x + 18 + i * 19.0, s.get_center().y), 9.0, Color("fffaf0", a) if rarity == PowerUps.LEGENDARY else Color(Look.GOLD, a), a)
	Look.text(ci, Look.head, Vector2(s.end.x - 11, s.end.y - 8), word, 16, Color(Look.INK, a), 2)

static func star(ci: CanvasItem, c: Vector2, r: float, color: Color, a: float) -> void:
	var p := PackedVector2Array()
	for i in 10: p.append(c + Vector2.from_angle(-PI / 2 + PI * i / 5.0) * (r if i % 2 == 0 else r * 0.45))
	Look.fill(ci, p, color)
	Look.thread(ci, _closed(p), Color(Look.INK, a), 1.2)

## A ring round the one he wants, in his own crayon. `k` is how much of it he has drawn.
static func ring(ci: CanvasItem, r: Rect2, k: float) -> void:
	var out := PackedVector2Array()
	var c := r.get_center()
	for i in int(96 * k) + 1:
		var t := i / 96.0
		var turn := -2.3 + t * TAU * 2.08
		var wobble := 1.0 + 0.018 * sin(turn * 3.0 + t * 5.0) + 0.05 * (t - 0.5)
		var d := Vector2.from_angle(turn)
		# Squarer than an oval, so it goes round the corners of the card.
		out.append(c + Vector2(signf(d.x) * pow(absf(d.x), 0.55), signf(d.y) * pow(absf(d.y), 0.55)) * (r.size * 0.5) * wobble)
	if out.size() > 1: Look.thread(ci, out, Look.COURIER, 4.5)

static func _closed(p: PackedVector2Array) -> PackedVector2Array:
	p.append(p[0])
	return p
