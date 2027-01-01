class_name LifeClock
extends RefCounted
## His life, up on the wall where you can watch it go. The hand goes round once for every year, a month at a
## time, for as long as he's in the building, and stops when he leaves. His age is in the middle, and the
## years he has spent on this visit mount up beside it.

const AT := Vector2(640, 84)
const R := 64.0
const MONTHS := "JFMAMJJASOND"

var years := 0                    # gone by since he came in
var _month := -1
var _t := 9.0                     # since the hand last moved
var _struck := 9.0                # since a year last went by
var _in := 0.0
var _tock := false

func start(sim: FloorSim) -> void:
	years = 0
	_month = int(sim.clock * 12.0)
	_t = 9.0
	_struck = 9.0
	_in = 0.0

func strike(n: int) -> void:
	years = n
	_struck = 0.0

func advance(dt: float, sim: FloorSim, sound: Sound) -> void:
	_in = minf(1.0, _in + dt * 2.2)
	_t += dt
	_struck += dt
	var month := int(sim.clock * 12.0)
	if month == _month: return
	_month = month
	_t = 0.0
	_tock = not _tock
	sound.tock(_tock, 1.0 - (sim.years_left - sim.clock) / 4.0)

## `age` is what he was when he came in, and `last` is the age you're waiting for.
func draw(ci: CanvasItem, sim: FloorSim, age: int, last: int) -> void:
	var fast := sim.ageing() > 1.0 and not sim.over
	var bang := exp(-_struck * 7.0) * cos(_struck * 24.0) if _struck < 1.5 else 0.0
	var at := AT + Vector2(0, -190.0 * pow(1.0 - _in, 3.0))
	ci.draw_set_transform(at, 0.02 * bang, Vector2.ONE * (1.0 + 0.09 * absf(bang)))
	Look.hatch(ci, Look.round_shape(Vector2(6, 8), Vector2.ONE * (R + 9.0), 48), 0.5, Color(Look.INK, 0.7), 3.0, -0.5)
	Deco.fins(ci, R + 7.0, Look.OXBLOOD if fast else Look.INK, Look.PAPER_LIGHT)
	ci.draw_circle(Vector2.ZERO, R + 9.0, Look.OXBLOOD if fast else Look.INK, true, -1.0, true)
	ci.draw_circle(Vector2.ZERO, R + 5.0, Look.PAPER_LIGHT, true, -1.0, true)
	ci.draw_circle(Vector2.ZERO, R + 3.0, Look.INK, true, -1.0, true)
	ci.draw_circle(Vector2.ZERO, R + 1.5, Look.PAPER_LIGHT, true, -1.0, true)
	# The hand sticks, then jumps. A new year starts at the top.
	var month := _month % 12
	var hand := month - exp(-_t * 16.0) * cos(_t * 34.0)
	if sim.clock >= sim.years_left: hand = 12.0 * minf(1.0, _t * 9.0) - (12.0 if _t * 9.0 >= 1.0 else 1.0)
	var turn := hand / 12.0 * TAU - PI * 0.5
	if hand > 0.05: ci.draw_colored_polygon(_slice(31.0, R - 13.0, -PI * 0.5, turn), Look.COURIER)
	for i in 12:
		var way := Vector2.from_angle(i / 12.0 * TAU - PI * 0.5)
		ci.draw_line(way * (R - 13.0), way * (R - 9.0 if i % 3 else R - 5.0), Look.INK, 1.5, true)
		var mid := Vector2.from_angle((i + 0.5) / 12.0 * TAU - PI * 0.5) * (R - 6.0)
		Look.text(ci, Look.head, mid + Vector2(0, 4), MONTHS[i], 11, Look.INK, 1)
	var way := Vector2.from_angle(turn)
	var across := way.orthogonal()
	ci.draw_colored_polygon(PackedVector2Array([way * 26.0 + across * 3.5, way * (R - 16.0) + across * 2.0, way * (R - 8.0), way * (R - 16.0) - across * 2.0, way * 26.0 - across * 3.5]), Look.INK)
	ci.draw_circle(Vector2.ZERO, 31.0, Look.INK, true, -1.0, true)
	ci.draw_circle(Vector2.ZERO, 28.5, Look.PAPER_LIGHT, true, -1.0, true)
	Look.text(ci, Look.number, Vector2(0, 13), str(age + years), 36 + int(10.0 * maxf(0.0, 1.0 - _struck * 3.0)), Look.INK, 1)
	ci.draw_set_transform(at)
	var left := last - age - years
	var words: String = Story.to_go(left, last)
	var wide := Look.wide(Look.hand, words, 18) + 28.0
	Look.slip(ci, Rect2(-wide * 0.5, R + 3.0, wide, 27), Look.INK, Look.PAPER_LIGHT, 3.0)
	Look.text(ci, Look.hand, Vector2(0, R + 22.0), words, 18, Look.OXBLOOD if left <= 2 else Look.INK, 1)
	if years > 0:
		var size := 46 + int(22.0 * maxf(0.0, 1.0 - _struck * 3.5))
		var n := "+%d" % years
		_on_picture(ci, Look.number, Vector2(R + 24.0, 14), n, size, Look.COURIER)
		_on_picture(ci, Look.head, Vector2(R + 30.0 + Look.wide(Look.number, n, size), 14), "year" if years == 1 else "years", 20, Look.COURIER)
	if fast:
		var n := "x%d" % roundi(sim.ageing())
		_on_picture(ci, Look.number, Vector2(-R - 24.0 - Look.wide(Look.number, n, 38), 14), n, 38, Look.OXBLOOD)
	ci.draw_set_transform(Vector2.ZERO)

static func _on_picture(ci: CanvasItem, font: Font, at: Vector2, s: String, size: int, color: Color) -> void:
	ci.draw_string_outline(font, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 12, Look.PAPER_LIGHT)
	Look.text(ci, font, at, s, size, color)

## A slice of a ring.
static func _slice(near: float, far: float, from: float, to: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := maxi(2, int((to - from) / 0.12) + 1)
	for i in n + 1: out.append(Vector2.from_angle(lerpf(from, to, float(i) / n)) * far)
	for i in n + 1: out.append(Vector2.from_angle(lerpf(to, from, float(i) / n)) * near)
	return out
