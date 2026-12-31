class_name ScratchCard
extends Control
## The one cheerful thing in the building. He finds it in his jacket when he's down to nothing, and
## everything stops while he does it. Printed in three colors by somebody cheaper than us, and none of
## them quite lined up.

const SIZE := Vector2(470, 236)
const HOT := Color("ef4d8a")
const SKY := Color("2fa9d6")
const SUN := Color("ffd23c")
const DARK := Color("2a2030")
const FOIL := Color("b7bcc0")
const PANEL := 104.0

var game: Node
static var _card: ArrayMesh
var _panels: Array = []
var _prize := 0
var _up := 0.0                    # how much of it has come out of his pocket
var _gone := 0.0
var _over := false
var _hit := [9.0, 9.0, 9.0]       # seconds since each one was uncovered
var _begun := -1
var _crumbs: Array[Dictionary] = []

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false

func open(panels: Array, prize: int) -> void:
	_panels = panels
	_prize = prize
	_up = 0.0
	_gone = 0.0
	_over = false
	_begun = -1
	_hit = [9.0, 9.0, 9.0]
	_crumbs.clear()
	visible = true

func uncovered(i: int) -> void: _hit[i] = 0.0
func finish() -> void: _over = true

func _process(delta: float) -> void:
	if not visible: return
	if game.sim == null or game.phase != game.Phase.WATCH and not _over: visible = false
	if game.paused: return
	_up = minf(1.0, _up + delta * 2.4)
	for i in 3: _hit[i] += delta
	for c in _crumbs:
		c.v.y += 900.0 * delta
		c.p += c.v * delta
	if _over:
		_gone += delta * (0.9 if _prize > 0 else 2.0)
		if _gone >= 1.0: visible = false
	var s := _scraping()
	if s >= 0:
		if _begun != s:
			_begun = s
			game.sound.scratch(s)
		if randf() < 0.5: _crumbs.append({"p": _tip(s) + Vector2(randf_range(-8, 8), 0), "v": Vector2(randf_range(-60, 60), randf_range(-140, -20)), "r": randf_range(1.2, 3.0)})
	queue_redraw()

## How much of panel `i` he has got through, 0 to 1. The last one takes him as long as the first two.
func _done(i: int) -> float:
	if _over or _hit[i] < 9.0: return 1.0
	if game.sim == null or game.sim.card.is_empty(): return 0.0
	var ends: float = Defs.CARD_SHOWS[i]
	var starts: float = ends - (0.55 if i < 2 else 1.35)
	return clampf((game.sim.card.t - starts) / (ends - starts), 0.0, 1.0) * 0.86

func _scraping() -> int:
	for i in 3: if _done(i) > 0.0 and _done(i) < 0.86: return i
	return -1

func _panel_at(i: int) -> Vector2: return Vector2((i - 1) * (PANEL + 24.0), 26)

## Where the edge of his coin is, going down the panel from side to side.
func _tip(i: int) -> Vector2:
	var k := _done(i) / 0.86
	return _panel_at(i) + Vector2(sin(k * 26.0) * PANEL * 0.42, lerpf(-PANEL * 0.48, PANEL * 0.48, k))

func _draw() -> void:
	var rise := 1.0 - pow(1.0 - _up, 3.0)
	var fall := _gone * _gone * 420.0 if _prize == 0 else -_gone * _gone * 40.0
	var fade := 1.0 if _prize == 0 else clampf(3.0 - _gone * 3.0, 0.0, 1.0)
	modulate.a = fade
	var win: float = maxf(0.0, 1.0 - _hit[2] * 1.4) if _prize > 0 else 0.0
	draw_set_transform(Vector2(640, 566 + 340.0 * (1.0 - rise) + fall), -0.05 + 0.10 * _gone, Vector2.ONE * (1.0 + 0.10 * win))
	if _card == null: _print_card()
	draw_mesh(_card, null)
	var title: String = Story.UI.get("card_title", "Three of a Kind")
	Look.text(self, Look.number, Vector2(3, -SIZE.y * 0.5 + 46), title, 38, SKY, 1)
	Look.text(self, Look.number, Vector2(-1, -SIZE.y * 0.5 + 43), title, 38, HOT, 1)
	for i in 3: _window(i)
	Look.text(self, Look.body, Vector2(0, SIZE.y * 0.5 - 9), Story.UI.get("card_small", "Not a loan. Printed by The Company."), 14, DARK, 1)
	var s := _scraping()
	if s >= 0: _coin_in_hand(_tip(s))
	for c in _crumbs: draw_circle(c.p, c.r, FOIL.darkened(0.15))
	if _prize > 0 and _over:
		Look.text(self, Look.number, Vector2(2, 58 - 60 * _gone), "+%d" % _prize, 104, DARK, 1)
		Look.text(self, Look.number, Vector2(-3, 53 - 60 * _gone), "+%d" % _prize, 104, HOT, 1)
	draw_set_transform(Vector2.ZERO)

## The card itself, printed once: perforated at both ends where it was torn off the strip, with a sunburst
## that missed its mark.
static func _print_card() -> void:
	var r := Rect2(-SIZE * 0.5, SIZE)
	var edge := PackedVector2Array()
	for i in 16: edge.append(Vector2(r.end.x + (3.0 if i % 2 else -3.0), lerpf(r.position.y, r.end.y, i / 15.0)))
	for i in 16: edge.append(Vector2(r.position.x + (3.0 if i % 2 else -3.0), lerpf(r.end.y, r.position.y, i / 15.0)))
	var s := Look.Sheet.new()
	var under := PackedVector2Array()
	for p in edge: under.append(p + Vector2(9, 11))
	s.poly(under, Color(Look.INK, 0.45))
	s.poly(edge, SUN)
	for i in 18:
		var a := i * TAU / 18.0 + 0.04
		var ray := PackedVector2Array([Vector2(3, 22), Vector2(3, 22) + Vector2.from_angle(a) * 420.0, Vector2(3, 22) + Vector2.from_angle(a + TAU / 36.0) * 420.0])
		for piece in Geometry2D.intersect_polygons(ray, edge): s.poly(piece, Color("ffb52e"))
	edge.append(edge[0])
	s.line(edge, DARK, 2.0)
	_card = s.mesh()

func _window(i: int) -> void:
	var c := _panel_at(i)
	var bump := 1.0 + 0.14 * maxf(0.0, 1.0 - _hit[i] * 5.0)
	var r := Rect2(c - Vector2.ONE * PANEL * 0.5 * bump, Vector2.ONE * PANEL * bump)
	draw_rect(Rect2(r.position + Vector2(3, 3), r.size), SKY)
	draw_rect(r, Color("fffaf0"))
	var k := _done(i)
	if k > 0.0: _thing(_panels[i], c, PANEL * 0.78 * bump)
	# The foil comes off in slanting strokes, so you see a slice of it before you know what it is.
	if k < 1.0:
		var strokes := 9
		var foil := Look.Sheet.new()
		for q in strokes:
			var part := clampf(k * strokes - q, 0.0, 1.0)
			if part >= 1.0: continue
			var y0 := r.position.y + r.size.y * q / strokes
			var y1 := r.position.y + r.size.y * (q + 1) / strokes + 0.6
			var from := part if q % 2 == 0 else 0.0
			var to := 1.0 if q % 2 == 0 else 1.0 - part
			var x0 := lerpf(r.position.x, r.end.x, from)
			var x1 := lerpf(r.position.x, r.end.x, to)
			if x1 - x0 < 6.0: continue
			var nick := 4.0 if part > 0.0 else 0.0
			foil.poly(PackedVector2Array([Vector2(x0 + (nick if q % 2 == 0 else 0.0), y0), Vector2(x1 - (nick if q % 2 else 0.0), y0), Vector2(x1, y1), Vector2(x0, y1)]), FOIL if q % 2 else FOIL.lightened(0.10))
		foil.print_on(self)
		if k <= 0.0: Look.text(self, Look.number, c + Vector2(0, 17), "?", 48, FOIL.darkened(0.28), 1)
	draw_rect(r, DARK, false, 2.5)

## His thumb and a coin, which is his last one.
func _coin_in_hand(p: Vector2) -> void:
	var skin := Courier3D.SKIN
	var arm := PackedVector2Array([p + Vector2(10, 6), p + Vector2(34, -4), p + Vector2(120, 80), p + Vector2(200, 260), p + Vector2(110, 270), p + Vector2(54, 104)])
	draw_colored_polygon(arm, Look.COURIER)
	Look.outline(self, arm, Look.INK, 2.0)
	var thumb := Look.round_shape(p + Vector2(28, 16), Vector2(30, 19), 24)
	draw_colored_polygon(thumb, skin)
	Look.outline(self, thumb, Look.INK, 2.0)
	Look.coin(self, p, 17.0)
	var finger := Look.round_shape(p + Vector2(24, -8), Vector2(24, 10), 20)
	draw_colored_polygon(finger, skin)
	Look.outline(self, finger, Look.INK, 2.0)

## His own things, in two colors and a black that never quite meet.
func _thing(what: String, c: Vector2, s: float) -> void:
	var off := Vector2(4, 3)
	var ink := maxf(2.0, s * 0.05)
	var at := func(x: float, y: float) -> Vector2: return c + Vector2(x, y) * s
	match what:
		"bike":
			for x in [-0.27, 0.27]:
				draw_circle(at.call(x, 0.18) + off, 0.20 * s, Color(SKY, 0.65), true, -1.0, true)
				draw_arc(at.call(x, 0.18), 0.20 * s, 0, TAU, 28, DARK, ink, true)
			draw_polyline(PackedVector2Array([at.call(-0.27, 0.18), at.call(-0.10, -0.12), at.call(0.18, -0.12), at.call(-0.02, 0.18), at.call(-0.27, 0.18)]), HOT, ink * 1.5, true)
			draw_polyline(PackedVector2Array([at.call(-0.02, 0.18), at.call(-0.13, -0.20)]), HOT, ink * 1.5, true)
			draw_polyline(PackedVector2Array([at.call(0.27, 0.18), at.call(0.16, -0.24), at.call(0.29, -0.28)]), DARK, ink, true)
			draw_line(at.call(-0.21, -0.22), at.call(-0.05, -0.21), DARK, ink * 1.7, true)
		"pan":
			draw_circle(at.call(-0.12, 0.04) + off, 0.27 * s, Color(HOT, 0.8), true, -1.0, true)
			draw_arc(at.call(-0.12, 0.04), 0.27 * s, 0, TAU, 32, DARK, ink, true)
			draw_line(at.call(0.13, -0.09), at.call(0.42, -0.25), DARK, ink * 2.2, true)
			draw_circle(at.call(-0.14, 0.05), 0.14 * s, Color("fffaf0"), true, -1.0, true)
			draw_circle(at.call(-0.12, 0.03) + off * 0.5, 0.07 * s, SUN, true, -1.0, true)
		"keys":
			draw_arc(at.call(-0.02, -0.24) + off, 0.14 * s, 0, TAU, 28, SKY, ink * 1.6, true)
			draw_arc(at.call(-0.02, -0.24), 0.14 * s, 0, TAU, 28, DARK, ink, true)
			for q in [[-0.5, HOT], [0.35, SKY]]:
				var d := Vector2.from_angle(PI * 0.5 + q[0]) * s
				var root: Vector2 = at.call(-0.02, -0.12)
				draw_line(root + off, root + d * 0.44 + off, q[1], ink * 2.4, true)
				draw_line(root, root + d * 0.44, DARK, ink, true)
				for t in [0.30, 0.42]: draw_line(root + d * t, root + d * t + d.orthogonal() * 0.13, DARK, ink, true)
		"scissors":
			for q in [-1.0, 1.0]:
				draw_circle(at.call(0.16 * q, 0.27) + off, 0.13 * s, Color(HOT if q < 0 else SKY, 0.8), true, -1.0, true)
				draw_circle(at.call(0.16 * q, 0.27), 0.065 * s, Color("fffaf0"), true, -1.0, true)
				draw_arc(at.call(0.16 * q, 0.27), 0.13 * s, 0, TAU, 24, DARK, ink, true)
				draw_colored_polygon(PackedVector2Array([at.call(0.10 * q, 0.17), at.call(-0.20 * q, -0.40), at.call(-0.06 * q, -0.02)]), DARK)
			draw_circle(at.call(0, 0.0), 0.035 * s, SUN, true, -1.0, true)
		_:                  # mug
			draw_arc(at.call(0.20, 0.08), 0.14 * s, -PI * 0.5, PI * 0.5, 16, DARK, ink * 1.4, true)
			draw_rect(Rect2(at.call(-0.28, -0.14) + off, Vector2(0.46, 0.46) * s), Color(SKY, 0.85))
			draw_rect(Rect2(at.call(-0.28, -0.14), Vector2(0.46, 0.46) * s), DARK, false, ink)
			draw_line(at.call(-0.20, 0.10) + off, at.call(0.10, 0.10) + off, HOT, ink * 2.4)
			for x in [-0.16, 0.04]: draw_polyline(PackedVector2Array([at.call(x, -0.20), at.call(x + 0.06, -0.27), at.call(x, -0.34), at.call(x + 0.06, -0.42)]), DARK, ink * 0.8, true)
