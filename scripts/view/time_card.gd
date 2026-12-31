class_name TimeCard
extends RefCounted
## On a Hold he's paid for the hours he works: a hole in his card for every door he gets through, and the
## years that would go in his packet if he dropped right now. If he gets to the gate, it's all void.

const CARD := Rect2(262, -6, 116, 150)
const BUFF := Color("ecd9a6")

var up := false                   # there's one hanging there today
var years := 0
var _holes := 0
var _boxes := 8
var _t := 9.0                     # since the clock last bit it
var _void := -1.0                 # since it stopped being worth anything
var _in := 0.0
var _name := ""

func start(sim: FloorSim, name_of: String, hangs: bool) -> void:
	up = hangs
	years = sim.wage_now()
	_holes = 0
	_boxes = 16 if sim.has("queue") > 0 else 8
	_t = 9.0
	_void = -1.0
	_in = 0.0
	_name = name_of.trim_prefix("The ")

func punch(n: int) -> void:
	years = n
	_holes += 1
	_t = 0.0

func spoil() -> bool:
	if _void >= 0.0 or not up: return false
	_void = 0.0
	return true

func advance(dt: float) -> void:
	_in = minf(1.0, _in + dt * 2.4)
	_t += dt
	if _void >= 0.0: _void += dt

func draw(ci: CanvasItem) -> void:
	if not up: return
	var bite := exp(-_t * 9.0) * cos(_t * 26.0)
	ci.draw_set_transform(CARD.position + Vector2(0, -160.0 * pow(1.0 - _in, 3.0) - 12.0 * bite), 0.0, Vector2.ONE)
	var r := Rect2(Vector2.ZERO, CARD.size)
	Look.hatch(ci, Look.shape_of(Rect2(Vector2(5, 0), r.size + Vector2(0, 5))), 0.5, Color(Look.INK, 0.6), 3.0, -0.5)
	var shape := PackedVector2Array([Vector2(0, 0), Vector2(r.end.x, 0), Vector2(r.end.x, r.end.y - 12), Vector2(r.end.x - 12, r.end.y), Vector2(0, r.end.y)])
	ci.draw_colored_polygon(shape, BUFF)
	Look.outline(ci, shape, Look.INK, 1.5)
	Look.text(ci, LetterView.HANDS[""], Vector2(10, 30), _name, 20, Packet.PENCIL)
	ci.draw_line(Vector2(8, 37), Vector2(r.end.x - 8, 37), Color(Look.INK, 0.5), 1.0)
	var across := 4 if _boxes == 8 else 8
	var wide := (r.size.x - 18.0) / across
	for i in _boxes:
		@warning_ignore("integer_division")
		var b := Rect2(9 + i % across * wide, 43 + i / across * 21.0, wide, 21)
		ci.draw_rect(b, Color(Look.INK, 0.4), false, 1.0)
		if i >= _holes: continue
		var fresh := clampf(1.0 - _t * 5.0, 0.0, 1.0) if i == _holes - 1 else 0.0
		var hole := Rect2(b.get_center() - Vector2(minf(6.0, wide * 0.32), 5), Vector2(minf(12.0, wide * 0.64), 10)).grow(3.0 * fresh)
		ci.draw_rect(hole, Look.INK)
		if fresh > 0.0 or _t < 0.6 and i == _holes - 1:      # the bit of card that falls out
			ci.draw_rect(Rect2(hole.position + Vector2(6.0 * _t * 20.0, -40.0 * _t + 420.0 * _t * _t), Vector2(9, 8)), BUFF.darkened(0.08))
	var gone := _void >= 0.0
	var ink := Color(Look.INK, 0.35 if gone else 1.0)
	var size := (42 if years < 10 else 34) + int(12.0 * maxf(0.0, 1.0 - _t * 3.0))
	var words := "+%d" % years
	var w := Look.wide(Look.number, words, size)
	var tail := "year" if years == 1 else "years"
	var x := (r.size.x - w - 5.0 - Look.wide(Look.head, tail, 15)) * 0.5
	Look.text(ci, Look.number, Vector2(x, 129), words, size, ink)
	Look.text(ci, Look.head, Vector2(x + w + 5, 129), tail, 15, ink)
	if gone:
		var k := 1.0 + 1.2 * maxf(0.0, 1.0 - _void * 7.0)
		ci.draw_set_transform(CARD.position + Vector2(r.size.x * 0.5, 84), -0.24, Vector2.ONE * k)
		ci.draw_rect(Rect2(-46, -21, 92, 42), Color(BUFF, 0.8))
		ci.draw_rect(Rect2(-46, -21, 92, 42), Look.OXBLOOD, false, 3.5)
		Look.text(ci, Look.number, Vector2(0, 11), "VOID", 31, Look.OXBLOOD, 1)
	ci.draw_set_transform(Vector2.ZERO)
