class_name Generator
extends Control
## The Company's shop. You are the machine running the simulation, so what you get to work with is whatever
## your random numbers say: four of them before every attempt, from 000 to 999, worked out one figure at a time.
## The higher the number the rarer the trap, and the last figure says which trap it is.
##
## It runs in the middle of the screen, where you can watch it, then goes back to its corner and waits for you
## to drag something off it. Nothing here decides anything: RunState drew the numbers before the first tube lit.

signal picked(i: int)
signal again

const HOME := Rect2(14, 426, 276, 282)
const BIG := 2.0
const ROW := 51.0                     # from one number to the next
const TUBE := Vector2(26, 41)
const LABEL := Rect2(98, 0, 166, 41)  # the ticket that comes out beside each number
const KEY := Rect2(12, 240, 252, 32)  # "Run it again"
const WAITS := [0.17, 0.13, 0.15]     # seconds before each figure...
const ON_A_NINE := 0.55               # ...unless it's just had a nine
const ON_TWO := 1.9                   # ...or two of them. One more and it's a legendary
const AFTER := [0.16, 0.45, 0.9, 2.4] # how long you get to look at each rarity before the next number

var game: Node
var running := false              # it's in the middle of the screen and you can't do anything else
var waiting := false              # there are new numbers nobody has seen come up
var _t := 0.0
var _at := 1.0                    # 0 = in the middle, 1 = in its corner
var _lands: Array = []            # for each number, when its three figures stop
var _out: Array[float] = []       # and when its ticket comes out
var _end := 0.0
var _done := 0                    # figures landed so far
var _tickets := 0
var _dark := 0.0                  # the lights go down for a legendary
var _beat := 0.0
var _hot := -1
var _key_hot := false
var _pressed := 0.0               # the key going down
var _clock := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _has_point(p: Vector2) -> bool: return visible and (running or HOME.has_point(p))

func stock() -> Array: return game.run.stock

## Where a number's ticket is once it's back in its corner, for the mouse and for the tests.
func ticket_rect(i: int) -> Rect2: return Rect2(HOME.position + Vector2(8, 31 + i * ROW), Vector2(HOME.size.x - 16, TUBE.y + 6))
func key_rect() -> Rect2: return Rect2(HOME.position + KEY.position, KEY.size)

## Shows today's numbers coming up.
func start() -> void:
	waiting = false
	running = true
	_t = 0.0
	_at = 0.0
	_done = 0
	_tickets = 0
	_dark = 0.0
	_beat = 0.0
	_lands.clear()
	_out.clear()
	var t := 0.45
	for s in stock():
		var n: int = s.n
		var d := [n / 100, n / 10 % 10, n % 10]
		var stops := []
		for k in 3:
			var wait: float = WAITS[k]
			if k == 1 and d[0] == 9: wait = ON_A_NINE
			if k == 2 and n >= 990: wait = ON_TWO
			t += wait
			stops.append(t)
		_lands.append(stops)
		t += 0.07
		_out.append(t)
		t += AFTER[Defs.grade_of(n)]
	_end = t + 0.4
	game.sound.play("windup", -14.0)

## Straight to the end, for anybody who's seen it.
func skip() -> void:
	if not running or _t >= _end: return
	_t = _end
	_done = stock().size() * 3
	_tickets = stock().size()
	_dark = 0.0
	game.sound.play("ticket", -8.0)

## Back in its corner with nothing to see.
func rest() -> void:
	running = false
	waiting = false
	_at = 1.0
	_dark = 0.0
	_t = 99.0
	_done = 99
	_tickets = 99

func _process(delta: float) -> void:
	if not visible: return
	var dt := minf(delta, 0.05)
	_clock += dt
	_pressed = maxf(0.0, _pressed - dt * 5.0)
	if game.front.visible: return
	if waiting: start()
	if running: _run(dt)
	var m := get_local_mouse_position()
	_hot = -1
	if not running:
		for i in stock().size(): if ticket_rect(i).has_point(m) and can_take(i): _hot = i
	_key_hot = not running and key_rect().has_point(m) and _can_run()
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if _hot >= 0 or _key_hot else Control.CURSOR_ARROW
	queue_redraw()

func _run(dt: float) -> void:
	_t += dt
	while _done < stock().size() * 3 and _t >= _lands[_done / 3][_done % 3]:
		var i := _done / 3
		var k := _done % 3
		var figure: int = [stock()[i].n / 100, stock()[i].n / 10 % 10, stock()[i].n % 10][k]
		_done += 1
		game.sound.play("tube", -5.0 if figure == 9 and k < 2 else -10.0, 0.8 + 0.05 * figure)
		if k == 1 and stock()[i].n >= 990: _beat = 0.0
	while _tickets < stock().size() and _t >= _out[_tickets]:
		var grade := Defs.grade_of(stock()[_tickets].n)
		_tickets += 1
		game.sound.play("ticket", -7.0)
		if grade > 0: game.sound.play(["", "rare", "epic", "legendary"][grade], [0.0, -5.0, -2.0, 1.0][grade])
		if grade > 1: game.jolt(0.3 * grade)
	# Two nines, and everybody stops breathing.
	var hoping := _hoping()
	if hoping >= 0:
		_beat -= dt
		if _beat <= 0.0:
			_beat = 0.42
			game.sound.play("heart", -1.0)
	var lit := hoping >= 0 or _tickets > 0 and _t < _end and Defs.grade_of(stock()[_tickets - 1].n) == 3
	_dark = move_toward(_dark, 1.0 if lit else 0.0, dt * (1.4 if lit else 2.5))
	if _t < _end: return
	_at = minf(1.0, _at + dt * 3.0)
	if _at >= 1.0 and _dark <= 0.0: running = false

## The number that's one nine away from being a legendary, or -1.
func _hoping() -> int:
	var i := _done / 3
	return i if _done % 3 == 2 and i < stock().size() and stock()[i].n >= 990 else -1

func can_take(i: int) -> bool: return not stock()[i].sold and game.run.money >= game.run.price(game.run.kind_of(stock()[i].n))
func _can_run() -> bool: return game.run.money >= game.run.rerun_cost()

func _gui_input(e: InputEvent) -> void:
	if not (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT): return
	accept_event()
	if running:
		skip()
		return
	if game.view.ghost != "": return
	if key_rect().has_point(e.position):
		if _can_run():
			_pressed = 1.0
			again.emit()
		return
	for i in stock().size(): if ticket_rect(i).has_point(e.position) and can_take(i): picked.emit(i)

# --- Drawing ----------------------------------------------------------------------

func _draw() -> void:
	if stock().is_empty(): return
	var k := smoothstep(0.0, 1.0, _at)
	var grow := lerpf(BIG, 1.0, k) * (1.0 if _t > 0.25 else lerpf(0.86, 1.0, smoothstep(0.0, 0.25, _t)))
	var mid := Vector2(640, 366).lerp(HOME.get_center(), k)
	if running:
		draw_rect(Rect2(0, 0, 1280, 720), Color(Look.PAPER, 0.62 * (1.0 - k)))
		if _dark > 0.0: draw_rect(Rect2(0, 0, 1280, 720), Color(Look.NIGHT, 0.93 * _dark))
	Look.sharp = grow * get_viewport().get_final_transform().get_scale().x if running else 0.0
	draw_set_transform(mid - HOME.size * 0.5 * grow, 0.0, Vector2.ONE * grow)
	if _dark > 0.0 and _tickets > 0 and Defs.grade_of(stock()[_tickets - 1].n) == 3:      # gold, behind the whole machine
		var bloom := smoothstep(0.0, 0.5, _t - _out[_tickets - 1])
		for ring in [[150.0, 176.0, 40], [178.0, 214.0, 56]]: Look.rosette(self, HOME.size * 0.5, ring[0] * bloom, ring[1] * bloom, ring[2], Color(Look.GOLD, 0.75 * _dark * bloom), _clock * (0.12 if ring[2] == 40 else -0.08), 3, 1.0)
	_draw_case()
	for i in stock().size(): _draw_row(i)
	if running and _t < _end: _draw_scale()
	else: _draw_key()
	draw_set_transform(Vector2.ZERO)
	Look.sharp = 0.0

func _glow() -> Color: return Look.NOTES[game.view.floor_no].hidden

## A steel box with its corners cut off, four screws and a name plate.
func _draw_case() -> void:
	var s := HOME.size
	var box := _cut(Rect2(Vector2.ZERO, s), 10.0)
	var under := PackedVector2Array()
	for p in box: under.append(p + Vector2(6, 7))
	if _dark <= 0.0: Look.hatch(self, under, 0.5, Color(Look.INK, 0.75), 3.0, -0.5)
	draw_colored_polygon(box, Look.INK)
	Look.outline(self, _cut(Rect2(Vector2.ZERO, s).grow(-4.0), 8.0), Color(Look.PAPER, 0.45), 1.0)
	for c in [Vector2(12, 12), Vector2(s.x - 12, 12), Vector2(12, s.y - 12), Vector2(s.x - 12, s.y - 12)]:
		draw_circle(c, 3.2, Color(Look.PAPER, 0.55), true, -1.0, true)
		draw_line(c + Vector2(-2, -1.4), c + Vector2(2, 1.4), Look.INK, 1.2, true)
	Look.text(self, Look.head, Vector2(24, 22), Story.UI.simulation % [Records.runs + 1, game.run.attempt], 13, Color(Look.PAPER, 0.92))
	var rent: int = game.run.rent()
	if rent > 0 and not running: Look.text(self, Look.hand, Vector2(s.x - 24, 22), Story.UI.rent % rent, 13, Color(Look.PAPER, 0.85), 2)
	else:                                            # a lamp that says it's thinking
		var on := running and _t < _end and fmod(_clock, 0.3) < 0.15
		draw_circle(Vector2(s.x - 28, 17), 4.5, Color(_glow(), 1.0 if on else 0.28), true, -1.0, true)

func _cut(r: Rect2, c: float) -> PackedVector2Array:
	var p := r.position
	var e := r.end
	return PackedVector2Array([Vector2(p.x + c, p.y), Vector2(e.x - c, p.y), Vector2(e.x, p.y + c), Vector2(e.x, e.y - c), Vector2(e.x - c, e.y), Vector2(p.x + c, e.y), Vector2(p.x, e.y - c), Vector2(p.x, p.y + c)])

func _draw_row(i: int) -> void:
	var n: int = stock()[i].n
	var grade := Defs.grade_of(n)
	var y := 34.0 + i * ROW
	var sold: bool = stock()[i].sold or _carrying(i)
	var known := _tickets > i
	var light := Look.GOLD if known and grade == 3 else _glow()
	for k in 3:
		var stopped := _done > i * 3 + k
		var next := _done == i * 3 + k
		var figure: int = [n / 100, n / 10 % 10, n % 10][k] if stopped else int(_clock * (9.0 if next and _hoping() >= 0 else 27.0) + k * 3.7 + i * 5.3) % 10
		var bright := 1.0
		if not stopped: bright = 0.55 + 0.45 * sin(_clock * 15.0) if next and _hoping() >= 0 else 0.42
		elif sold: bright = 0.25
		_draw_tube(Rect2(Vector2(12 + k * 28, y), TUBE), figure, light, bright)
	if known: _draw_ticket(i, y, clampf((_t - _out[i]) * 5.0, 0.0, 1.0) if running else 1.0, sold)

## A glass tube with a stack of wire figures in it, one of them lit.
func _draw_tube(r: Rect2, figure: int, light: Color, bright: float) -> void:
	var glass := _cut(r, 5.0)
	draw_colored_polygon(glass, Color("050b0c"))
	draw_colored_polygon(_cut(r.grow(-2.0), 4.0), Color(light, 0.13 * bright))
	var foot := Vector2(r.get_center().x, r.end.y - 8)
	for ghost in ["8", "0"]: Look.text(self, Look.head, foot, ghost, 33, Color(light, 0.05), 1)
	var s := str(figure)
	var left := foot - Vector2(Look.wide(Look.head, s, 33) * 0.5, 0)
	for ring in [[12, 0.10], [6, 0.22]]: draw_string_outline(Look.head, left, s, HORIZONTAL_ALIGNMENT_LEFT, -1, 33, ring[0], Color(light, ring[1] * bright), 3, 0, 0, Look.sharp)
	Look.text(self, Look.head, foot, s, 33, Color(light.lerp(Color.WHITE, 0.45), bright), 1)
	draw_line(r.position + Vector2(4.5, 8), Vector2(r.position.x + 4.5, r.end.y - 10), Color(1, 1, 1, 0.22), 1.4, true)
	Look.outline(self, glass, Color(Look.PAPER, 0.5), 1.0)

## What the number turned out to be, on a ticket pushed out of a slot in the front.
func _draw_ticket(i: int, y: float, k: float, sold: bool) -> void:
	var n: int = stock()[i].n
	var kind: String = game.run.kind_of(n)
	var grade := Defs.grade_of(n)
	var r := Rect2(LABEL.position + Vector2(0, y), LABEL.size)
	draw_rect(Rect2(r.position.x - 5, r.position.y - 1, 5, r.size.y + 2), Color("050b0c"))
	if k <= 0.0: return
	r.size.x *= k
	if sold:
		draw_rect(r, Color(Look.PAPER, 0.10))
		if k >= 1.0: Look.text(self, Look.hand, r.get_center() + Vector2(0, 5), Story.UI.carrying if _carrying(i) else Story.UI.placed, 14, Color(Look.PAPER, 0.75), 1)
		return
	var price: int = game.run.price(kind)
	var can: bool = running or game.run.money >= price
	var hot := i == _hot
	var paper: Color = TrapProps.paper(grade)
	if hot: r.position.x += 4.0
	draw_rect(r, paper if can else paper.lerp(Look.INK, 0.35))
	if hot: draw_rect(r, Look.PAPER, false, 2.0)
	if k < 1.0: return
	var ink := Color(Look.INK, 1.0 if can else 0.6)
	if grade > 0: draw_rect(r.grow(-2.5), Color(ink, 0.55), false, 1.0)
	Look.tool_icon(self, kind, Vector2(r.position.x + 20, r.get_center().y), 25, ink)
	var name := Defs.tool_name(kind, grade)
	var size := 15
	while Look.wide(Look.head, name, size) > r.size.x - 44.0 and size > 11: size -= 1
	Look.text(self, Look.head, Vector2(r.position.x + 38, r.position.y + 17), name, size, ink)
	Look.text(self, Look.hand, Vector2(r.position.x + 38, r.position.y + 34), PowerUps.RARITY[grade].name + ["", ", x2", ", x3", ""][grade], 14, ink)
	Look.text(self, Look.number, Vector2(r.end.x - 9, r.position.y + 35), str(price), 16, ink, 2)
	Look.coin(self, Vector2(r.end.x - 19 - Look.wide(Look.number, str(price), 16), r.position.y + 30), 6)

func _carrying(i: int) -> bool: return game.carried_stock == i

## While it's thinking: what it takes. Nobody has to be told a high number is a good one.
func _draw_scale() -> void:
	var x0 := 24.0
	var x1 := HOME.size.x - 24.0
	var y := 250.0
	draw_line(Vector2(x0, y), Vector2(x1, y), Color(_glow(), 0.5), 1.0)
	var marks := [["750", "Rare", TrapProps.paper(1)], ["940", "Epic", TrapProps.paper(2)], ["990", "Legendary", TrapProps.paper(3)]]
	for i in 3:
		var x := lerpf(x0 + 26.0, x1 - 34.0, i / 2.0)
		draw_line(Vector2(x, y - 4), Vector2(x, y + 4), marks[i][2], 1.5)
		Look.text(self, Look.head, Vector2(x, y - 7), marks[i][0], 12, marks[i][2], 1)
		Look.text(self, Look.hand, Vector2(x, y + 17), marks[i][1], 13, marks[i][2], 1)

## The one key on it. While you're carrying something off the floor it's where you sell it instead.
func _draw_key() -> void:
	var selling: int = game.selling_for()
	var r := KEY
	r.position.y += 2.0 * _pressed
	var can := _can_run() or selling >= 0
	draw_rect(Rect2(r.position + Vector2(0, 3), r.size), Color(Look.PAPER, 0.28))
	draw_rect(r, (Look.GOLD_LIGHT if _key_hot else Look.PAPER_LIGHT) if can else Look.PAPER_LIGHT.lerp(Look.INK, 0.5))
	draw_rect(r.grow(-3.0), Color(Look.INK, 0.5), false, 1.0)
	var words: String = Story.UI.sell_here if selling >= 0 else Story.UI.run_again
	var n: int = selling if selling >= 0 else game.run.rerun_cost()
	Look.text(self, Look.head, Vector2(r.position.x + 12, r.position.y + 21), words, 15, Look.INK)
	Look.text(self, Look.number, Vector2(r.end.x - 12, r.position.y + 22), str(n), 17, Look.INK, 2)
	Look.coin(self, Vector2(r.end.x - 23 - Look.wide(Look.number, str(n), 17), r.position.y + 16), 6)
