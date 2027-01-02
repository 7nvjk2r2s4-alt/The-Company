class_name Pad
extends CanvasLayer
## Playing with a controller. The stick or the cross moves a ring between the things you could click, and the
## bottom button clicks them: it moves the same pointer and sends the same clicks a mouse would, so everything
## lights up and answers as it always does.
##
## A screen joins in by adding itself to the group "pad". All of these are optional:
##   pad_spots() -> Array    the Rect2s you could click now, in 1280 by 720. Without it, every button inside counts
##   pad_first() -> Vector2  where the ring starts. Without it, on the first of them
##   pad_page() -> String    changes when the screen turns into something else, so the ring starts again
##   pad_move(way, at) -> bool     a push while the ring is at `at`. True if the screen has dealt with it
##   pad_button(button) -> bool    a button. True if the screen has dealt with it
##   pad_hints() -> Array    what the buttons do here, as [name, word], and pad_hints_at() -> Vector2 for where
## The screen in front is the last one in the tree you can see. Things in the group that sit inside it count too.
## With nothing to click, the bottom button clicks the middle of the screen, which is how you hurry things along.

const MADE_UP := 77               # the device on the mouse events that come from here
const FIRST := 0.35               # held down, the ring goes again after this long...
const AGAIN := 0.12               # ...and then this often
const NOWHERE := Vector2(1279, 719)
const WAYS := {JOY_BUTTON_DPAD_UP: Vector2.UP, JOY_BUTTON_DPAD_DOWN: Vector2.DOWN, JOY_BUTTON_DPAD_LEFT: Vector2.LEFT, JOY_BUTTON_DPAD_RIGHT: Vector2.RIGHT}
const HIS := {JOY_BUTTON_A: "dash", JOY_BUTTON_B: "dash", JOY_BUTTON_X: "hustle", JOY_BUTTON_Y: "strike"}

enum Make { XBOX, PLAYSTATION, NINTENDO }

var game: Node
var active := false               # the controller is what you used last
var holding := Vector2.ZERO       # which way you're pushing
var at := Vector2(640, 360)       # where the ring is
var on := false                   # and whether it's round anything
static var make := Make.XBOX      # whose names the buttons go by
var _device := 0
var _stick := Vector2.ZERO
var _cross := {}
var _wait := 0.0
var _page := ""
var _sent := Vector2.ZERO
var _tell := 0                    # frames to go on saying where the pointer is, while things settle
var _ring := Rect2()
var _spot := Rect2()
var _t := 0.0
var _sheet := Control.new()

func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.draw.connect(_draw_it)
	add_child(_sheet)
	Input.joy_connection_changed.connect(_plugged)

## Keeps him back while he walks.
func back_held() -> bool: return active and holding == Vector2.LEFT

func _input(e: InputEvent) -> void:
	if e is InputEventJoypadButton:
		var woke: bool = e.pressed and _wake(e.device)
		if WAYS.has(e.button_index):
			if e.pressed: _cross[e.button_index] = true
			else: _cross.erase(e.button_index)
			_push(woke)
		elif e.pressed: _press(e.button_index, woke)
		get_viewport().set_input_as_handled()
	elif e is InputEventJoypadMotion:
		if e.axis == JOY_AXIS_LEFT_X: _stick.x = e.axis_value
		elif e.axis == JOY_AXIS_LEFT_Y: _stick.y = e.axis_value
	elif e is InputEventMouseMotion:
		if e.device == MADE_UP: pass
		elif e.relative.length() > 2.0: _sleep()
		else: _tell = 2                            # a browser says it moved when it didn't. Put the pointer back
	elif e is InputEventMouseButton and e.device != MADE_UP or e is InputEventKey and e.pressed: _sleep()

## True if the mouse or the keys were what you'd used last.
func _wake(device: int) -> bool:
	_device = device
	if active: return false
	active = true
	on = false
	_page = ""
	var who := Input.get_joy_name(device).to_lower()
	make = Make.XBOX
	for s in ["sony", "playstation", "dualshock", "dualsense", "ps3", "ps4", "ps5", "054c", "wireless controller"]: if who.contains(s) and not who.contains("xbox"): make = Make.PLAYSTATION
	for s in ["nintendo", "switch", "joy-con", "057e"]: if who.contains(s): make = Make.NINTENDO
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	return true

func _sleep() -> void:
	if not active: return
	active = false
	on = false
	holding = Vector2.ZERO
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _plugged(device: int, there: bool) -> void:
	if there or device != _device: return
	_cross.clear()
	_stick = Vector2.ZERO
	holding = Vector2.ZERO
	if active: game.unplugged()
	_sleep()

## Which way you're pushing now. `woke` if this push is what told us there's a controller: then it only shows you the ring.
func _push(woke := false) -> void:
	var way := Vector2.ZERO
	for b in _cross: way += WAYS[b]
	if way == Vector2.ZERO and _stick.length() > (0.35 if holding != Vector2.ZERO else 0.55): way = _stick
	if way != Vector2.ZERO: way = Vector2(signf(way.x), 0) if absf(way.x) > absf(way.y) else Vector2(0, signf(way.y))
	if way == holding: return
	holding = way
	_wait = FIRST
	if way == Vector2.ZERO: return
	if game.walking():
		if way.y != 0.0: game.pick_door(int(way.y))
	elif woke: _look()
	else: _go(way)

func _process(delta: float) -> void:
	_t += delta
	if _cross.is_empty(): _push(_stick.length() > 0.55 and _wake(_device))
	_sheet.visible = active
	if not active: return
	if game.walking():
		_off()
	else:
		if holding != Vector2.ZERO:
			_wait -= minf(delta, 0.05)
			if _wait <= 0.0:
				_wait = AGAIN
				_go(holding)
		_look()
		if on and (_tell > 0 or _sent != at): _point(at)
		_tell -= 1
	_ring = Rect2(_ring.position.lerp(_spot.position, minf(1.0, delta * 26.0)), _ring.size.lerp(_spot.size, minf(1.0, delta * 26.0)))
	_sheet.queue_redraw()

# --- What there is to press ---------------------------------------------------

## The screen in front.
func screen() -> Node:
	var front: Node = null
	for n in get_tree().get_nodes_in_group("pad"): if n.is_visible_in_tree(): front = n
	var up := front.get_parent() if front else null
	while up:
		if up.is_in_group("pad"): front = up
		up = up.get_parent()
	return front

func spots() -> Array[Rect2]:
	var out: Array[Rect2] = []
	var front := screen()
	if front == null: return out
	for n in get_tree().get_nodes_in_group("pad"):
		if n != front and not front.is_ancestor_of(n) or not n.is_visible_in_tree(): continue
		for r: Rect2 in n.pad_spots() if n.has_method("pad_spots") else buttons(n):
			if not out.any(func(q): return q.get_center().distance_to(r.get_center()) < 6.0): out.append(r)
	return out

## Every button inside something that can be pressed now.
static func buttons(of: Node) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for c in of.get_children():
		if not c is Control or not c.visible: continue
		if c is BaseButton and not c.disabled or c is Dial: out.append(place(c))
		out.append_array(buttons(c))
	return out

static func place(c: Control) -> Rect2: return c.get_global_transform() * Rect2(Vector2.ZERO, c.size)

## Finds the ring's place again. Things move, and go.
func _look() -> void:
	var front := screen()
	var page := "" if front == null else "%d %s" % [front.get_instance_id(), front.pad_page() if front.has_method("pad_page") else ""]
	var all := spots()
	if all.is_empty():
		_page = page
		_off()
		return
	if page != _page or not on:
		at = front.pad_first() if front.has_method("pad_first") else all[0].get_center()
		_tell = 4
	_page = page
	var best := all[0]
	for r in all: if r.get_center().distance_squared_to(at) < best.get_center().distance_squared_to(at): best = r
	if not on: _ring = best.grow(30.0)
	on = true
	at = best.get_center()
	_spot = best

func _off() -> void:
	if on: _point(NOWHERE)
	on = false

## Moves to the nearest thing that way. Straight ahead counts for more than off to one side.
func _go(way: Vector2) -> void:
	var front := screen()
	_look()
	if front == null or not on: return
	if front.has_method("pad_move") and front.pad_move(way, at):
		_tell = 4
		return
	var best := INF
	var to := at
	for r in spots():
		var d := r.get_center() - at
		var along := d.dot(way)
		var side := absf(d.dot(Vector2(-way.y, way.x)))
		if along < 5.0 or side > along * 3.5: continue
		var far := along + side * 2.2
		if far < best:
			best = far
			to = r.get_center()
	if to == at: return
	go_to(to)
	game.sound.play("tick", -17.0)

## Puts the ring on whatever is nearest to `p`.
func go_to(p: Vector2) -> void:
	at = p
	_tell = 4
	_look()

# --- Pressing it ----------------------------------------------------------------

func _press(b: int, woke: bool) -> void:
	if b == JOY_BUTTON_START:
		game.pad_start()
		return
	if game.walking():
		if game.at_box(): if b in [JOY_BUTTON_A, JOY_BUTTON_B]: game.answer_box(b == JOY_BUTTON_A)
		elif HIS.has(b): game.ask_him(HIS[b])
		return
	_look()
	if woke and on and b == JOY_BUTTON_A: return      # the first press shows you where you are
	var front := screen()
	if front and front.has_method("pad_button") and front.pad_button(b):
		_tell = 4
		return
	if b == JOY_BUTTON_A: click()
	elif b == JOY_BUTTON_B: game.pad_back()

## A click where the ring is, or in the middle of the screen if there's nothing for it to be round.
func click(p := at if on else Vector2(640, 360)) -> void:
	_point(p)
	_mouse(p, true)
	await get_tree().process_frame
	_mouse(p, false)
	_tell = 4

func _mouse(p: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	_send(e, p)
	Input.flush_buffered_events()

func _point(p: Vector2) -> void:
	_sent = p
	_send(InputEventMouseMotion.new(), p)

func _send(e: InputEventMouse, p: Vector2) -> void:
	e.device = MADE_UP
	e.position = get_tree().root.get_final_transform() * p
	e.global_position = e.position
	Input.parse_input_event(e)

# --- Drawing ----------------------------------------------------------------------

func _draw_it() -> void:
	if on:
		var r := _ring.grow(6.0 + 1.5 * sin(_t * 5.0))
		_sheet.draw_rect(r, Look.INK, false, 8.0)
		_sheet.draw_rect(r, Look.GOLD, false, 3.5)
	if game.walking(): return
	var front := screen()
	if front == null: return
	var all: Array = front.pad_hints() if front.has_method("pad_hints") else ([["A", Story.UI.pad_choose]] if on else [])
	if not all.is_empty(): hints(_sheet, all, front.pad_hints_at() if front.has_method("pad_hints_at") else Vector2(640, 693))

## A strip of buttons and what they do, with its middle at `mid`. `side` 2 puts its right end there instead.
static func hints(ci: CanvasItem, all: Array, mid: Vector2, side := 1) -> void:
	var w := 20.0
	for h in all: w += glyph_wide(h[0]) + _word_wide(h[1])
	var x := mid.x - w * side * 0.5
	Look.slip(ci, Rect2(x, mid.y - 17, w, 34), Look.INK, Look.PAPER_LIGHT, 3.0)
	x += 18.0
	for h in all:
		var g := glyph_wide(h[0])
		glyph(ci, Vector2(x + g * 0.5, mid.y), h[0])
		Look.text(ci, Look.hand, Vector2(x + g + 7, mid.y + 6), h[1], 18, Look.INK)
		x += g + _word_wide(h[1])

static func _word_wide(word: String) -> float: return Look.wide(Look.hand, word, 18) + 26.0 if word != "" else 5.0

const NAMES := {
	Make.XBOX: {"Start": "Menu"}, Make.PLAYSTATION: {"Start": "Options", "LB": "L1", "RB": "R1"},
	Make.NINTENDO: {"A": "B", "B": "A", "X": "Y", "Y": "X", "Start": "+", "LB": "L", "RB": "R"},
}

static func name_of(b: String) -> String: return NAMES[make].get(b, b)
static func glyph_wide(b: String) -> float: return 24.0 if b in ["A", "B", "X", "Y"] or ARMS.has(b) else Look.wide(Look.head, name_of(b), 14) + 14.0

const ARMS := {"up down": [Vector2.UP, Vector2.DOWN], "left right": [Vector2.LEFT, Vector2.RIGHT], "left": [Vector2.LEFT]}

## One button: a letter in a circle, a shape if it's a PlayStation one, the cross, or a shoulder.
static func glyph(ci: CanvasItem, mid: Vector2, b: String) -> void:
	if ARMS.has(b):
		cross(ci, mid, 12.0, ARMS[b])
		return
	if not b in ["A", "B", "X", "Y"]:
		var w := glyph_wide(b)
		ci.draw_rect(Rect2(mid.x - w * 0.5, mid.y - 11, w, 22), Look.INK)
		Look.text(ci, Look.head, mid + Vector2(0, 5), name_of(b), 14, Look.PAPER_LIGHT, 1)
		return
	Look.disc(ci, mid, 12.0, Look.INK)
	if make != Make.PLAYSTATION:
		Look.text(ci, Look.head, mid + Vector2(0, 5.5), name_of(b), 15, Look.PAPER_LIGHT, 1)
		return
	var c := Look.PAPER_LIGHT
	match b:
		"A": for s in [-1.0, 1.0]: ci.draw_line(mid - Vector2(5, 5 * s), mid + Vector2(5, 5 * s), c, 2.0, true)
		"B": Look.arc(ci, mid, 5.5, 0, TAU, c, 2.0)
		"X": ci.draw_rect(Rect2(mid - Vector2(5, 5), Vector2(10, 10)), c, false, 2.0)
		"Y": Look.thread(ci, PackedVector2Array([mid + Vector2(0, -6), mid + Vector2(6, 4), mid + Vector2(-6, 4), mid + Vector2(0, -6)]), c, 2.0)

## The cross, with the arms you'd push filled in.
static func cross(ci: CanvasItem, mid: Vector2, r: float, ways: Array) -> void:
	var a := r * 0.36
	var shape := PackedVector2Array()
	for i in 4:
		var q := Vector2.UP.rotated(i * PI * 0.5)
		var s := Vector2(-q.y, q.x)
		shape.append_array([mid + q * a - s * a, mid + q * r - s * a, mid + q * r + s * a])
	Look.outline(ci, shape, Look.INK, 1.5 if r < 15.0 else 2.5)
	for q: Vector2 in ways:
		var s := Vector2(-q.y, q.x)
		Look.fill(ci, PackedVector2Array([mid + q * a * 0.6 - s * a, mid + q * r - s * a, mid + q * r + s * a, mid + q * a * 0.6 + s * a]), Look.INK)
