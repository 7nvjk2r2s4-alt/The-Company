class_name ForkSign
extends Control
## The moment he gets to a fork and it's you who has to choose. Everything has stopped, and it stays stopped:
## a slip says so, and each door has an arrow on it that is also the key for it.

const SIZE := 62.0                # one arrow
const MID := 560.0                # the middle of the slip
const NEAR := 92.0                # how close to a door a click has to be

var game: Node
var hot := -1                     # the door the mouse is on: 0 is the higher one
var _in := 0.0
var _t := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false

## The two doors, the higher one on the screen first.
func doors() -> Array:
	var from: int = game.sim.cell
	var to: Array = game.sim.plan.ways(from)
	to.sort_custom(func(a, b): return game.view.door_point(Vector2i(from, a)).y < game.view.door_point(Vector2i(from, b)).y)
	return to

## Where the arrow for each of them is.
func sign_at(i: int) -> Vector2: return game.view.door_point(Vector2i(game.sim.cell, doors()[i])) - Vector2(0, 66)

## The door a click here would choose, or -1.
func door_at(p: Vector2) -> int:
	var best := -1
	var near := NEAR
	for i in doors().size():
		var away := minf(sign_at(i).distance_to(p), game.view.door_point(Vector2i(game.sim.cell, doors()[i])).distance_to(p))
		if away < near:
			near = away
			best = i
	return best

func _process(delta: float) -> void:
	var on: bool = game.at_fork() and not game.front.visible
	_in = move_toward(_in, 1.0 if on else 0.0, minf(delta, 0.05) * 7.0)
	if not on: _in = 0.0
	visible = on
	if not on: return
	_t += delta
	hot = -1 if game.pad.active else door_at(get_local_mouse_position())
	queue_redraw()

func _draw() -> void:
	if not game.at_fork(): return
	draw_rect(Rect2(0, 0, 1280, 720), Color(Look.NIGHT, 0.34 * _in))
	for i in doors().size(): _draw_arrow(i)
	_draw_slip()

func _draw_arrow(i: int) -> void:
	var up := i == 0
	var on := hot == i
	var at := sign_at(i) + Vector2(0, (-4.0 if up else 4.0) * sin(_t * 5.0))
	var s := SIZE * (1.0 + 0.12 * float(on)) * lerpf(1.5, 1.0, _in)
	var r := Rect2(at - Vector2(s, s) * 0.5, Vector2(s, s))
	draw_rect(r.grow(5.0), Color(Look.INK, 0.85))
	draw_rect(r, Look.GOLD if on else Look.PAPER_LIGHT)
	draw_rect(r.grow(-5.0), Look.INK, false, 2.0)
	arrow(self, at, s * 0.27, Vector2.UP if up else Vector2.DOWN, Look.INK)
	var words: String = game.view.name_of(doors()[i])      # which room it is. Nobody tells him any more than that
	var w := Look.wide(Look.head, words, 21) + 20.0
	OverheadView.plate(self, at + Vector2(s * 0.5 + 10.0 + w * 0.5, 6), words, "", on, 1.0, _in)

## Drawn, because the font hasn't got one and a browser has nowhere else to look for it.
static func arrow(ci: CanvasItem, at: Vector2, k: float, way: Vector2, color: Color) -> void:
	var side := Vector2(-way.y, way.x)
	Look.fill(ci, PackedVector2Array([at + way * k, at - side * k, at - side * k * 0.38, at - side * k * 0.38 - way * k, at + side * k * 0.38 - way * k, at + side * k * 0.38, at + side * k]), color)

## On the clock.
static func stopped(ci: CanvasItem) -> void:
	var by := LifeClock.AT + Vector2(56, 50)
	Look.disc(ci, by, 23.0, Look.PAPER_LIGHT)
	Look.disc(ci, by, 20.0, Look.INK)
	for i in 2: ci.draw_rect(Rect2(by.x - 8 + i * 10, by.y - 9, 6, 18), Look.PAPER_LIGHT)

## Below him, where there's never a door. His clock has stopped too.
func _draw_slip() -> void:
	stopped(self)
	var words: String = Story.UI.stopped
	var keys: String = Story.UI.stopped_pad if game.pad.active else Story.UI.stopped_keys
	var w := maxf(Look.wide(Look.number, words, 27) + 44.0, Look.wide(Look.hand, keys, 19)) + 52.0
	var r := Rect2(MID - w * 0.5, 560 + 14.0 * (1.0 - _in), w, 78)
	Look.slip(self, r, Look.INK, Look.PAPER_LIGHT)
	var x := MID - (Look.wide(Look.number, words, 27) + 34.0) * 0.5
	for i in 2: draw_rect(Rect2(x + i * 11, r.position.y + 15, 6, 21), Look.INK)
	Look.text(self, Look.number, Vector2(x + 34, r.position.y + 35), words, 27, Look.INK)
	Look.text(self, Look.hand, Vector2(MID, r.position.y + 62), keys, 19, Look.INK, 1)
