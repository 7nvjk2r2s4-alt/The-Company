class_name NoteCard
extends RefCounted
## Draws one of your power-ups as a banknote, centred on the origin. Each strike of the press adds a security feature:
## one ink and a frame, then a second ink with a rosette, then a silver thread. Gold is the last.

static func face(ci: CanvasItem, size: Vector2, n: Dictionary, owned: int, second: Color, t: float, hot: bool) -> void:
	var info := PowerUps.info(n.id)
	var r := Rect2(-size * 0.5, size)
	var strikes: int = n.strikes
	var gold := strikes >= 4
	var spoiled: bool = n.spoiled > 0.0
	Look.slip(ci, r, Look.INK if strikes > 0 else Look.FADED, Look.GOLD if gold else Look.PAPER_LIGHT, 12.0 if hot else 6.0)
	if strikes == 0: return
	var pic := Vector2(0, r.position.y + 98)
	if strikes >= 2:
		var tint := second if not gold else Look.GOLD_DARK
		Look.rosette(ci, pic, 50.0, 92.0, 16, Color(tint, 0.75), t * 0.06, 3, 1.2)
		Look.weave(ci, r.position + Vector2(12, 15), Vector2(r.end.x - 12, r.position.y + 15), 10.0, tint)
		Look.weave(ci, Vector2(r.position.x + 12, r.end.y - 15), r.end - Vector2(12, 15), 10.0, tint)
	if strikes >= 3:
		var tint := second if not gold else Look.GOLD_DARK
		Look.weave(ci, r.position + Vector2(15, 26), Vector2(r.position.x + 15, r.end.y - 26), 10.0, tint)
		Look.weave(ci, Vector2(r.end.x - 15, r.position.y + 26), r.end - Vector2(15, 26), 10.0, tint)
	if not n.done and not spoiled:
		# It isn't finished, and that is the good news: the picture is still missing.
		Look.outline(ci, Look.round_shape(pic, Vector2(52, 52)), Look.INK, 1.5)
		return
	ci.draw_circle(pic, 53.0, Look.GOLD_LIGHT if gold else Look.PAPER_LIGHT, true, -1.0, true)
	Look.outline(ci, Look.round_shape(pic, Vector2(53, 53), 40), Look.INK, 2.0)
	Vignettes.big(ci, n.id, pic, 78.0)
	var name: String = info.name
	var s := 25
	while Look.wide(Look.number, name, s) > size.x - (34 if strikes < 3 else 84): s -= 1
	Look.text(ci, Look.number, Vector2(0, r.position.y + 196), name, s, Look.INK, 1)
	var side := 26.0 if strikes < 3 else 40.0
	var words := PowerUps.words(n.id, owned)
	var small := 15
	while small > 12 and Look.body.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_CENTER, size.x - side * 2.0, small).y > r.size.y - 27 - 13 - 208: small -= 1
	Look.block(ci, Look.body, Vector2(r.position.x + side, r.position.y + 221), words, size.x - side * 2.0, small, Look.INK, true)
	var kind: String = PowerUps.RARITY[info.rarity].name
	Look.text(ci, Look.hand, Vector2(0, r.end.y - 27), kind if owned == 0 else "%s. You have %d." % [kind, owned], 15, Look.INK, 1)
	if strikes == 3 and n.thread > 0.0: _thread(ci, r, n.thread, t)
	if n.pop > 0.0: ci.draw_rect(r, Color(1, 1, 1, n.pop * 0.7))
	if spoiled: _smear(ci, r, n.id)

## A silver strip woven in and out of the paper.
static func _thread(ci: CanvasItem, r: Rect2, k: float, t: float) -> void:
	var x := r.end.x - 33.0
	var high := r.size.y * k
	var step := 26.0
	var y := 0.0
	while y < high:
		var h := minf(step * 0.62, high - y)
		var shine := 0.5 + 0.5 * sin(t * 2.4 - y * 0.03)
		ci.draw_rect(Rect2(x - 5, r.position.y + y, 10, h), Color("8d97a0").lerp(Color("f4f8fa"), shine))
		ci.draw_rect(Rect2(x - 5, r.position.y + y, 10, h), Look.INK, false, 1.0)
		y += step

## What the plate leaves when it slips.
static func _smear(ci: CanvasItem, r: Rect2, id: String) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = id.hash()
	for i in 7:
		var c := r.get_center() + Vector2(rng.randf_range(-80, 80), rng.randf_range(-120, 90))
		var blot := PackedVector2Array()
		var big := rng.randf_range(18, 52)
		for k in 18: blot.append(c + Vector2.from_angle(k * TAU / 18.0) * big * rng.randf_range(0.7, 1.15) * Vector2(1.5, 0.7))
		ci.draw_colored_polygon(blot, Look.INK)
	for i in 3: ci.draw_line(Vector2(r.position.x + 10, r.position.y + 60 + i * 90), Vector2(r.end.x - 14, r.position.y + 20 + i * 96), Color(Look.INK, 0.8), 3.0, true)

## The plate of the press, seen from above: heavy, dark, and cut back to front like every plate is.
static func plate(ci: CanvasItem, size: Vector2) -> void:
	var r := Rect2(-size * 0.5, size)
	ci.draw_rect(Rect2(r.position + Vector2(10, 14), r.size), Color(Look.INK, 0.25))
	ci.draw_rect(r, Look.INK)
	Look.hatch(ci, Look.shape_of(r.grow(-8)), 0.35, Color("5d6a66"), 5.0, 0.5)
	ci.draw_rect(r.grow(-8), Color("8d9a95"), false, 2.0)
	for p in Look.shape_of(r.grow(-20)):
		ci.draw_circle(p, 7.0, Color("8d9a95"), true, -1.0, true)
		ci.draw_line(p - Vector2(4, 2), p + Vector2(4, 2), Look.INK, 2.0, true)
	Look.rosette(ci, Vector2.ZERO, 46.0, 84.0, 16, Color("8d9a95"), 0.0, 3, 1.4)

## The same note with the lights out. `k` is how much of the hidden ink has been found.
static func under_blacklight(ci: CanvasItem, size: Vector2, n: Dictionary, k: float, near: float, t: float) -> void:
	var r := Rect2(-size * 0.5, size)
	ci.draw_rect(r, Color("15121f"))
	ci.draw_rect(r, Color(0.5, 0.4, 0.9, 0.12 + 0.35 * near), false, 2.0)
	if n.done or n.spoiled > 0.0: return
	var a := maxf(near, k)
	if a < 0.02: return
	var pic := Vector2(0, r.position.y + 98)
	var glow := Color("4dffd2")
	var warm := Color("ff5fd0")
	Look.rosette(ci, pic, 40.0, 96.0, 16, Color(glow, a), t * 0.5, 3, 2.0)
	Look.rosette(ci, pic, 70.0, 116.0, 22, Color(warm, a * 0.8), -t * 0.35, 3, 1.6)
	for i in 5:
		Look.weave(ci, Vector2(r.position.x + 24, r.position.y + 210 + i * 19), Vector2(r.end.x - 24, r.position.y + 210 + i * 19), 9.0, Color(glow if i % 2 else warm, a * 0.7), t * 3.0)
	ci.draw_rect(r.grow(-9), Color(glow, a), false, 2.0)
	if k > 0.0: Vignettes.big(ci, n.id, pic, 78.0, Color("fff7a8", k))
