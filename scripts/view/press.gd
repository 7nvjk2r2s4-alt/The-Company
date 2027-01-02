class_name Press
extends Control
## The power-up screen. First it's his turn: the three things people gave him, how rare each one is, and
## which he takes. They stay at the top of the page while the press prints your three notes.
##
## Every note gets the same first strike. A common is finished by it. A rare is not, so the plate comes
## down again, and an epic takes three. For a legendary the plate lifts and nothing comes: the lights go
## out, and a blacklight finds what is hidden in the paper. Nothing else in the game turns the lights off.

signal picked(id: String)

const NOTE := Vector2(380, 214)
const APART := 402.0
const TOP := 290.0
const BEAM := 236.0                   # the beam the plates hang from
const HIS := Vector2(272, 148)
const HIS_BIG := 1.36                 # on his turn they're as big as your notes will be
const OFFERED := 1.9                  # seconds he spends making up his mind
const LANDS := 2.05                   # when a legendary of his is put down, by itself, on the top note of his whistle

var game: Node
var _his: Array[Dictionary] = []      # {id, at, side}
var _took := 0.0                      # how much of the ring round the one he wants he has drawn
var _aside := 0.0                     # 0 = his turn, 1 = they've gone up out of your way
var _why := ""                        # his reason
var _best := ""                       # the legendary among his three, if there is one
var _warm := 0.0                      # and how far somebody's turned the lamp on over it
var _is_him := false                  # you're him, so they're yours to pick from
var _open_hand := false               # and you can now
var _on: Ticket                       # "Your turn"
var _notes: Array[Dictionary] = []    # {id, x, strikes, done, slide, pop, plate, gone, spoiled, thread}
var _their_pick := ""
var _choice := ""
var _go := 0                          # goes up with every draw, so an old one stops
var _fast := false
var _ready_now := false
var _still := 0.0                     # seconds they've all been lying there to look at
var _dark := 0.0
var _lamp := -400.0                   # where the blacklight is pointing
var _found := 0.0
var _gild := 0.0                      # 1 = the whole world is printed in gold
var _star := {}                       # the note that did it
var _light: Tween
var _letters := {}                    # every painted word in the building -> what color it is when the lights are on
var _plates := {}                     # and every plain board they're painted on
var _gold := 0.0
var _off := 0.0
var _sheet := 1.0                     # the clean paper everything here lies on
var _again: Array[Lever] = []
var _none: Ticket
var _t := 0.0
var _beam := 0.0                      # the press coming down into place
var _turn := 0.0                      # its wheels
var _open := [1.0, 1.0, 1.0]          # how far each plate is folded up

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	add_to_group("pad")
	for i in 3:
		var b := Lever.new("", Rect2(640 + (i - 1) * APART - 186, 536, 372, 104))
		b.pressed.connect(func(): again(i))
		add_child(b)
		_again.append(b)
	_none = Ticket.new(Story.UI.none_next, Rect2(500, 648, 280, 50))
	_none.pressed.connect(func(): _leave(""))
	add_child(_none)
	_on = Ticket.new(Story.UI.your_turn, Rect2(520, 612, 240, 56))
	_on.heavy = true
	_on.size_big = 22
	_on.visible = false
	_on.pressed.connect(go_on)
	add_child(_on)

func start(his: Array[String], pick: String, mine: Array[String]) -> void:
	_go += 1
	_his.clear(); _notes.clear()
	_their_pick = pick
	_choice = ""
	_fast = false; _ready_now = false
	_dark = 0.0; _gild = 0.0; _sheet = 1.0; _star = {}; _found = 0.0; _lamp = -400.0
	_gilt(0.0)
	_best = ""; _warm = 0.0
	for id in his: if PowerUps.info(id).rarity == PowerUps.LEGENDARY: _best = id
	var laid := his.duplicate()
	if _best != "" and his.size() == 3:                # it goes in the middle, and last
		laid.erase(_best)
		laid.insert(1, _best)
	for i in laid.size(): _his.append({"id": laid[i], "at": -0.4 - i * 0.45 if laid[i] != _best else 1.0 - 2.6 * LANDS, "side": (i - (laid.size() - 1) * 0.5)})
	_took = 0.0
	_aside = 1.0 if his.is_empty() else 0.0
	_is_him = not his.is_empty() and pick == ""
	_open_hand = false
	_why = PowerUps.why(his, pick, game.run.layout) if pick != "" else ""
	for i in mine.size(): _notes.append(_blank(mine[i], i))
	_beam = 0.0
	_t = 0.0
	visible = true
	_run(_go)

## Leaves in the middle of whatever it was doing, with the lights on.
func stop() -> void:
	_go += 1
	if _light: _light.kill()
	if _dark > 0.0 or _gild > 0.0: game.sound.hush(0.0)
	_dark = 0.0; _gild = 0.0
	_gilt(0.0)
	if game.view: _lights(0.0)
	visible = false

## If a note was on its way to your pile when you left, it's in your pile.
func settle() -> void:
	if not visible or _choice == "": return
	stop()
	picked.emit("" if _choice == "none" else _choice)

func _blank(id: String, i: int) -> Dictionary:
	return {"id": id, "slot": i, "strikes": 0, "done": false, "slide": 1.0, "pop": 0.0, "plate": 0.0, "gone": 0.0, "spoiled": 0.0, "thread": 0.0, "chosen": 0.0, "a": 0.0, "b": 0.0, "squash": 0.0, "signed": 0.0}

func _rarity(n: Dictionary) -> int: return PowerUps.info(n.id).rarity

# --- The show -------------------------------------------------------------------

func _run(go: int) -> void:
	await _wait(0.1)
	if not _his.is_empty():
		var best: int = _his.map(func(h): return PowerUps.info(h.id).rarity).max()
		await _wait(0.9)
		if go != _go: return
		if best == PowerUps.LEGENDARY: game.sound.play("his_best", -4.0)
		elif best > PowerUps.COMMON: game.sound.play("rare" if best == PowerUps.RARE else "epic", -9.0)
		if _best != "":
			await _wait(LANDS - 0.9)
			if go != _go: return
		if _is_him:
			_open_hand = true
			return
		await _wait(OFFERED)
		if go != _go: return
		for h in _his: h.at = maxf(h.at, 1.0)
		_took = 0.01
		if _best == "": game.sound.play("given")
		_fast = false
		# Nothing of yours happens until you've seen what he took.
		while _aside <= 0.0 and go == _go: await get_tree().process_frame
		if go != _go: return
		_fast = false
		await _wait(0.45)
	if go != _go: return
	_beam = 0.001
	game.sound.play("windup", -12.0)
	await _wait(0.35)
	for n in _notes:
		if go != _go: return
		n.slide = 0.999
		game.sound.play("note_slide", -4.0)
		await _wait(0.12)
	await _wait(0.45)
	await _print(go, _notes)
	if go == _go: _ready_now = true

## Brings the plate down on every unfinished note until they are all finished.
func _print(go: int, notes: Array) -> void:
	for strike in range(1, 4):
		var left := notes.filter(func(n): return not n.done and (strike == 1 or _rarity(n) < PowerUps.LEGENDARY)) \
			.filter(func(n): return _rarity(n) != PowerUps.MERGER)
		if left.is_empty(): break
		game.sound.play("press_ready", -8.0 + strike * 2.0)
		for n in left: n.plate = 0.001
		await _wait(0.30 + 0.12 * strike)
		if go != _go: return
		for n in left:
			n.plate = 1.0
			n.strikes = strike
			n.done = strike >= _rarity(n) + 1 and _rarity(n) < PowerUps.LEGENDARY
			if n.done: n.pop = 1.0
		game.sound.play("press_%d" % strike)
		game.jolt([0.35, 0.6, 0.9][strike - 1])
		_jolt = [0.4, 0.7, 1.0][strike - 1]
		if strike == 3:
			for id in game.view._props: game.view.flash(id)
			for n in left: n.thread = 0.01
		await _wait(0.16)
		for n in left: n.plate = 2.0
		var best := 0
		for n in left: if n.done: best = maxi(best, _rarity(n))
		if best == PowerUps.RARE: game.sound.play("rare", -4.0)
		elif best == PowerUps.EPIC: game.sound.play("epic", -2.0)
		await _wait(0.42 + 0.1 * strike)
		if go != _go: return
	for n in notes: if go == _go and not n.done and _rarity(n) == PowerUps.MERGER: await _merge(go, n)
	for n in notes: if go == _go and not n.done: await _legendary(go, n)

## Two notes you already hold go under the same plate. It takes two goes to make them one.
func _merge(go: int, n: Dictionary) -> void:
	_fast = false
	for half in ["a", "b"]:
		n[half] = 0.001
		game.sound.play("note_slide", -1.0)
		await _wait(0.5)
		if go != _go: return
	await _wait(0.25)
	for strike in 2:
		game.sound.play("press_ready", -4.0 + strike * 3.0)
		n.plate = 0.001
		await _wait(0.5 + 0.35 * strike)
		if go != _go: return
		n.plate = 1.0
		n.squash = (strike + 1) * 0.5
		game.sound.play("press_%d" % (strike + 2))
		game.jolt(0.6 + 0.4 * strike)
		_jolt = 0.7 + 0.5 * strike
		await _wait(0.16 + 0.5 * strike)
		if strike == 1:
			n.strikes = 5
			n.done = true
			n.pop = 1.0
			game.sound.play("merger")
			for id in game.view._props: game.view.flash(id)
		n.plate = 2.0
		await _wait(0.6)
		if go != _go: return

func _legendary(go: int, n: Dictionary) -> void:
	_fast = false
	game.sound.play("press_ready", -2.0)
	n.plate = 0.001
	await _wait(0.42)
	if go != _go: return
	# The plate never lands.
	game.sound.hush(8.0)
	n.plate = 0.0
	_dark = 1.0
	_aim(-400.0, 0.0)
	_letters = {}
	for l in game.view.find_children("*", "Label3D", true, false): if l.modulate.a > 0.0: _letters[l] = [l.modulate, l.outline_modulate]
	_plates = {}
	for m in game.view.building.find_children("*", "MeshInstance3D", true, false):
		var paint: Material = m.material_override if m.material_override != null else (m.mesh.surface_get_material(0) if m.mesh != null and m.mesh.get_surface_count() > 0 else null)
		if paint is StandardMaterial3D and paint.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED: _plates[paint] = paint.albedo_color
	_lights(1.0)
	await _wait(0.6)
	if go != _go: return
	game.sound.play("lamp_click")
	_aim(-120.0, 0.13)
	await _wait(0.15)
	game.sound.play("uv_hum")
	var x := _rect(n).get_center().x
	await _sweep(1390.0, 1.3)
	await _sweep(x - 90.0, 1.0)
	await _sweep(x, 0.5)
	if go != _go: return
	_found = 0.01
	game.sound.play("secret_" + n.id, -4.0)
	_light = create_tween()
	_light.tween_method(func(w): _aim(_lamp, w), 0.13, 1.6, 0.6)
	await _wait(0.75)
	if go != _go: return
	# Gold. Not on the note: on everything. Every line in the building is money for two seconds.
	n.strikes = 4
	n.done = true
	n.pop = 1.0
	_gild = 1.0
	_star = n
	_dark = 0.0
	_sheet = 0.0
	_aim(-400.0, 0.0)
	_gilt(1.0)
	_jolt = 1.2
	game.jolt(0.8)
	game.sound.play("legendary", 1.0)
	for id in game.view._props: game.view.flash(id)
	await _wait(1.9)
	if go != _go: return
	_light = create_tween()
	_light.tween_method(_lights, 1.0, 0.0, 0.5)
	_light.parallel().tween_property(self, "_sheet", 1.0, 0.7)
	_light.parallel().tween_property(self, "_gild", 0.0, 0.7)
	_light.tween_method(_gilt, 1.0, 0.0, 2.2)
	await _wait(0.75)
	_star = {}

func _gilt(k: float) -> void:
	RenderingServer.global_shader_parameter_set("gilt", k)
	_gold = k
	_sign_painter()

func _lights(k: float) -> void:
	RenderingServer.global_shader_parameter_set("blacklight", k)
	_off = k
	_sign_painter()
	if k <= 0.0: _aim(-400.0, 0.0)
	game.view.env.background_color = Look.dark(game.view.floor_no).lerp(Look.NIGHT, k)

## Lettering isn't printed by the shaders, so the signs on the walls and the one on the roof have to be told:
## off is off, and gold is gold.
func _sign_painter() -> void:
	for l in _letters:
		if not is_instance_valid(l): continue
		for i in 2:
			var ink: Color = _letters[l][i]
			var now := ink.lerp(Look.GOLD if i == 0 else Color.BLACK, _gold * ink.a)
			now.a = ink.a * (1.0 - _off * (1.0 - _gold))
			if i == 0: l.modulate = now
			else: l.outline_modulate = now
	for paint in _plates: paint.albedo_color = Color((_plates[paint] as Color).lerp(Color.BLACK, maxf(_off, _gold)), _plates[paint].a)

## Points the blacklight at the building behind as well as at the notes.
func _aim(x: float, wide: float) -> void:
	_lamp = x
	RenderingServer.global_shader_parameter_set("lamp", Vector2(x / 1280.0, wide))

func _sweep(to: float, seconds: float) -> void:
	var from := _lamp
	var t := 0.0
	while t < seconds and not _fast:
		await get_tree().process_frame
		t += _tick()
		_aim(lerpf(from, to, smoothstep(0.0, 1.0, t / seconds)), 0.13)
	_aim(to, 0.13)

func _wait(seconds: float) -> void:
	var t := 0.0
	while t < seconds and not _fast:
		await get_tree().process_frame
		t += _tick()

func _tick() -> float: return 0.0 if game.front.visible else minf(get_process_delta_time(), 0.05)

## Whether it's in the middle of something, and not waiting for you.
func busy() -> bool: return visible and not ready_to_choose() and not (his_turn() and (_open_hand or _on.visible))

# --- Choosing --------------------------------------------------------------------

## A moment after the last one stops moving, so nobody takes a note they never saw with a double click.
func ready_to_choose() -> bool: return visible and _ready_now and _choice == "" and _still > 0.35
func skip() -> void: _fast = true
func his_turn() -> bool: return visible and _aside <= 0.0

## Hurries him up if he's still choosing. Once he has, it's your turn.
func go_on() -> void:
	if not his_turn() or _is_him: return
	if _took <= 0.0: skip()
	elif _took >= 0.5:
		_aside = 0.01
		game.sound.play("note_slide", -4.0)
func note_rect(i: int) -> Rect2: return _rect(_notes[i])

func pad_page() -> String: return "his" if his_turn() else ("yours" if ready_to_choose() else "printing")
func pad_spots() -> Array[Rect2]:
	var out: Array[Rect2] = []
	if his_turn() and _is_him and _open_hand: for h in _his: out.append(his_rect(h).grow_individual(0, 24, 0, 0))      # and the tag on top
	if ready_to_choose(): for n in _notes: if n.spoiled <= 0.0: out.append(_rect(n))
	out.append_array(Pad.buttons(self))
	return out
func pad_first() -> Vector2: return pad_spots()[1 if pad_spots().size() > 2 else 0].get_center()
func pad_hints() -> Array:
	if _is_him and not _open_hand or _choice != "": return []
	return [["A", Story.UI.pad_choose if not pad_spots().is_empty() else Story.UI.pad_on]]
func pad_hints_at() -> Vector2: return Vector2(1150, 693)

func _gui_input(e: InputEvent) -> void:
	if not (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT): return
	accept_event()
	if _t < 0.4: return              # the second half of a double click on the last page
	if _is_him:
		for h in _his: if his_rect(h).has_point(e.position): keep(h.id)
		return
	if his_turn():
		go_on()
		return
	if not ready_to_choose():
		skip()
		return
	for n in _notes: if n.spoiled <= 0.0 and _rect(n).has_point(e.position): choose(n.id)

## Where one of his three is, on his turn.
func his_rect(h: Dictionary) -> Rect2:
	var s := HIS * HIS_BIG
	return Rect2(Vector2(640 + h.side * APART, 345) - s * 0.5, s)

## You're him, and this is the one you're keeping.
func keep(id: String) -> void:
	if not _open_hand: return
	_open_hand = false
	_their_pick = id
	_took = 0.01
	game.sound.play("given")
	_leave(id, 1.1)

func choose(id: String) -> void:
	if not ready_to_choose(): return
	for n in _notes:
		if n.id == id: n.chosen = 0.01
		elif n.spoiled <= 0.0: n.gone = 0.01
	game.sound.play("note_slide")
	game.sound.play("keep")
	_leave(id)

func _leave(id: String, after := 0.65) -> void:
	_choice = id if id != "" else "none"
	_ready_now = false
	_fast = false
	var go := _go
	await _wait(after)
	if go != _go: return
	visible = false
	picked.emit(id)

## Pay to put one note back under the plate. It comes out better, or it comes out ruined.
func again(i: int) -> void:
	if not ready_to_choose() or i >= _notes.size(): return
	var n := _notes[i]
	if n.spoiled > 0.0 or not game.run.can_reprint(n.id): return
	_again[i].pull()
	_ready_now = false
	_fast = false
	var go := _go
	var out: Dictionary = game.run.reprint(n.id)
	game.sound.play("till", -2.0)
	n.done = false
	game.sound.play("press_ready", 0.0)
	n.plate = 0.001
	await _wait(1.1)
	if go != _go: return
	if out.ok:
		n.id = out.id
		var top := _rarity(n)
		if top == PowerUps.LEGENDARY:
			n.strikes = 1
			await _legendary(go, n)
		else:
			n.plate = 1.0
			n.strikes = top + 1
			n.done = true
			n.pop = 1.0
			if top == PowerUps.EPIC: n.thread = 0.01
			_jolt = 1.0
			game.jolt(0.8)
			game.sound.play("press_3")
			game.sound.play(["place", "rare", "epic"][top], -1.0)
			await _wait(0.16)
			n.plate = 2.0
	else:
		n.plate = 1.0
		n.done = true
		_jolt = 0.6
		game.sound.play("press_2")
		await _wait(0.12)
		n.plate = 2.0
		n.spoiled = 0.01
		game.sound.play("spoiled")
	await _wait(0.4)
	if go == _go: _ready_now = true

# --- Every frame ------------------------------------------------------------------

var _jolt := 0.0

func _process(delta: float) -> void:
	if not visible or game.front.visible: return
	var dt := minf(delta, 0.05)
	_t += dt
	_jolt = maxf(0.0, _jolt - dt * 3.0)
	_still = _still + dt if _ready_now and _notes.all(func(n): return n.slide <= 0.0) else 0.0
	if _beam > 0.0: _beam = minf(1.0, _beam + dt * 2.4)
	for i in _notes.size():
		var folded := _fold(_notes[i].plate)
		_turn += absf(folded - _open[i]) * 1.6
		_open[i] = folded
	if _found > 0.0: _found = minf(1.0, _found + dt * 2.0)
	for h in _his:
		h.at += dt * 2.6
		if h.id == _best and h.at > 0.2: _warm = minf(1.0, _warm + dt * 1.6)
	if _took > 0.0: _took = minf(1.0, _took + dt * 1.7)
	if _aside > 0.0: _aside = minf(1.0, _aside + dt * 2.4)
	_on.visible = his_turn() and _took >= 1.0 and not _is_him
	for n in _notes:
		if n.slide < 1.0: n.slide = maxf(0.0, n.slide - dt * 3.4)
		n.pop = maxf(0.0, n.pop - dt * 2.2)
		if n.plate > 0.0 and n.plate < 1.0: n.plate = minf(0.9, n.plate + dt * 3.0)
		elif n.plate >= 2.0:
			n.plate += dt * 2.6
			if n.plate >= 3.0: n.plate = 0.0
		if n.thread > 0.0: n.thread = minf(1.0, n.thread + dt * 1.4)
		if n.spoiled > 0.0: n.spoiled += dt
		if n.gone > 0.0: n.gone += dt
		if n.done: n.signed = minf(1.0, n.signed + dt * 0.8)
		for half in ["a", "b"]: if n[half] > 0.0: n[half] = minf(1.0, n[half] + dt * 2.4)
		if n.chosen > 0.0: n.chosen += dt
	var open := ready_to_choose()
	var first_ever: bool = Records.runs == 0 and game.run.attempt <= 2      # one thing at a time
	for i in 3:
		var b := _again[i]
		var there: bool = i < _notes.size() and _notes[i].spoiled <= 0.0 and open and not first_ever
		b.visible = (there and _rarity(_notes[i]) < PowerUps.LEGENDARY) or b._pull > 0.0
		if b.visible and there:
			b.disabled = not game.run.can_reprint(_notes[i].id)
			b.big = Story.UI.again
			b.good = roundi(game.run.reprint_odds(_notes[i].id) * 10.0)
			b.words = Story.UI.again_odds % b.good
			b.price = game.run.reprint_cost()
	_none.visible = open and _notes.all(func(n): return n.spoiled > 0.0)
	queue_redraw()

## A plate folds down a little, hangs there shivering, drops, and folds away again.
func _fold(p: float) -> float:
	if p <= 0.0: return 1.0
	if p < 1.0: return 1.0 - 0.34 * sqrt(p) + 0.012 * sin(_t * 70.0) * p
	if p < 2.0: return 0.0
	return smoothstep(2.0, 3.0, p)

func _rect(n: Dictionary) -> Rect2:
	var y: float = TOP + 520.0 * pow(n.slide, 2.0)
	return Rect2(Vector2(640 + (n.slot - 1) * APART - NOTE.x * 0.5, y), NOTE)

func _draw() -> void:
	var shake := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _jolt * _jolt * 9.0
	draw_set_transform(shake)
	var lit := _dark <= 0.0 and _gild < 1.0
	if lit:
		draw_rect(Rect2(-20, -20, 1320, 760), Color(Look.dark(game.view.floor_no), 0.9 * _sheet))
		var ink := Look.pale(game.view.floor_no)
		Deco.burst(self, Vector2(640, 168), 60.0, 620.0, 21, Color(ink, 0.05 * _sheet), PI, TAU)
		Deco.frame(self, Rect2(7, 7, 1266, 706), Color(ink, 0.8 * _sheet), 7.0, 0.8)
		if _sheet >= 1.0: _draw_his(shake)
		if _his.is_empty(): _draw_floor(ink)
	var said := Story.UI.pick if ready_to_choose() else ""
	if _notes.size() > 0 and _notes.all(func(n): return n.spoiled > 0.0): said = Story.UI.none_left
	var under := _notes.filter(func(n): return n.chosen <= 0.0 and n != _star)
	under.sort_custom(func(a, b): return (_rarity(a) == PowerUps.MERGER) < (_rarity(b) == PowerUps.MERGER))      # two halves on their way need the room
	for n in under: _draw_slot(n, shake)
	if lit and _beam > 0.0:
		var y := BEAM - 330.0 * pow(1.0 - minf(_beam, _sheet), 3.0)
		draw_set_transform(shake)
		for n in _notes: NoteCard.plate(self, Vector2(640 + (n.slot - 1) * APART, y + 18), NOTE + Vector2(12, 42), _open[n.slot])
		NoteCard.press(self, y, _turn, said)
	if not _star.is_empty(): _draw_slot(_star, shake)
	for n in _notes: if n.chosen > 0.0: _draw_slot(n, shake)
	draw_set_transform(shake)
	if _dark > 0.0: _draw_lamp()
	if lit and _sheet >= 1.0:
		Look.text(self, Look.number, Vector2(1250, 52), str(game.run.money), 34, Look.PAPER_LIGHT, 2)
		Look.coin(self, Vector2(1250 - Look.wide(Look.number, str(game.run.money), 34) - 20, 40), 12)

## The first draw of a run comes before he does, so the floor he's about to walk into has the top of the page.
func _draw_floor(ink: Color) -> void:
	var f: Dictionary = Defs.DEPTS[game.view.dept]
	var worth: String = Look.NOTES[game.view.floor_no].worth
	Look.rosette(self, Vector2(640, 74), 30.0, 52.0, 14, Color(ink, 0.7 * _sheet), _t * 0.05)
	Look.text(self, Look.title, Vector2(640, 92), worth, 48, Color(Look.PAPER_LIGHT, _sheet), 1)
	Look.text(self, Look.sign, Vector2(640, 163), f.name, 38, Color(Look.PAPER_LIGHT, _sheet), 1)
	Look.text(self, Look.hand, Vector2(640, 192), "He isn't here yet.", 20, Color(Look.PAPER_LIGHT, _sheet), 1)

## On his turn they're big and in the middle. On yours they're small, at the top, with the one he took still ringed.
func _draw_his(shake: Vector2) -> void:
	if _his.is_empty(): return
	var up := smoothstep(0.0, 1.0, _aside)
	var big := lerpf(HIS_BIG, 0.92, up)
	var took := smoothstep(0.0, 1.0, _took)
	Look.sharp = big * get_viewport().get_final_transform().get_scale().x
	var warm := smoothstep(0.0, 1.0, _warm) * (1.0 - up)
	for h in _his.filter(func(q): return q.id != _best) + _his.filter(func(q): return q.id == _best):
		if h.id == _best: _draw_warm(warm)
		var k := clampf(h.at, 0.0, 1.0)
		if k <= 0.0: continue
		var his: bool = h.id == _their_pick
		var c := Vector2(640 + h.side * lerpf(APART + 22.0 * warm, 296.0, up), lerpf(345.0, 104.0, up) - 420.0 * pow(1.0 - k, 3.0))
		var hot := _open_hand and his_rect(h).has_point(get_local_mouse_position())
		draw_set_transform(c + shake - Vector2(0, 8.0 if hot else 0.0), h.side * 0.03, Vector2.ONE * big * (1.0 if his else lerpf(1.0, 0.94, took)) * (1.0 + 0.2 * warm if h.id == _best else 1.0))
		var r := Rect2(-HIS * 0.5, HIS)
		GiftCard.face(self, r, h.id, game.run.theirs.get(h.id, 0), 1.0)
		GiftCard.sticker(self, r, h.id, 1.0)
		if not his and took > 0.0: Look.fill(self, Look.shape_of(Rect2(-HIS * 0.5 - Vector2(12, 24), HIS + Vector2(28, 40))), Color(Look.dark(game.view.floor_no), 0.55 * took))
	for h in _his: if h.id == _their_pick and _took > 0.0:
		draw_set_transform(Vector2(640 + h.side * lerpf(APART, 296.0, up), lerpf(345.0, 104.0, up)) + shake, h.side * 0.03, Vector2.ONE * big * (1.0 + 0.2 * warm if h.id == _best else 1.0))
		GiftCard.ring(self, Rect2(-HIS * 0.5 - Vector2(13, 25), HIS + Vector2(26, 38)), _took)
	Look.sharp = 0.0
	draw_set_transform(shake)
	if _is_him:
		Look.text(self, Look.sign, Vector2(640, 120), Story.UI.your_things, 46, Look.PAPER_LIGHT, 1)
		Look.text(self, Look.hand, Vector2(640, 156), Story.UI.your_things_more, 22, Look.PAPER_LIGHT, 1)
		return
	var name: String = PowerUps.info(_their_pick).name
	var there := 1.0 - minf(1.0, _aside * 3.0)
	if there > 0.0:
		Look.text(self, Look.sign, Vector2(640, 120), Story.UI.his_turn % game.run.subject(), 46, Color(Look.PAPER_LIGHT, there), 1)
		Look.text(self, Look.hand, Vector2(640, 156), Story.UI.his_turn_more, 22, Color(Look.PAPER_LIGHT, there), 1)
		if _took >= 0.5:
			Look.text(self, Look.number, Vector2(640, 532), Story.UI.he_took % name, 30, Color(Look.PAPER_LIGHT, there), 1)
			Look.text(self, Look.hand, Vector2(640, 566), _why, 22, Color(Look.PAPER_LIGHT, there), 1)
	if up >= 1.0: Look.text(self, Look.hand, Vector2(640, 206), Story.UI.he_took % name, 19, Look.PAPER_LIGHT, 1)

## The best thing anybody's ever given him, and somebody's turned a lamp on to see his face. An ordinary lamp:
## the blacklight and the gold are the Company's.
func _draw_warm(warm: float) -> void:
	if warm <= 0.0: return
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(0, 0, 1280, 720), Color(Look.dark(game.view.floor_no).darkened(0.5), 0.55 * warm))
	var bulb := Color("ffd9a0")
	for k in 5:
		var w := 430.0 - k * 46.0
		Look.fill(self, PackedVector2Array([Vector2(640 - 34, -10), Vector2(640 + 34, -10), Vector2(640 + w, 560 - k * 8), Vector2(640 - w, 560 - k * 8)]), Color(bulb, 0.035 * warm))
		draw_set_transform(Vector2(640, 560 - k * 8), 0.0, Vector2(1.0, 0.14))
		draw_circle(Vector2.ZERO, w, Color(bulb, 0.035 * warm))
		draw_set_transform(Vector2.ZERO)

## A plate on its way down, resting, or lifting away, and the note under it.
func _draw_slot(n: Dictionary, shake: Vector2) -> void:
	if n.slide >= 1.0: return
	var r := _rect(n)
	var c := r.get_center()
	var turn := 0.0
	var big: float = 1.0 + 0.06 * n.pop
	if n.gone > 0.0:
		c.y += 1500.0 * n.gone * n.gone
		turn = (n.slot - 1) * n.gone * 0.8 + n.gone * 0.3
	if n.spoiled > 0.0:
		turn = -0.10 * minf(1.0, n.spoiled * 4.0)
		c.y += 26.0 * minf(1.0, n.spoiled * 4.0)
	if n.chosen > 0.0:
		var k: float = smoothstep(0.0, 0.6, n.chosen)
		c = c.lerp(Vector2(1210, 110), k * k)
		big = lerpf(1.12, 0.12, k)
	var hot: bool = ready_to_choose() and n.spoiled <= 0.0 and r.has_point(get_local_mouse_position())
	if hot: c.y -= 8.0
	if _rarity(n) == PowerUps.MERGER and not n.done:
		if _dark <= 0.0 and _gild <= 0.0: _draw_halves(n, c + shake)
		return
	draw_set_transform(c + shake, turn, Vector2.ONE * big)
	if n == _star:
		# It comes up off the bed towards you, and settles back when the lights do.
		var near := smoothstep(0.0, 1.0, _gild)
		draw_set_transform(c.lerp(Vector2(640, 340), near) + shake, 0.0, Vector2.ONE * lerpf(big, 1.55 + 0.02 * sin(_t * 2.0), near))
		Look.sharp = 2.0 * get_viewport().get_final_transform().get_scale().x
		NoteCard.face(self, NOTE, n, game.run.yours.get(n.id, 0), Look.GOLD_DARK, _t, false)
		Look.sharp = 0.0
	elif _gild > 0.0:
		if _gild < 1.0: NoteCard.face(self, NOTE, n, game.run.yours.get(n.id, 0), Look.NOTES[game.view.floor_no].ink, _t, false)
		NoteCard.gilded(self, NOTE, n, _t, _gild)
	elif _dark > 0.0: NoteCard.under_blacklight(self, NOTE, n, 0.0 if n.done else _found, _glow_at(c.x), _t)
	else:
		NoteCard.face(self, NOTE, n, game.run.yours.get(n.id, 0), Look.NOTES[game.view.floor_no].ink, _t, hot)
		var goes_with := Story.merge_line(game.run, n.id) if game.run.yours.has(PowerUps.other_half(n.id)) and n.done and n.spoiled <= 0.0 and n.chosen <= 0.0 else ""
		if goes_with != "":            # on a stub along the bottom edge
			var w := Look.wide(Look.hand, goes_with, 16) + 28.0
			var stub := Rect2(-w * 0.5, NOTE.y * 0.5, w, 25)
			draw_rect(stub, NoteCard.TWO_INKS[0])
			draw_rect(stub, Look.INK, false, 1.5)
			Look.text(self, Look.hand, Vector2(0, stub.end.y - 7.5), goes_with, 16, Look.PAPER_LIGHT, 1)
	draw_set_transform(shake)

## The two notes on their way to being one. They come out of your own row, and every strike shoves them closer.
func _draw_halves(n: Dictionary, c: Vector2) -> void:
	var of: Array = PowerUps.info(n.id).of
	for i in 2:
		var k := smoothstep(0.0, 1.0, n[["a", "b"][i]])
		if k <= 0.0: continue
		var s: float = (i * 2 - 1) * (1.0 - n.squash)
		var at := Vector2(1210, 110).lerp(c + Vector2(30.0, 17.0) * s, k)
		draw_set_transform(at, -0.06 * s + 0.5 * (1.0 - k), Vector2.ONE * lerpf(0.12, 1.0, k))
		NoteCard.face(self, NOTE, {"id": of[i], "strikes": PowerUps.info(of[i]).rarity + 1, "done": true, "spoiled": 0.0, "thread": 1.0, "pop": 0.0}, 0, NoteCard.TWO_INKS[i], _t, false)

func _glow_at(x: float) -> float: return exp(-pow((x - _lamp) / 190.0, 2.0))

## The blacklight: a hand lamp somewhere above, and a pool of violet where it points.
func _draw_lamp() -> void:
	if _lamp < -300.0: return
	var top := Vector2(lerpf(640.0, _lamp, 0.7), -30)
	for i in 5:
		var w := 80.0 + i * 46.0
		draw_polygon(PackedVector2Array([top + Vector2(-26, 0), top + Vector2(26, 0), Vector2(_lamp + w, 720), Vector2(_lamp - w, 720)]),
			PackedColorArray([Color(0.55, 0.3, 1.0, 0.10), Color(0.55, 0.3, 1.0, 0.10), Color(0.4, 0.2, 1.0, 0.025), Color(0.4, 0.2, 1.0, 0.025)]))
