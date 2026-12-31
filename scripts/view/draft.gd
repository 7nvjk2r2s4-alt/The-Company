class_name Draft
extends Control
## The power-up screen after a capture. The subject's three spin first and they take one.
## Then your three spin, and you choose.

signal picked(id: String)

var sound: Sound
var _theirs: Array[DraftCard] = []
var _yours: Array[DraftCard] = []
var _their_pick := ""
var _time := 0.0
var _their_time := 0.0
var _burst := 0.0                 # a legendary landed
var _legend := false
var _burst_at := Vector2.ZERO
var _bits: Array[Dictionary] = []
var _leaving := -1.0
var _choice := ""

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false

func start(their_cards: Array[String], their_pick: String, your_cards: Array[String], run: RunState) -> void:
	for c in _theirs + _yours: c.queue_free()
	_theirs.clear(); _yours.clear(); _bits.clear()
	_time = 0.0; _burst = 0.0; _leaving = -1.0
	_their_pick = their_pick
	var at := 0.25
	for i in their_cards.size():
		_theirs.append(_card(their_cards[i], run.theirs, PowerUps.THEIRS, at, false, Rect2(640 - their_cards.size() * 125 + i * 250 + 6, 150, 238, 146)))
		at = maxf(at + 0.22, _theirs[-1].lands_at() - 0.45)
	_their_time = _theirs.map(func(c): return c.lands_at()).max() + 0.7
	at = _their_time + 0.6
	for i in your_cards.size():
		_yours.append(_card(your_cards[i], run.yours, PowerUps.YOURS, at, true, Rect2(640 - your_cards.size() * 155 + i * 310 + 10, 376, 290, 268)))
		at = _yours[-1].lands_at() - 0.35
	visible = true

func _card(id: String, owned: Dictionary, pool: Dictionary, at: float, big: bool, r: Rect2) -> DraftCard:
	var c := DraftCard.new(id, owned.get(id, 0), pool, at, big)
	c.position = r.position
	c.size = r.size
	c.ticked.connect(func(): sound.play("reel", -10.0 if big else -16.0, randf_range(0.95, 1.05)))
	c.landed.connect(_landed)
	add_child(c)
	return c

func _landed(c: DraftCard) -> void:
	var soft := 0.0 if c.big else -8.0
	sound.play(["place", "rare", "epic", "legendary"][c.rarity()], [-6.0, -5.0, -2.0, 2.0][c.rarity()] + soft)
	if c.rarity() >= PowerUps.EPIC:
		_burst = 1.0 if c.rarity() == PowerUps.EPIC else 3.2
		_legend = c.rarity() == PowerUps.LEGENDARY
		_burst_at = c.position + c.size * 0.5
		for i in 24 if c.rarity() == PowerUps.EPIC else 110:
			_bits.append({"p": _burst_at, "v": Vector2.from_angle(randf() * TAU) * randf_range(120, 720) + Vector2(0, -240), "t": 0.0, "c": Look.RARITY[c.rarity()], "gold": c.rarity() == PowerUps.LEGENDARY})

func ready_to_choose() -> bool: return visible and _leaving < 0.0 and _yours.all(func(c): return c.done)

func _gui_input(e: InputEvent) -> void:
	if not (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT): return
	accept_event()
	if not ready_to_choose():
		if _leaving < 0.0: skip()
		return
	for c in _yours:
		if Rect2(c.position, c.size).has_point(e.position): choose(c.id)

## A click while things spin lands everything at once.
func skip() -> void:
	_time = maxf(_time, _their_time)
	for c in _theirs + _yours: c.finish()

func choose(id: String) -> void:
	if not ready_to_choose(): return
	_choice = id
	_leaving = 0.55
	for c in _yours:
		c.chosen = c.id == id
		c.faded = c.id != id
	sound.play("held", -10.0, 1.3)

func _process(delta: float) -> void:
	if not visible: return
	var dt := minf(delta, 0.05)
	_time += dt
	_burst = maxf(0.0, _burst - dt)
	for c in _theirs + _yours: c.advance(dt)
	if _time >= _their_time:
		for c in _theirs:
			if c.id == _their_pick and not c.chosen: sound.play("click", -2.0)
			c.chosen = c.id == _their_pick
			c.faded = c.id != _their_pick
	for i in range(_bits.size() - 1, -1, -1):
		var b := _bits[i]
		b.t += dt
		b.v.y += 620.0 * dt
		b.p += b.v * dt
		if b.t > 2.6: _bits.remove_at(i)
	if _leaving >= 0.0:
		_leaving -= dt
		if _leaving < 0.0:
			visible = false
			picked.emit(_choice)
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(0, 98, 1280, 622), Color(Look.INK, 0.9))
	if _burst > 0.0:
		var legend := _burst > 1.0 or _legend
		var a := minf(1.0, _burst) * (0.24 if legend else 0.16)
		var reach := 1500.0 if legend else 330.0
		for i in 14:
			var ang := i * TAU / 14.0 + _time * 0.5
			draw_colored_polygon(PackedVector2Array([_burst_at, _burst_at + Vector2.from_angle(ang - 0.1) * reach, _burst_at + Vector2.from_angle(ang + 0.1) * reach]), Color(Look.GOLD if legend else Look.RARITY[2], a))
	Look.text(self, Look.head, Vector2(640, 136), "The Courier took %s" % PowerUps.info(_their_pick).name if _time >= _their_time else "The Courier picks one", 22, Look.TEXT if _time >= _their_time else Look.MUTED, 1)
	Look.text(self, Look.head, Vector2(640, 354), "Choose one" if ready_to_choose() or _choice != "" and _leaving >= 0.0 else "Your three", 28, Look.GOLD, 1)
	if ready_to_choose(): Look.text(self, Look.body, Vector2(640, 682), "It lasts for the rest of the run.", 17, Look.MUTED, 1)
	elif _leaving < 0.0: Look.text(self, Look.body, Vector2(640, 682), "Click to skip ahead", 17, Look.MUTED, 1)
	for b in _bits:
		var fade := clampf(2.6 - b.t, 0.0, 1.0)
		if b.gold: Look.coin(self, b.p, 8.0, cos(b.t * 9.0 + b.v.x))
		else: draw_circle(b.p, 4.0, Color(b.c, fade), true, -1.0, true)
