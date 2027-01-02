class_name CompanyHand
extends RefCounted
## The Company's own hand, out of a good sleeve: the printer's fist, pointing at the door it would like him to take.
## It points, and when he's chosen it's a thumb up or a thumb down. OverheadView says where and when.

enum { POINTS, PLEASED, CROSS }

const TIP := 64.0                 # how far the fingertip is from the middle of the fist
const SLEEVE := Color("1d2b2a")

static var _shapes := {}

## Everything's drawn pointing right, with the sleeve coming in from the left, or `only` the hand where there's no room for it.
static func draw(ci: CanvasItem, at: Vector2, turn: float, size: float, pose: int, a := 1.0, flip := false, only := false) -> void:
	if _shapes.is_empty(): _cut()
	ci.draw_set_transform_matrix(Transform2D(turn, Vector2(size, size * (-1.0 if flip else 1.0)), 0.0, at))
	var ink := Color(Look.INK, a)
	var skin := Color(Look.PAPER_LIGHT, a)
	var edge := Color(Look.PAPER_LIGHT, 0.9 * a)
	# a rim of bare paper round all of it, so it reads on any floor
	for s in (([] if only else ["sleeve"]) + ["cuff", "fist"] + (["finger"] if pose == POINTS else ["thumb_up"])): Look.outline(ci, _shapes[s], edge, 8.0)
	if not only: _sleeve(ci, a)
	Look.fill(ci, _shapes.cuff, skin)
	Look.hatch(ci, _shapes.cuff_shade, 0.42, ink, 3.2, 1.35)
	Look.outline(ci, _shapes.cuff, ink, 2.6)
	Look.disc(ci, Vector2(-44, 9), 5.4, ink)                          # a cufflink. It's a coin
	Look.disc(ci, Vector2(-44, 9), 4.0, Color(Look.GOLD, a))
	if pose != POINTS:
		Look.fill(ci, _shapes.thumb_up, skin)
		Look.hatch(ci, _shapes.thumb_shade, 0.42, ink, 3.2, -0.2)
		Look.outline(ci, _shapes.thumb_up, ink, 2.8)
		Look.thread(ci, _shapes.thumb_nail, ink, 1.6)
	Look.fill(ci, _shapes.fist, skin)
	Look.hatch(ci, _shapes.fist_shade, 0.46, ink, 3.2, -0.9)
	Look.outline(ci, _shapes.fist, ink, 2.8)
	if pose == POINTS:
		Look.fill(ci, _shapes.finger, skin)
		Look.hatch(ci, _shapes.finger_shade, 0.42, ink, 3.2, -0.9)
		Look.outline(ci, _shapes.finger, ink, 2.8)
		Look.thread(ci, _shapes.nail, ink, 1.6)
		for x in [14.0, 34.0]: Look.thread(ci, PackedVector2Array([Vector2(x, -13), Vector2(x + 1.5, -9.5)]), ink, 1.5)
	for c in _shapes.curls if pose == POINTS else _shapes.curls_shut:
		Look.fill(ci, c, skin)
		Look.outline(ci, c, ink, 2.4)
	if pose == POINTS:
		Look.fill(ci, _shapes.thumb, skin)
		Look.outline(ci, _shapes.thumb, ink, 2.6)
	ci.draw_set_transform(Vector2.ZERO)

static func _sleeve(ci: CanvasItem, a: float) -> void:
	Look.fill(ci, _shapes.sleeve, Color(SLEEVE, a))
	for i in 6: Look.thread(ci, PackedVector2Array([Vector2(-58, -20 + i * 9.0), Vector2(-112 - 7 * (i % 3), -21 + i * 9.5)]), Color(Look.PAPER_LIGHT, 0.55 * a), 1.2)      # a pinstripe
	Look.outline(ci, _shapes.sleeve, Color(Look.INK, a), 2.6)
	for i in 3: Look.disc(ci, Vector2(-64, 9 + i * 7), 2.0, Color(Look.PAPER_LIGHT, 0.8 * a))

static func _cut() -> void:
	_shapes.sleeve = PackedVector2Array([Vector2(-56, -27), Vector2(-56, 31), Vector2(-98, 33), Vector2(-124, 27), Vector2(-112, 20), Vector2(-130, 11), Vector2(-114, 3), Vector2(-132, -8), Vector2(-114, -14), Vector2(-122, -24), Vector2(-96, -28)])
	_shapes.cuff = _soft([Vector2(-58, -23), Vector2(-36, -22), Vector2(-33, 2), Vector2(-36, 27), Vector2(-58, 28)], 0.18)
	_shapes.cuff_shade = _soft([Vector2(-57, 14), Vector2(-35, 14), Vector2(-36, 26), Vector2(-57, 27)], 0.1)
	_shapes.fist = _soft([Vector2(-37, -15), Vector2(-20, -19), Vector2(2, -17), Vector2(14, -8), Vector2(16, 12), Vector2(10, 27), Vector2(-10, 30), Vector2(-28, 25), Vector2(-37, 19)], 0.5)
	_shapes.fist_shade = _soft([Vector2(-34, 12), Vector2(-12, 17), Vector2(2, 14), Vector2(4, 27), Vector2(-10, 28), Vector2(-30, 22)], 0.4)
	_shapes.finger = _soft([Vector2(-8, -16), Vector2(16, -14), Vector2(38, -13), Vector2(57, -11), Vector2(64, -5), Vector2(58, 2), Vector2(38, 3), Vector2(14, 4), Vector2(-6, 3)], 0.5)
	_shapes.finger_shade = _soft([Vector2(6, -3), Vector2(36, -3), Vector2(56, -3), Vector2(56, 1), Vector2(36, 2), Vector2(8, 3)], 0.3)
	_shapes.nail = PackedVector2Array([Vector2(61, -9), Vector2(54, -9.5), Vector2(51, -6), Vector2(54, -3), Vector2(62, -3.5)])
	_shapes.thumb = _soft([Vector2(-26, -14), Vector2(-12, -21), Vector2(6, -20), Vector2(20, -15), Vector2(24, -9), Vector2(17, -6), Vector2(2, -8), Vector2(-14, -4)], 0.5)
	_shapes.thumb_up = _soft([Vector2(-26, -8), Vector2(-20, -24), Vector2(-15, -42), Vector2(-12, -56), Vector2(-4, -62), Vector2(4, -56), Vector2(4, -40), Vector2(2, -26), Vector2(8, -10), Vector2(-10, 0)], 0.5)
	_shapes.thumb_shade = _soft([Vector2(-20, -14), Vector2(-14, -34), Vector2(-10, -50), Vector2(-7, -40), Vector2(-9, -24), Vector2(-10, -8)], 0.4)
	_shapes.thumb_nail = PackedVector2Array([Vector2(-7, -58), Vector2(-7.5, -51), Vector2(-3.5, -48), Vector2(1, -51), Vector2(1, -57)])
	_shapes.curls = [0, 1, 2].map(func(i): return _soft([Vector2(-5 - i, 4 + i * 9), Vector2(10 - i, 3 + i * 9), Vector2(18 - i * 2, 7 + i * 9), Vector2(16 - i * 2, 12 + i * 9), Vector2(4 - i, 13 + i * 9), Vector2(-6 - i, 12 + i * 9)], 0.5))
	_shapes.curls_shut = [0, 1, 2, 3].map(func(i): return _soft([Vector2(-7 - i, -13 + i * 11), Vector2(10 - i, -14 + i * 11), Vector2(20 - i, -9 + i * 11), Vector2(18 - i, -3 + i * 11), Vector2(4 - i, -2 + i * 11), Vector2(-8 - i, -3 + i * 11)], 0.5))

## A line with no corners through these points: an engraver doesn't lift the tool.
static func _soft(pts: Array, pull: float) -> PackedVector2Array:
	var c := Curve2D.new()
	c.bake_interval = 2.0
	var n := pts.size()
	for i in n + 1:
		var way: Vector2 = (pts[(i + 1) % n] - pts[(i + n - 1) % n]) * pull * 0.5
		c.add_point(pts[i % n], -way, way)
	var out := c.get_baked_points()
	out.resize(out.size() - 1)
	return out
