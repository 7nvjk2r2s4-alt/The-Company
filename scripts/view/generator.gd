class_name Generator
extends Control
## The Company's shop. You are the machine running the simulation, so what you get to work with is whatever
## your random numbers say: four of them before every attempt, from 000 to 999, worked out one figure at a time.
## The higher the number the rarer the trap, and the last figure says which trap it is.
##
## It never starts by itself. When there are new numbers it comes to the middle of the screen with its button up,
## and waits for you to press it. Then it warms up, works them out, and goes back to its corner for you to drag
## something off it. Nothing here decides anything: RunState drew the numbers before the button came up, and how
## you press it changes nothing but how long it takes.

signal picked(i: int)
signal again

const HOME := Rect2(14, 426, 276, 282)
const BIG := 2.0
const ROW := 51.0                     # from one number to the next
const TUBE := Vector2(26, 41)
const LABEL := Rect2(98, 0, 166, 41)  # the ticket that comes out beside each number
const KEY := Rect2(12, 240, 252, 32)  # "Run it again"
const BUTTON := Vector2(181, 134)     # the one button, in the middle of where the tickets will come out
const WIDE := 60.0                    # and how far it is from the middle of it to the edge
const WARM := 1.15                    # seconds it takes to warm up once you've pressed it
const WAITS := [0.20, 0.13, 0.13]     # seconds before each figure, if there's nothing riding on it...
const ON_A_SEVEN := 0.42              # ...but a seven could still turn out rare...
const ON_A_NINE := 0.85               # ...and a nine could still turn out to be anything
const ON_TWO := 1.5                   # two of them is a legendary, and the last figure says which
const AFTER := [0.14, 0.5, 1.0, 2.4]  # how long you get to look at each rarity before the next number
const BANDS := [[0, 0.0], [750, 0.33], [940, 0.59], [990, 0.79], [1000, 1.0]]      # where each rarity starts along the row of lamps
const LAMPS := 29

var game: Node
var running := false              # it's in the middle of the screen, working
var waiting := false              # it's there with its button up. Nothing happens till you press it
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
var _down := 0.0                  # the button: 0 = up, 1 = as far in as it goes
var _held := false
var _over := false                # the mouse is on it
var _dim := 0.0                   # the rest of the room, while it's in the middle
var _rush := 1.0                  # you pressed again, so it's hurrying
var _burst := 9.0                 # since the last good one came out, and how good it was
var _good := 0
var _sure := 0.0                  # how far along the lamps the number it's on has got...
var _could := 1.0                 # ...and how far it could still go
var _clock := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _has_point(p: Vector2) -> bool: return visible and (running or waiting or HOME.has_point(p))

func stock() -> Array: return game.run.stock

## Where a number's ticket is once it's back in its corner, for the mouse and for the tests.
func ticket_rect(i: int) -> Rect2: return Rect2(HOME.position + Vector2(8, 31 + i * ROW), Vector2(HOME.size.x - 16, TUBE.y + 6))
func key_rect() -> Rect2: return Rect2(HOME.position + KEY.position, KEY.size)

## The button while it's there to be pressed, on the screen.
func button_rect() -> Rect2:
	var k := smoothstep(0.0, 1.0, _at)
	var grow := lerpf(BIG, 1.0, k)
	return Rect2(_middle(k) + (BUTTON - HOME.size * 0.5 - Vector2(WIDE, WIDE)) * grow, Vector2(WIDE, WIDE) * 2.0 * grow)

func _middle(k: float) -> Vector2: return Vector2(640, 366).lerp(HOME.get_center(), k)

## For anything that moves from one thing you can press to the next. The rest of it is on the panel it lives in.
func pad_spots() -> Array: return [button_rect()] if is_visible_in_tree() and (waiting or running) else []

## There are new numbers, so it comes out to be pressed. The run remembers that you haven't yet.
func wait() -> void:
	waiting = true
	running = false
	_t = 0.0
	_done = 0
	_tickets = 0
	_down = 0.0
	_held = false
	stock()[0]["new"] = true

## The button, or the key for it. While it's still on its way over, this only hurries his payslip along, so it
## never starts before you've seen it.
func push() -> void:
	if running: skip()
	elif waiting and _at > 0.0: game.panels.payslip.finish()
	elif waiting: start()

## You pressed it.
func start() -> void:
	for s in stock(): s.erase("new")
	waiting = false
	running = true
	_rush = 1.0
	_burst = 9.0
	_t = 0.0
	_done = 0
	_tickets = 0
	_dark = 0.0
	_beat = 0.0
	_lands.clear()
	_out.clear()
	var t := WARM
	for s in stock():
		var n: int = s.n
		var d := [n / 100, n / 10 % 10, n % 10]
		var stops := []
		for k in 3:
			var wait: float = WAITS[k]
			if k == 1 and d[0] == 7: wait = ON_A_SEVEN
			if k == 1 and d[0] == 9: wait = ON_A_NINE
			if k == 2 and n >= 990: wait = ON_TWO
			t += wait
			stops.append(t)
		_lands.append(stops)
		t += 0.07
		_out.append(t)
		t += AFTER[Defs.grade_of(n)]
	_end = t + 0.35
	game.sound.play("press_2", -3.0, 0.8)
	game.sound.play("uv_hum", -13.0, 0.7)
	game.jolt(0.35)
	game.run.save()

## Press it again and it hurries. Press it once more and it's done.
func skip() -> void:
	if not running or _t >= _end: return
	_down = maxf(_down, 0.6)
	if _rush == 1.0:
		_rush = 5.0
		game.sound.play("click", -4.0, 0.7)
		return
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
	_dim = 0.0
	_t = 99.0
	_done = 99
	_tickets = 99

func _process(delta: float) -> void:
	if not visible: return
	var dt := minf(delta, 0.05)
	_clock += dt
	_pressed = maxf(0.0, _pressed - dt * 5.0)
	if game.front.visible: return
	var m := get_local_mouse_position()
	if waiting and game.panels.payslip.done(): _at = maxf(0.0, _at - dt * 3.2)      # he's paid first
	_over = waiting and _at <= 0.0 and m.distance_to(button_rect().get_center()) < WIDE * BIG
	_down = move_toward(_down, 1.0 if running and _t < 0.35 else (0.35 if _held else 0.0), dt * (12.0 if running else 6.0))
	_dim = move_toward(_dim, 0.0 if running and _t >= _end or not (running or waiting) else (0.42 * (1.0 - _at) if waiting else 0.72), dt * (1.1 if running and _t < _end else 2.2))
	_burst += dt
	if running: _run(dt)
	_hot = -1
	if not running and not waiting:
		for i in stock().size(): if ticket_rect(i).has_point(m) and can_take(i): _hot = i
	_key_hot = not running and not waiting and key_rect().has_point(m) and _can_run()
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if _hot >= 0 or _key_hot or _over else Control.CURSOR_ARROW
	queue_redraw()

func _run(dt: float) -> void:
	var was := _t
	_t += dt * _rush
	if was < WARM and fmod(was, 0.25) > fmod(_t, 0.25) and _t < WARM: game.sound.play("lamp_click", -11.0, 0.9 + 0.35 * _t)      # a row of tubes comes on
	if was < WARM * 0.5 and _t >= WARM * 0.5: game.sound.play("windup", -13.0)
	while _done < stock().size() * 3 and _t >= _lands[_done / 3][_done % 3]:
		var i := _done / 3
		var k := _done % 3
		var figure: int = [stock()[i].n / 100, stock()[i].n / 10 % 10, stock()[i].n % 10][k]
		_done += 1
		game.sound.play("tube", -5.0 if figure == 9 and k < 2 else -10.0, 0.8 + 0.05 * figure)
		if figure == 9 and k < 2: _beat = 0.0
	while _tickets < stock().size() and _t >= _out[_tickets]:
		var grade := Defs.grade_of(stock()[_tickets].n)
		_tickets += 1
		game.sound.play("ticket", -7.0)
		if grade > 0:
			_good = grade
			_burst = 0.0
		if grade > 0: game.sound.play(["", "rare", "epic", "legendary"][grade], [0.0, -5.0, -2.0, 1.0][grade])
		if grade > 1: game.jolt(0.3 * grade)
		if grade == 3: _rush = 1.0                       # nobody hurries past one of these
	_follow(dt)
	# A nine could be anything. Two of them, and everybody stops breathing.
	var riding := _riding() if _t > WARM else 0
	if riding > 1 and _rush == 1.0 or riding == 3:
		_beat -= dt
		if _beat <= 0.0:
			_beat = 0.42
			game.sound.play("heart", -1.0 if riding == 3 else -7.0)
	var lit := 1.0 if riding == 3 or _tickets > 0 and _t < _end and Defs.grade_of(stock()[_tickets - 1].n) == 3 else (0.35 if riding == 2 else 0.0)
	_dark = move_toward(_dark, lit, dt * (1.4 if lit > _dark else 2.5))
	if _t < _end: return
	_at = minf(1.0, _at + dt * 3.0)
	if _at >= 1.0 and _dark <= 0.0: running = false

func can_take(i: int) -> bool: return not stock()[i].sold and game.run.money >= game.run.price(game.run.kind_of(stock()[i].n))
func _can_run() -> bool: return game.run.money >= game.run.rerun_cost()

func _gui_input(e: InputEvent) -> void:
	if not (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT): return
	accept_event()
	if running:
		skip()
		return
	if waiting:
		if _at > 0.0 or e.position.distance_to(button_rect().get_center()) < WIDE * BIG: push()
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
	var grow := lerpf(BIG, 1.0, k)
	if _dim > 0.0: draw_rect(Rect2(0, 0, 1280, 720), Color(Look.NIGHT, _dim))
	if _dark > 0.0: draw_rect(Rect2(0, 0, 1280, 720), Color(Look.NIGHT, 0.93 * _dark))
	var big := running or waiting
	Look.sharp = grow * get_viewport().get_final_transform().get_scale().x if big else 0.0
	draw_set_transform(_middle(k) - HOME.size * 0.5 * grow, 0.0, Vector2.ONE * grow)
	if running: _draw_glory()
	_draw_case()
	for i in stock().size(): _draw_row(i)
	var open := 1.0 - k if waiting else (1.0 - smoothstep(0.40, 0.78, _t) if running else 0.0)
	if open > 0.0: _draw_button(open)
	if waiting or running and _t < _end: _draw_scale()
	else: _draw_key()
	draw_set_transform(Vector2.ZERO)
	Look.sharp = 0.0
	if waiting and Records.runs == 0 and k <= 0.0: Look.text(self, Look.hand, Vector2(640, 686), Story.UI.gen_first if game.run.attempt == 1 else Story.UI.gen_space, 21, Look.PAPER_LIGHT, 1)

## What comes up behind the machine when a good one comes out: a ring in the floor's ink, two in silver, or the whole sky in gold.
func _draw_glory() -> void:
	var mid := HOME.size * 0.5
	if _good == 3 and _dark > 0.0 and _tickets > 0:
		var bloom := smoothstep(0.0, 0.5, _burst)
		for ring in [[150.0, 176.0, 40], [178.0, 214.0, 56]]: Look.rosette(self, mid, ring[0] * bloom, ring[1] * bloom, ring[2], Color(Look.GOLD, 0.75 * _dark * bloom), _clock * (0.12 if ring[2] == 40 else -0.08), 3, 1.0)
	elif _good in [1, 2] and _burst < 1.1:
		var k := 1.0 - pow(1.0 - _burst / 1.1, 2.6)
		for i in _good: Look.rosette(self, mid, 118.0 + (64.0 + 30.0 * i) * k, 136.0 + (74.0 + 44.0 * i) * k, 40 + 14 * i, Color(TrapProps.paper(_good), (1.0 - k) * 1.6), _clock * (0.3 - 0.5 * i), 3, 1.0)

## The button. It's as big as your hand and it goes all the way in. Once it's in, two steel doors shut over it, and that's where
## the tickets come out.
func _draw_button(open: float) -> void:
	var well := Rect2(LABEL.position.x, 33.0, LABEL.size.x + 2.0, 200.0)
	draw_rect(well, Color("050b0c"))
	for i in 24: draw_line(Vector2(well.position.x, well.position.y + 4 + i * 8.4), Vector2(well.end.x, well.position.y + 4 + i * 8.4), Color(Look.PAPER, 0.10), 1.0)
	draw_rect(well, Color(Look.PAPER, 0.35), false, 1.0)
	var steel := Color("8d9a95")
	draw_circle(BUTTON, WIDE + 16.0, Look.INK, true, -1.0, true)
	draw_circle(BUTTON, WIDE + 12.0, steel.darkened(0.35), true, -1.0, true)
	for i in 48: draw_line(BUTTON + Vector2.from_angle(i * TAU / 48.0) * (WIDE + 3.0), BUTTON + Vector2.from_angle(i * TAU / 48.0) * (WIDE + 10.0), Color(Look.INK, 0.55), 1.2, true)
	draw_circle(BUTTON, WIDE + 1.0, Look.INK, true, -1.0, true)
	var breath := 0.5 + 0.5 * sin(_clock * 2.4)
	draw_arc(BUTTON, WIDE - 1.5, 0, TAU, 64, Color(_glow(), (1.0 if _over else 0.30 + 0.45 * breath) * (1.0 - _down)), 2.0, true)
	# a short fat cylinder, seen from a little above
	var high := 12.0 * (1.0 - _down) + (2.0 if _over and not _held else 0.0)
	var wide := WIDE - 8.0
	var foot := BUTTON + Vector2(0, 5)
	var top := foot - Vector2(0, high)
	draw_circle(foot, wide, Look.OXBLOOD.darkened(0.5), true, -1.0, true)
	if high > 0.5: draw_rect(Rect2(top.x - wide, top.y, wide * 2.0, high), Look.OXBLOOD.darkened(0.5))
	var face := Look.OXBLOOD.lightened(0.10 if _over else 0.0).darkened(0.25 * _down)
	draw_circle(top, wide, face, true, -1.0, true)
	for i in 5: draw_arc(top, wide - 3.0 - i * 2.6, PI * 1.05 + i * 0.07, PI * 1.72 - i * 0.07, 30, Color(1, 0.9, 0.85, 0.34 - 0.06 * i), 1.0, true)
	for i in 4: draw_arc(top, wide - 3.0 - i * 2.6, PI * 0.12 + i * 0.07, PI * 0.80 - i * 0.07, 30, Color(Look.INK, 0.40 - 0.08 * i), 1.0, true)
	draw_arc(top, wide, 0, TAU, 64, Look.INK, 1.5, true)
	for i in 2: Look.text(self, Look.head, top + Vector2(0, -2 + i * 18), Story.UI.gen_button[i], 17, Look.PAPER_LIGHT, 1)
	if open >= 1.0: return
	var shut := well.size.y * 0.5 * (1.0 - open)
	for r in [Rect2(well.position, Vector2(well.size.x, shut)), Rect2(Vector2(well.position.x, well.end.y - shut), Vector2(well.size.x, shut))]:
		draw_rect(r, Look.INK)
		draw_rect(r, Color(steel, 0.8), false, 1.0)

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
	if rent > 0 and not running and not waiting: Look.text(self, Look.hand, Vector2(s.x - 24, 22), Story.UI.rent % rent, 13, Color(Look.PAPER, 0.85), 2)
	else:                                            # a lamp that says it's thinking
		var on := running and _t < _end and fmod(_clock, 0.3) < 0.15 or waiting and fmod(_clock, 1.6) < 0.8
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
	# The tubes come on a row at a time, with a flicker.
	var lit := 1.0
	if waiting: lit = 0.0
	elif running: lit = clampf((_t - 0.25 * (i + 0.6)) * 5.0, 0.0, 1.0) * (1.0 if _t > WARM or fmod(_t * 23.0 + i * 0.7, 1.0) > 0.3 else 0.4)
	for k in 3:
		var stopped := _done > i * 3 + k
		var next := running and _t > WARM and _done == i * 3 + k
		var riding := next and _riding() > 0
		var figure: int = [n / 100, n / 10 % 10, n % 10][k] if stopped else int(_clock * (9.0 if riding else 27.0) + k * 3.7 + i * 5.3) % 10
		var bright := 1.0
		if not stopped: bright = lit * (0.55 + 0.45 * sin(_clock * 15.0) if riding else (0.75 if next else 0.36))
		elif sold: bright = 0.25
		_draw_tube(Rect2(Vector2(12 + k * 28, y), TUBE), figure, light, bright)
	if known: _draw_ticket(i, y, clampf((_t - _out[i]) * 5.0, 0.0, 1.0) if running else 1.0, sold)
	elif running and _t > 0.78: draw_rect(Rect2(LABEL.position + Vector2(-5, y - 1), Vector2(5, LABEL.size.y + 2)), Color("050b0c"))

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
	var rarity: String = PowerUps.RARITY[grade].name + ["", ", x2", ", x3", ""][grade]
	size = 14
	while Look.wide(Look.hand, rarity, size) > r.size.x - 74.0 - Look.wide(Look.number, str(price), 16) and size > 10: size -= 1
	Look.text(self, Look.hand, Vector2(r.position.x + 38, r.position.y + 34), rarity, size, ink)
	Look.text(self, Look.number, Vector2(r.end.x - 9, r.position.y + 35), str(price), 16, ink, 2)
	Look.coin(self, Vector2(r.end.x - 19 - Look.wide(Look.number, str(price), 16), r.position.y + 30), 6)

func _carrying(i: int) -> bool: return game.carried_stock == i

## A row of lamps for how high the number has got, with where each rarity starts marked along it. The lit ones are what it's sure
## of, and the ones that flicker are what it could still turn out to be.
func _draw_scale() -> void:
	var x0 := 20.0
	var x1 := HOME.size.x - 20.0
	var y := 254.0
	for i in LAMPS:
		var u := i / (LAMPS - 1.0)
		var band := 0
		for b in range(1, 4): if u >= BANDS[b][1] - 0.01: band = b
		var color: Color = _glow() if band == 0 else TrapProps.paper(band)
		var on := 0.0
		if waiting: on = 0.35 * maxf(0.0, sin(_clock * 1.8 - u * 5.0))
		elif _t < WARM: on = 1.0 if u < sin(_t / WARM * PI) * 1.02 else 0.0       # it tries every lamp once
		elif u <= _sure: on = 1.0
		elif u <= _could: on = 0.18 + 0.30 * absf(sin(_clock * 9.0 + i * 1.7))
		var c := Vector2(lerpf(x0, x1, u), y)
		if on > 0.5: draw_circle(c, 5.0, Color(color, 0.22), true, -1.0, true)
		draw_circle(c, 2.7, Color("050b0c").lerp(color, 0.12 + 0.88 * on), true, -1.0, true)
		draw_arc(c, 3.1, 0, TAU, 14, Color(Look.PAPER, 0.35), 0.7, true)
	for b in range(1, 4):
		var x := lerpf(x0, x1, BANDS[b][1])
		var at := minf(x + 2.0, x1 - 26.0)
		draw_line(Vector2(x - 4, y - 13), Vector2(x - 4, y + 7), Color(TrapProps.paper(b), 0.8), 1.0)
		Look.text(self, Look.head, Vector2(x, y - 7), str(BANDS[b][0]), 11, TrapProps.paper(b))
		Look.text(self, Look.hand, Vector2(at if b < 3 else x1 + 5.0, y + 17), PowerUps.RARITY[b].name, 12, TrapProps.paper(b), 0 if b < 3 else 2)

## Where a number comes along the row of lamps.
static func _along(n: int) -> float:
	for b in range(1, BANDS.size()): if n < BANDS[b][0]: return remap(n, BANDS[b - 1][0], BANDS[b][0], BANDS[b - 1][1], BANDS[b][1])
	return 1.0

## The lamps follow whichever number it's on: what it has to be by now, and the most it could still be.
func _follow(dt: float) -> void:
	var i := _done / 3
	var k := _done % 3
	var least := 0
	var most := 999
	if k == 0 and i > 0 and (i >= stock().size() or _t < _out[i - 1] + 0.75 * AFTER[Defs.grade_of(stock()[i - 1].n)]):
		least = stock()[i - 1].n
		most = least
	elif k > 0:
		var unit: int = [1000, 100, 10][k]
		least = stock()[i].n / unit * unit
		most = least + unit - 1
	_sure = move_toward(_sure, _along(least), dt * 4.5 * _rush)
	_could = move_toward(_could, _along(most), dt * 4.5 * _rush)

## What's riding on the next figure: nothing, 1 if it could turn out rare, 2 if it could be anything, 3 if it's a legendary already.
func _riding() -> int:
	var i := _done / 3
	if i >= stock().size(): return 0
	var n: int = stock()[i].n
	if _done % 3 == 2: return 3 if n >= 990 else 0
	return {7: 1, 9: 2}.get(n / 100, 0) if _done % 3 == 1 else 0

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
