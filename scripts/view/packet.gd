class_name Packet
extends Control
## His wages, held back. A brown packet with his name typed on it, clipped to the Bait slip, that gets
## fatter with every Hold until the flap won't shut. The small buttons beside it put a year in, or take one
## back out.

signal stuffed
signal unstuffed

const KRAFT := Color("c0935c")
const KRAFT_DARK := Color("9c7340")
const PENCIL := Color("3a2f28")

var game: Node
var add: Ticket
var back: Ticket
var _shown := 0.0                 # years on the front, on their way to the real number
var _bump := 0.0
var _flying: Array[Dictionary] = []
var _heard := 0
var _in := 0.0                    # 1 = it's here; it slides in with the Bait slip

## A slip with a word at one end and what it costs at the other.
class Tag extends Ticket:
	func _draw() -> void:
		var ink := Color(Look.INK, 0.42 if disabled else 1.0)
		var r := Rect2(Vector2(0, -3.0 * _up), size)
		Look.slip(self, r, ink, Look.PAPER_LIGHT, 4.0 + 3.0 * _up)
		var y := r.position.y + size.y * 0.5 + 6.0
		Look.text(self, Look.head, Vector2(12, y), big, 18, ink)
		Look.text(self, Look.number, Vector2(size.x - 11, y), str(price), 19, ink, 2)
		Look.coin(self, Vector2(size.x - 22 - Look.wide(Look.number, str(price), 19), y - 6), 8)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add = Tag.new(Story.UI.add_year, Rect2(988, 495, 154, 36))
	back = Tag.new((Story.UI.add_year as String).replace("+", "\u2212"), Rect2(988, 455, 154, 34))
	for b in [add, back]: add_child(b)
	add.pressed.connect(func(): stuffed.emit())
	back.pressed.connect(func(): unstuffed.emit())

## Coming back from an attempt: it still shows what it held before, and then the wages go in.
func open(was: int, coins: int) -> void:
	_shown = was
	_heard = was
	_in = 0.0
	_flying.clear()
	for i in mini(coins, 24): _flying.append({"t": -0.75 - i * 0.045, "p": Vector2(790 + (i * 37) % 60, 640 - (i * 53) % 40)})

func bump() -> void: _bump = 1.0

func advance(delta: float, here: bool, run: RunState) -> void:
	visible = here
	if not here: return
	_in = minf(1.0, _in + delta * 2.6)
	_bump = maxf(0.0, _bump - delta * 3.0)
	for i in range(_flying.size() - 1, -1, -1):
		var c := _flying[i]
		c.t += delta * 1.9
		if c.t < 1.0: continue
		_flying.remove_at(i)
		_bump = maxf(_bump, 0.4)
	if _flying.is_empty():
		if _shown > run.packet and _in >= 1.0:       # it goes out all at once
			if _heard - run.packet > 1: game.sound.play("packet_gone")
			_shown = run.packet
			_heard = run.packet
			_bump = 1.0
		elif _shown < run.packet: _shown = move_toward(_shown, run.packet, delta * 7.0)
	if roundi(_shown) != _heard:
		_heard = roundi(_shown)
		_bump = 1.0
		game.sound.packet(_heard)
	position.x = 330.0 * pow(1.0 - _in, 3.0)
	add.price = run.stuff_cost()
	add.visible = run.may_stuff()
	add.disabled = not run.can_stuff()
	back.visible = run.can_unstuff()
	if back.visible: back.price = run.stuffed[-1]
	queue_redraw()

func at() -> Rect2: return Rect2(1152, 430, 112, 118)
func covers(p: Vector2) -> bool: return visible and (at().has_point(p) or add.visible and add.get_rect().has_point(p) or back.visible and back.get_rect().has_point(p))

func _draw() -> void:
	var run: RunState = game.run
	face(self, at().get_center() + Vector2(0, 3.0 * _bump), 1.0 + 0.10 * _bump, roundi(_shown), run.subject(), 0.045)
	for c in _flying:
		if c.t < 0.0: continue
		var k: float = c.t * c.t * (3.0 - 2.0 * c.t)
		Look.coin(self, (c.p as Vector2).bezier_interpolate(Vector2(850, 380), Vector2(1100, 330), at().position + Vector2(56, 14), k), 9.0, cos(c.t * 11.0))

## The packet from the front. `years` is what's in it.
static func face(ci: CanvasItem, c: Vector2, k: float, years: int, name_of: String, lean := 0.0) -> void:
	var fat := clampf(years / 12.0, 0.0, 1.0)
	ci.draw_set_transform(c, lean, Vector2.ONE * k)
	var w := 48.0
	var h := 44.0
	# It's flat when it's empty. Coins push the sides out and lift the flap.
	var side := func(s: float) -> PackedVector2Array:
		var out := PackedVector2Array()
		for i in 7: out.append(Vector2(s * (w + (3.0 + 7.0 * fat) * sin(PI * i / 6.0)), lerpf(-h + 14, h + 12, i / 6.0)))
		return out
	var right: PackedVector2Array = side.call(1.0)
	var left: PackedVector2Array = side.call(-1.0)
	left.reverse()
	var body := right.duplicate()
	body.append_array(left)
	var under := PackedVector2Array()
	for p in body: under.append(p + Vector2(6, 7))
	Look.hatch(ci, under, 0.5, Color(Look.INK, 0.7), 3.0, -0.5)
	# the flap stands up behind once there's something worth looking at in there
	var up := 10.0 + 22.0 * fat
	var flap := PackedVector2Array([Vector2(-w - 1, -h + 15), Vector2(-w + 13, -h + 15 - up), Vector2(w - 13, -h + 15 - up), Vector2(w + 1, -h + 15)])
	ci.draw_colored_polygon(flap, KRAFT_DARK)
	Look.outline(ci, flap, Look.INK, 2.0)
	var coins := mini(9, years)
	for i in coins:
		var x := lerpf(-w + 15, w - 15, (i + 0.5) / coins)
		Look.coin(ci, Vector2(x, -h + 13 - (4.0 + 5.0 * ((i * 5) % 3)) * (0.5 + 0.5 * fat)), 10.0, 0.55 + 0.45 * ((i * 3) % 4) / 3.0)
	ci.draw_colored_polygon(body, KRAFT)
	Look.outline(ci, body, Look.INK, 2.0)
	ci.draw_line(Vector2(-w + 4, -h + 21), Vector2(w - 4, -h + 21), KRAFT_DARK, 1.5, true)
	for i in 5: ci.draw_circle(Vector2(w - 9, -h + 34 + i * 13), 2.2, KRAFT_DARK, true, -1.0, true)      # the holes you could count it through
	Look.text(ci, LetterView.HANDS[""], Vector2(-4, -h + 41), name_of.trim_prefix("The "), 20, PENCIL, 1)
	ci.draw_line(Vector2(-w + 8, -h + 46), Vector2(w - 18, -h + 46), KRAFT_DARK, 1.2)
	if years > 0:
		Look.text(ci, Look.number, Vector2(-4, h - 10), "+%d" % years, 40, Look.INK, 1)
		Look.text(ci, Look.head, Vector2(-4, h + 6), "year" if years == 1 else "years", 15, Look.INK, 1)
	else: Look.text(ci, LetterView.HANDS[""], Vector2(-4, h - 6), "nil", 24, PENCIL, 1)
	ci.draw_set_transform(Vector2.ZERO)
