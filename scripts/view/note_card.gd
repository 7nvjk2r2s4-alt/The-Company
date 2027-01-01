class_name NoteCard
extends RefCounted
## One of your power-ups, printed as money. How rare it is decides what it is worth and how it is made:
## a 1 is one black strike, a 5 has two inks, a 20 has a silver thread through it, and a 100 is gold.
## Nobody deals a 50. It's two notes run together, and you can see both inks in it.

const WORTH := ["1", "5", "20", "100", "50"]
const TWO_INKS := [Color("a62b57"), Color("34589c")]

static func pic_at(size: Vector2) -> Vector2: return Vector2(-size.x * 0.5 + 92.0, -13.0)

## `shrunk` is the scale it's being drawn at in the album, where a hairline still has to be a whole pixel.
static func face(ci: CanvasItem, size: Vector2, n: Dictionary, owned: int, second: Color, t: float, hot: bool, shrunk := 1.0) -> void:
	var hair := 1.0 / shrunk
	var info := PowerUps.info(n.id)
	var r := Rect2(-size * 0.5, size)
	var strikes: int = n.strikes
	var gold := strikes == 4
	var both := strikes == 5
	var spoiled: bool = n.spoiled > 0.0
	Look.hatch(ci, Look.shape_of(Rect2(r.position + Vector2.ONE * (12.0 if hot else 6.0), r.size)), 0.5, Color(Look.INK, 0.75), 3.0 * hair, -0.5)
	ci.draw_rect(r, Look.GOLD if gold else Look.PAPER_LIGHT)
	if strikes == 0:
		ci.draw_rect(r, Look.FADED, false, 1.0)
		return
	var tint := second if not gold else Look.GOLD_DARK
	var pic := pic_at(size)
	var worth: String = WORTH[strikes - 1]
	if both:
		# Two rosettes grown into each other, and a border that changes ink halfway along.
		for i in 2:
			var s := i * 2 - 1
			Look.rosette(ci, pic + Vector2(s * 15.0, 0), 50.0, 76.0, 18, Color(TWO_INKS[i], 0.85), s * t * 0.06, 3, 1.2)
			for y in [r.position.y + 13, r.end.y - 13]: Look.weave(ci, Vector2(0 if i else r.position.x + 14, y), Vector2(r.end.x - 14 if i else 0.0, y), 10.0, TWO_INKS[i])
			for y in 6: Look.weave(ci, Vector2(-34, r.position.y + 46 + (y * 2 + i) * 12), Vector2(r.end.x - 26, r.position.y + 46 + (y * 2 + i) * 12), 24.0, Color(TWO_INKS[i], 0.17), y * 1.3 + s * t * 0.2)
			var x := r.end.x - 13 if i else r.position.x + 13
			Look.weave(ci, Vector2(x, r.position.y + 24), Vector2(x, r.end.y - 24), 10.0, TWO_INKS[i])
	elif strikes >= 2:
		Look.rosette(ci, pic, 54.0, 82.0, 18, Color(tint, 0.8), t * 0.06, 3, 1.2)
		Look.weave(ci, Vector2(r.position.x + 14, r.position.y + 13), Vector2(r.end.x - 14, r.position.y + 13), 10.0, tint)
		Look.weave(ci, Vector2(r.position.x + 14, r.end.y - 13), Vector2(r.end.x - 14, r.end.y - 13), 10.0, tint)
	if strikes >= 3 and not both:
		# The third strike lays a pale weave under the words, and a border at each end.
		for i in 7: Look.weave(ci, Vector2(-34, r.position.y + 46 + i * 21), Vector2(r.end.x - 26, r.position.y + 46 + i * 21), 22.0, Color(tint, 0.20), i * 1.3 + t * 0.2)
		for x in [r.position.x + 13, r.end.x - 13]: Look.weave(ci, Vector2(x, r.position.y + 24), Vector2(x, r.end.y - 24), 10.0, tint)
	ci.draw_rect(r, Look.INK, false, maxf(2.0, 1.4 * hair), shrunk < 1.0)
	ci.draw_rect(r.grow(-5.0), Color(Look.INK, 0.6), false, hair, shrunk < 1.0)
	if not n.done and not spoiled:
		# It isn't finished, and that is the good news: the picture is still missing.
		Look.outline(ci, Look.round_shape(pic, Vector2(50, 58)), Look.INK, 1.5)
		return
	# The portrait: an oval of fine ruled lines, the way faces sit on money.
	var oval := Look.round_shape(pic, Vector2(51, 60), 44)
	ci.draw_colored_polygon(oval, Look.GOLD_LIGHT if gold else Look.PAPER_LIGHT)
	Look.hatch(ci, oval, 0.16, Color(Look.INK, 0.45), 3.4 * hair, 0.0)
	Vignettes.big(ci, n.id, pic, 80.0, Look.INK, shrunk)
	Look.outline(ci, oval, Look.INK, maxf(2.5, 1.3 * hair))
	# The ones that change him and not your traps have his red round the picture, and say so.
	if info.get("on_him", false): Look.outline(ci, Look.round_shape(pic, Vector2(56.5, 65.5), 44), Look.COURIER, maxf(3.5, 1.6 * hair))
	Look.outline(ci, Look.round_shape(pic, Vector2(55, 64) if not info.get("on_him", false) else Vector2(59, 68), 44), Look.INK, hair)
	var number: Color = TWO_INKS[1] if both else (tint if strikes >= 2 and not gold else Look.INK)
	Look.text(ci, Look.title, Vector2(r.end.x - 24, r.position.y + (47 if strikes >= 3 else 58)), worth, 31 if strikes >= 3 else 40, number, 2)
	# The other corner sits on cleared ground, so the figures never fight the pattern.
	ci.draw_string_outline(Look.title, Vector2(r.position.x + 18, r.end.y - 17), worth, HORIZONTAL_ALIGNMENT_LEFT, -1, 40, 12, Look.GOLD if gold else Look.PAPER_LIGHT)
	Look.text(ci, Look.title, Vector2(r.position.x + 18, r.end.y - 17), worth, 40, TWO_INKS[0] if both else number)
	var left := pic.x + (102.0 if both else 88.0)
	var width := r.end.x - 24.0 - left
	var kind: String = PowerUps.RARITY[info.rarity].name
	if info.get("on_him", false):
		var tab := Rect2(left, r.position.y + 25.0, Look.wide(Look.head, Story.UI.on_him, 15) + 18.0, 21.0)
		ci.draw_rect(tab, Look.COURIER)
		Look.text(ci, Look.head, Vector2(tab.get_center().x, tab.end.y - 5.5), Story.UI.on_him, 15, Look.PAPER_LIGHT, 1)
	if both: _signed(ci, left, r.end.y - 26.0, width, n.get("signed", 1.0))
	else: Look.text(ci, Look.hand, Vector2(r.end.x - 24, r.end.y - 25), kind if owned == 0 else "%s. You have %d." % [kind, owned], 16, Look.INK, 2)
	var words := PowerUps.words(n.id, owned)
	if hot and info.has("small"): words += " " + info.small
	var s := 23 if both else 26
	# Too long for one line, and a name gets two and stays big. One long word can only get smaller.
	var lines: Array = [info.name]
	var cut: int = info.name.rfind(" ", int(info.name.length() * 0.6))
	while Look.wide(Look.number, info.name, s) > width and (s > 20 or cut < 0): s -= 1
	if Look.wide(Look.number, info.name, s) > width:
		lines = [info.name.substr(0, cut), info.name.substr(cut + 1)]
		while Look.wide(Look.number, lines[1], s) > width: s -= 1
	# The words stay as big as they can, and never smaller than 14: a long rule moves the name up to make room.
	var top := r.position.y + (86.0 if lines.size() == 1 else 97.0)
	var floor_at := r.end.y - (50.0 if both else 38.0)
	var small := 16
	var tall := func() -> float: return Look.close.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, width + 6.0, small).y - 12.0
	while small > 14 and top + 8.0 + tall.call() > floor_at: small -= 1
	top -= clampf(top + 8.0 + tall.call() - floor_at, 0.0, 13.0 if strikes >= 3 else 8.0)
	for i in lines.size(): Look.text(ci, Look.number, Vector2(left, top - 23.0 * (lines.size() - 1 - i)), lines[i], s, Look.INK)
	Look.block(ci, Look.close, Vector2(left, top + 24.0), words, width + 6.0, small, Look.INK)
	if strikes == 3 and n.thread > 0.0: _thread(ci, r, pic.x + 73.0, n.thread, t)
	if n.pop > 0.0: ci.draw_rect(r, Color(1, 1, 1, n.pop * 0.7))
	if spoiled: _smear(ci, r, n.id)

## A merger has paperwork: both sides sign it, each in their own ink.
static func _signed(ci: CanvasItem, x: float, y: float, width: float, k: float) -> void:
	for i in 2:
		var a := Vector2(x + i * (width * 0.5 + 5.0), y)
		var long := width * 0.5 - 5.0
		ci.draw_line(a + Vector2(0, 5), a + Vector2(long, 5), Color(Look.INK, 0.6), 1.0)
		var name := PackedVector2Array()
		var much := int(46 * clampf(k * 2.0 - i, 0.0, 1.0))
		for q in much:
			var u := q / 46.0
			var tall := (13.0 if q < 9 else 5.0) * (1.0 - 0.6 * u)
			name.append(a + Vector2(4.0 + u * (long - 12.0) + 5.0 * sin(q * 1.15 + i * 2.0), -3.0 - tall * (0.5 + 0.5 * sin(q * (0.95 if i else 1.2) + i))))
		if much > 40: name.append(a + Vector2(long * 0.35, 1.0))      # and a flourish back under it
		if name.size() > 1: ci.draw_polyline(name, TWO_INKS[i].darkened(0.2), 1.6, true)

## A silver strip woven in and out of the paper.
static func _thread(ci: CanvasItem, r: Rect2, x: float, k: float, t: float) -> void:
	var high := r.size.y * k
	var step := 26.0
	var y := 0.0
	while y < high:
		var h := minf(step * 0.62, high - y)
		var shine := 0.5 + 0.5 * sin(t * 2.4 - y * 0.03)
		ci.draw_rect(Rect2(x - 4, r.position.y + y, 8, h), Color("8d97a0").lerp(Color("f4f8fa"), shine))
		ci.draw_rect(Rect2(x - 4, r.position.y + y, 8, h), Look.INK, false, 1.0)
		y += step

## What the plate leaves when it slips.
static func _smear(ci: CanvasItem, r: Rect2, id: String) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = id.hash()
	for i in 7:
		var c := r.get_center() + Vector2(rng.randf_range(-130, 130), rng.randf_range(-62, 62))
		var blot := PackedVector2Array()
		var big := rng.randf_range(16, 44)
		for k in 18: blot.append(c + Vector2.from_angle(k * TAU / 18.0) * big * rng.randf_range(0.7, 1.15) * Vector2(1.6, 0.7))
		ci.draw_colored_polygon(blot, Look.INK)
	for i in 3: ci.draw_line(Vector2(r.position.x + 10, r.position.y + 40 + i * 62), Vector2(r.end.x - 14, r.position.y + 16 + i * 66), Color(Look.INK, 0.8), 3.0, true)

## One plate of the press, hinged on the beam above. `open` is 1 when it is folded up out of the way and
## 0 when it is flat on the paper. `hinge` is the middle of its top edge.
static func plate(ci: CanvasItem, hinge: Vector2, size: Vector2, open: float) -> void:
	var tall := lerpf(size.y, 20.0, clampf(open, 0.0, 1.05))
	var near := size.x * 0.5 * (1.0 + 0.13 * sin(PI * clampf(open, 0.0, 1.0)) + 0.02 * open)
	var far := size.x * 0.5
	var shape := PackedVector2Array([hinge + Vector2(-far, 0), hinge + Vector2(far, 0), hinge + Vector2(near, tall), hinge + Vector2(-near, tall)])
	if open > 0.02 and open < 0.98:
		var fall := 26.0 + 60.0 * open
		ci.draw_colored_polygon(PackedVector2Array([shape[3], shape[2], shape[2] + Vector2(-16, fall), shape[3] + Vector2(16, fall)]), Color(Look.INK, 0.22 * (1.0 - open)))
	ci.draw_colored_polygon(shape, Look.INK)
	Look.hatch(ci, shape, 0.30, Color("5d6a66"), 5.0, 0.0)
	# The back of the plate: two ribs and a bolt in each corner, squashed as it folds away.
	var at := func(x: float, y: float) -> Vector2: return hinge + Vector2(x * lerpf(far, near, y), y * tall)
	for x in [-0.52, 0.52]: ci.draw_colored_polygon(PackedVector2Array([at.call(x - 0.05, 0.0), at.call(x + 0.05, 0.0), at.call(x + 0.05, 1.0), at.call(x - 0.05, 1.0)]), Color("26302d"))
	ci.draw_polyline(PackedVector2Array([at.call(-0.95, 0.08), at.call(0.95, 0.08), at.call(0.95, 0.92), at.call(-0.95, 0.92), at.call(-0.95, 0.08)]), Color("8d9a95"), 2.0, true)
	for x in [-0.88, 0.88]:
		for y in [0.18, 0.82]: ci.draw_colored_polygon(Look.round_shape(at.call(x, y), Vector2(7, maxf(1.5, 7.0 * tall / size.y)), 14), Color("8d9a95"))
	ci.draw_rect(Rect2(shape[3], Vector2(near * 2.0, 7.0 * open + 3.0)), Color("8d9a95"))
	ci.draw_rect(Rect2(shape[3], Vector2(near * 2.0, 7.0 * open + 3.0)), Look.INK, false, 1.5)

## The press itself: a beam across the top with a wheel at each end, and two posts down to the bed.
static func press(ci: CanvasItem, y: float, turn: float, label: String) -> void:
	for x in [34.0, 1246.0]:
		var post := Rect2(x - 13, y, 26, 720.0 - y)
		ci.draw_rect(post, Look.INK)
		ci.draw_rect(Rect2(x - 7, y, 5, 720.0 - y), Color("8d9a95"))
		for i in 12: ci.draw_line(Vector2(x + 3, y + 20 + i * 44), Vector2(x + 13, y + 20 + i * 44), Color("5d6a66"), 1.5)
	# the bed the notes lie on
	var bed := Rect2(34, y + 292, 1212, 12)
	Look.hatch(ci, Look.shape_of(Rect2(bed.position + Vector2(0, 8), bed.size)), 0.5, Color(Look.INK, 0.6), 3.0, -0.5)
	ci.draw_rect(bed, Look.INK)
	ci.draw_rect(Rect2(bed.position + Vector2(0, 2), Vector2(bed.size.x, 3)), Color("8d9a95"))
	var beam := Rect2(34, y - 20, 1212, 40)
	Look.hatch(ci, Look.shape_of(Rect2(beam.position + Vector2(0, 12), beam.size)), 0.5, Color(Look.INK, 0.6), 3.0, -0.5)
	ci.draw_rect(beam, Look.INK)
	Look.hatch(ci, Look.shape_of(Rect2(beam.position + Vector2(0, 3), Vector2(beam.size.x, 12))), 0.4, Color("8d9a95"), 3.4, 0.0)
	for x in [34.0, 1246.0]:
		var c := Vector2(x, y)
		ci.draw_circle(c, 33, Look.INK, true, -1.0, true)
		ci.draw_arc(c, 27, 0, TAU, 40, Color("8d9a95"), 4.0, true)
		for i in 5: ci.draw_line(c, c + Vector2.from_angle(turn + i * TAU / 5.0) * 26.0, Color("8d9a95"), 4.0, true)
		ci.draw_circle(c, 8, Look.INK, true, -1.0, true)
		ci.draw_circle(c, 5, Look.GOLD, true, -1.0, true)
	if label == "": return
	var w := Look.wide(Look.head, label, 22) + 52.0
	var tag := Rect2(640 - w * 0.5, y - 17, w, 34)
	ci.draw_rect(tag, Look.PAPER_LIGHT)
	ci.draw_rect(tag, Look.INK, false, 2.0)
	for x in [tag.position.x + 10, tag.end.x - 10]: ci.draw_circle(Vector2(x, y), 3.0, Look.INK, true, -1.0, true)
	Look.text(ci, Look.head, Vector2(640, y + 8), label, 22, Look.INK, 1)

## The same note with the lights out. `k` is how much of the hidden ink has been found.
static func under_blacklight(ci: CanvasItem, size: Vector2, n: Dictionary, k: float, near: float, t: float) -> void:
	var r := Rect2(-size * 0.5, size)
	ci.draw_rect(r, Color("15121f"))
	ci.draw_rect(r, Color(0.5, 0.4, 0.9, 0.12 + 0.35 * near), false, 2.0)
	if n.done or n.spoiled > 0.0: return
	var a := maxf(near, k)
	if a < 0.02: return
	var pic := pic_at(size)
	var glow := Color("4dffd2")
	var warm := Color("ff5fd0")
	Look.rosette(ci, pic, 46.0, 88.0, 18, Color(glow, a), t * 0.5, 3, 2.0)
	Look.rosette(ci, pic, 66.0, 100.0, 24, Color(warm, a * 0.8), -t * 0.35, 3, 1.6)
	for i in 5:
		Look.weave(ci, Vector2(pic.x + 124, r.position.y + 48 + i * 30), Vector2(r.end.x - 24, r.position.y + 48 + i * 30), 11.0, Color(glow if i % 2 else warm, a * 0.7), t * 3.0)
	ci.draw_rect(r.grow(-9), Color(glow, a), false, 2.0)
	if k > 0.0: Vignettes.big(ci, n.id, pic, 80.0, Color("fff7a8", k))

## The other two notes while the world is gold: only their lines, in gold thread on black.
static func gilded(ci: CanvasItem, size: Vector2, n: Dictionary, t: float, a: float) -> void:
	var r := Rect2(-size * 0.5, size)
	var leaf := Color(Look.GOLD, 0.8 * a)
	ci.draw_rect(r, Color(0.03, 0.03, 0.04, a))
	ci.draw_rect(r, leaf, false, 2.0)
	ci.draw_rect(r.grow(-6), Color(leaf, 0.4 * a), false, 1.0)
	if n.spoiled > 0.0: return
	Look.rosette(ci, pic_at(size), 54.0, 82.0, 18, leaf, t * 0.06, 3, 1.2)
	Look.weave(ci, Vector2(r.position.x + 14, r.position.y + 13), Vector2(r.end.x - 14, r.position.y + 13), 10.0, leaf)
	Look.weave(ci, Vector2(r.position.x + 14, r.end.y - 13), Vector2(r.end.x - 14, r.end.y - 13), 10.0, leaf)
