class_name LifeClock
extends RefCounted
## His life, up on the wall where you can watch it go. The hand goes round once for every year, a month at a
## time, for as long as he's in the building, and stops when he leaves. His age is in the middle, and the
## years he has spent on this visit mount up beside it.

const AT := Vector2(640, 84)
const R := 64.0
const STRESS_AT := Vector2(418, 84)          # the middle of the slip that says what stress would cost him
const MONTHS := "JFMAMJJASOND"

var years := 0                    # gone by since he came in
var _month := -1
var _t := 9.0                     # since the hand last moved
var _struck := 9.0                # since a year last went by
var _in := 0.0
var _tock := false
var _left := 0.0                  # how much of the stress slip has run down, eased: 1 = he's only just come in
var _would := 0                   # the years on it, and since that last changed
var _fell := 9.0
var _stress := 0                  # years it has cost him, and since when
var _hit := 9.0

func start(sim: FloorSim) -> void:
	years = 0
	_month = int(sim.clock * 12.0)
	_t = 9.0
	_struck = 9.0
	_in = 0.0
	_left = 1.0
	_would = sim.stress()
	_fell = 9.0
	_stress = 0
	_hit = 9.0

## His money ran out early enough for it to cost him years.
func stressed(n: int) -> void:
	_stress = n
	_hit = 0.0

func strike(n: int) -> void:
	years = n
	_struck = 0.0

func advance(dt: float, sim: FloorSim, sound: Sound) -> void:
	_in = minf(1.0, _in + dt * 2.2)
	_t += dt
	_struck += dt
	_fell += dt
	_hit += dt
	if not sim.over:
		if sim.stress() != _would:
			_would = sim.stress()
			_fell = 0.0
			sound.play("tick", -5.0, 1.7)
		_left = move_toward(_left, 0.0 if sim.at_gate() else 1.0 - sim.t / Defs.STRESS[-1][0], dt * 2.0)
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
	_draw_stress(ci, sim)

## What he'd lose to financial stress if his money ran out now, on a slip beside the clock. The strip along the bottom is how long
## that lasts: it's in three pieces, and every piece that runs out makes it less. If it happens, the slip goes red and lands on the clock.
func _draw_stress(ci: CanvasItem, sim: FloorSim) -> void:
	var landed := _hit < 9.0
	if not landed and (_left <= 0.0 or sim.over): return
	if landed and _hit > 3.2: return
	var k := smoothstep(0.0, 0.16, _hit) if landed else 0.0
	var fade := 1.0 - smoothstep(2.6, 3.2, _hit) if landed else smoothstep(0.0, 0.03, _left)
	var at := STRESS_AT + Vector2(26.0 * k, -190.0 * pow(1.0 - _in, 3.0))
	var grow := 1.0 + (0.30 * k + 0.25 * exp(-_hit * 9.0) * cos(_hit * 26.0) if landed else 0.14 * maxf(0.0, 1.0 - _fell * 4.0))
	ci.draw_set_transform(at, 0.05 * k, Vector2.ONE * grow)
	var n := _stress if landed else _would
	var ink := Color(Look.PAPER_LIGHT if landed else Look.INK, fade)
	var r := Rect2(-75, -41, 150, 82) if not landed else Rect2(-72, -32, 144, 62)
	Look.hatch(ci, Look.shape_of(Rect2(r.position + Vector2(4, 4), r.size)), 0.5, Color(Look.INK, 0.7 * fade), 3.0, -0.5)
	ci.draw_rect(r, Color(Look.OXBLOOD if landed else Look.PAPER_LIGHT, fade))
	ci.draw_rect(r, Color(Look.INK, fade), false, 1.6)
	ci.draw_rect(r.grow(-3.5), Color(ink, 0.5 * fade), false, 1.0)
	Look.text(ci, Look.hand, Vector2(0, r.position.y + 18), Story.UI.stress, 15, ink, 1)
	var big := "+%d" % n
	var past: String = Story.UI.stress_years[0 if n == 1 else 1]
	var wide := Look.wide(Look.number, big, 30) + 5.0 + Look.wide(Look.head, past, 17)
	var y := r.position.y + 46.0
	Look.text(ci, Look.number, Vector2(-wide * 0.5, y), big, 30, ink if landed else Color(Look.OXBLOOD, fade))
	Look.text(ci, Look.head, Vector2(wide * 0.5, y - 1), past, 17, ink, 2)
	if not landed:
		Look.text(ci, Look.hand, Vector2(0, 22), Story.UI.stress_if, 14, ink, 1)
		var bar := Rect2(-64, 28, 128, 6)
		var last: float = Defs.STRESS[-1][0]
		ci.draw_rect(Rect2(bar.position, Vector2(bar.size.x * _left, bar.size.y)), Color(Look.OXBLOOD, fade))
		ci.draw_rect(bar, ink, false, 1.0)
		for s in Defs.STRESS.slice(0, -1): ci.draw_line(Vector2(bar.position.x + bar.size.x * (1.0 - s[0] / last), bar.position.y - 2), Vector2(bar.position.x + bar.size.x * (1.0 - s[0] / last), bar.end.y + 2), ink, 1.5)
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
