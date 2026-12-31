extends Node2D
## Runs the prototype: build a floor, press play, watch, read the report, go again.

enum Phase { BUILD, WATCH, REPORT }

var phase := Phase.BUILD
var attempt := 1
var caught := 0
var escaped := 0
var stock := {}                    # tool kind -> how many you own
var layout: Array = []             # placed tools; stays put between attempts
var moves: Array[String] = []
var sim: FloorSim
var speed := 1
var paused := false

var plan: FloorPlan                # the rooms and doors of this floor
var overhead := true               # false = the side view
var view: Node                     # OverheadView or FloorView; both offer the same functions
var panels := Panels.new()
var sound := Sound.new()

var _rng := RandomNumberGenerator.new()
var _other := {}                   # progress on the view you are not looking at
var _acc := 0.0
var _slow := 1.0
var _freeze := 0.0
var _shake := 0.0
var _zoom := 0.0
var _heart := 0.0
var _after := 0.0
var _press_at := Vector2.ZERO
var _mouse := Vector2.ZERO

func _ready() -> void:
	_rng.randomize()
	_fit_window()
	add_child(sound)
	var ui := CanvasLayer.new()
	add_child(ui)
	panels.game = self
	ui.add_child(panels)
	var screen := CanvasLayer.new()
	screen.layer = 5
	add_child(screen)
	var overlay := ColorRect.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/monitor.gdshader")
	overlay.material = mat
	screen.add_child(overlay)
	panels.pick_started.connect(_pick)
	panels.play_pressed.connect(press_play)
	panels.choice_made.connect(_choose)
	panels.next_pressed.connect(_next)
	panels.speed_chosen.connect(_set_speed)
	_open_view()

## The same rules, drawn two ways. Each view keeps its own floor, tools and attempts.
func switch_view() -> void:
	if phase != Phase.BUILD: return
	var mine := {"attempt": attempt, "caught": caught, "escaped": escaped, "stock": stock, "layout": layout, "moves": moves}
	overhead = not overhead
	var theirs := _other
	_other = mine
	_open_view()
	if not theirs.is_empty():
		for k in theirs: set(k, theirs[k])
		_to_build()
	sound.play("door")

func _open_view() -> void:
	if view: view.queue_free()
	plan = FloorPlan.block() if overhead else FloorPlan.line()
	if overhead: view = OverheadView.new()
	else: view = FloorView.new()
	view.on_pipe_coin = func(): if _rng.randf() < 0.5: sound.play("tick", -16.0, _rng.randf_range(0.8, 1.2))
	add_child(view)
	panels.arrange(overhead)
	attempt = 1
	caught = 0
	escaped = 0
	stock = plan.stock.duplicate()
	layout = []
	moves = Defs.moves_for(attempt, _rng)
	_zoom = 0.0
	_to_build()

## On a high-density screen a 1280 by 720 window opens at half size, so grow it to match.
func _fit_window() -> void:
	if Engine.is_embedded_in_editor() or DisplayServer.get_name() == "headless": return
	var density := DisplayServer.screen_get_scale()
	if density <= 1.0: return
	var room := DisplayServer.screen_get_usable_rect()
	var want := Vector2(1280, 720) * density
	want *= minf(1.0, minf(room.size.x / want.x, room.size.y * 0.94 / want.y))
	get_window().size = Vector2i(want)
	get_window().move_to_center()

# --- Building ---------------------------------------------------------------

func stock_left(kind: String) -> int:
	var n: int = stock[kind] - (1 if view.ghost == kind else 0)
	for p in layout: if p.kind == kind: n -= 1
	return n

func _to_build() -> void:
	phase = Phase.BUILD
	sim = null
	view.reset(null)
	view.layout = layout
	view.start_coins = plan.coins_for(attempt)
	panels.show_choices([])
	sound.tension = 0.0

func _pick(kind: String) -> void:
	view.ghost = kind
	_press_at = _mouse
	sound.play("click")

func placed_at(slot: Vector2i) -> int:
	for i in layout.size():
		if Vector2i(layout[i].room, layout[i].slot) == slot: return i
	return -1

func _drop(p: Vector2) -> void:
	var slot: Vector2i = view.slot_at(p)
	var kind: String = view.ghost
	view.ghost = ""
	if slot.x < 0: return
	var there := placed_at(slot)
	if there >= 0: layout.remove_at(there)
	layout.append({"kind": kind, "room": slot.x, "slot": slot.y})
	sound.play("place")

func _input(e: InputEvent) -> void:
	if e is InputEventMouse: _mouse = e.position
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_M: sound.toggle_mute()
			KEY_V: switch_view()
			KEY_SPACE:
				if phase == Phase.BUILD: press_play()
				elif phase == Phase.WATCH: _set_speed(0)
			KEY_1: _set_speed(1)
			KEY_2: _set_speed(2)
			KEY_4: _set_speed(4)
	if phase != Phase.BUILD: return
	if e is InputEventMouse: view.hover = view.slot_at(e.position)
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_LEFT and e.pressed:
			var i := placed_at(view.slot_at(e.position))
			if view.ghost != "":
				# Carried by a click, not a drag: this second click drops it.
				if view.slot_at(e.position).x >= 0:
					_drop(e.position)
					get_viewport().set_input_as_handled()
				else: view.ghost = ""
			elif i >= 0:
				var kind: String = layout[i].kind
				layout.remove_at(i)
				view.ghost = kind
				_press_at = e.position
				sound.play("click")
		elif e.button_index == MOUSE_BUTTON_LEFT and view.ghost != "":
			if e.position.distance_to(_press_at) > 12.0: _drop(e.position)
		elif e.button_index == MOUSE_BUTTON_RIGHT and e.pressed:
			if view.ghost != "": view.ghost = ""
			else:
				var j := placed_at(view.slot_at(e.position))
				if j >= 0: layout.remove_at(j)

# --- Watching ---------------------------------------------------------------

func press_play() -> void:
	if phase != Phase.BUILD: return
	view.ghost = ""
	phase = Phase.WATCH
	sim = FloorSim.new()
	sim.setup(layout, moves, plan.coins_for(attempt), _rng.randi(), plan)
	view.reset(sim)
	paused = false
	_acc = 0.0; _slow = 1.0; _freeze = 0.0; _heart = 0.0; _after = 0.0
	sound.play("door")

func _set_speed(n: int) -> void:
	if phase != Phase.WATCH: return
	if n == 0: paused = not paused
	else:
		speed = n
		paused = false
	sound.play("click")

## 0 = nothing at stake right now, 1 = this could go either way any second.
func danger() -> float:
	if sim == null or sim.over: return 0.0
	if sim.at_gate():
		var spare := sim.coins - (Defs.TOLL - sim.paid)
		return clampf(1.0 - absf(spare) / 14.0, 0.0, 1.0)
	return clampf((9.0 - sim.coins) / 6.0, 0.0, 1.0)

func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	var sim_dt := 0.0
	var d := danger()
	if phase == Phase.WATCH and not paused:
		_slow = lerpf(_slow, lerpf(1.0, 0.45, d), minf(1.0, dt * 6.0))
		_freeze -= dt
		if _freeze <= 0.0: sim_dt = dt * speed * _slow
		_acc += sim_dt
		while _acc >= FloorSim.STEP and not sim.over and _freeze <= 0.0:
			_acc -= FloorSim.STEP
			sim.step()
			for e in sim.events: _on_event(e)
			sim.events.clear()
		sound.tension = maxf(0.25 if sim.room >= 3 else 0.0, d)
		if d > 0.35:
			_heart -= dt
			if _heart <= 0.0:
				_heart = lerpf(1.0, 0.6, d)
				sound.play("heart", lerpf(-8.0, 0.0, d))
		if sim.over:
			_after += dt
			sim_dt = dt
			sound.tension = 0.0
			if _after > 2.0: _report()
	elif phase == Phase.REPORT: sim_dt = dt
	view.advance(0.0 if paused and phase == Phase.WATCH else dt, sim_dt)
	_camera(dt, d)

func _camera(dt: float, d: float) -> void:
	_shake = maxf(0.0, _shake - dt * 2.6)
	var want := 0.0
	if phase == Phase.WATCH and sim: want = maxf(d, 0.4 if sim.at_gate() else 0.0)
	_zoom = lerpf(_zoom, want, minf(1.0, dt * 3.0))
	var jolt := Vector2(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1)) * _shake * _shake * 13.0
	view.aim(dt, phase, _zoom, jolt)

func _on_event(e: Dictionary) -> void:
	match e.type:
		"take":
			view.take(e)
			var kind: String = sim.tools[e.tool].kind
			sound.coin(view.chain)
			if e.n >= 4: sound.coin(view.chain + 2)
			if kind == "collector": sound.play("zap", -12.0)
			_shake = maxf(_shake, 0.25)
		"windup": sound.play("windup", -10.0)
		"slam":
			view.slam(e)
			sound.play("slam", 0.0 if e.hit else -5.0)
			_shake = 1.0 if e.hit else 0.55
			if e.hit: _freeze = 0.09
			elif e.dodged: view.say("Dodged", Look.TEXT, 22)
		"dash":
			sound.play("whoosh", -3.0)
			panels.used["dash"] = 1.0
		"insure":
			sound.play("umbrella", -6.0)
			panels.used["insurance"] = 1.0
			view.say("Insured", Color("ffd9f0"), 22)
		"covered":
			view.flash(e.tool)
			view.say("Covered", Color("ffd9f0"), 18)
			sound.play("umbrella", -18.0, 1.6)
		"insurance_broken":
			view.shield_break()
			sound.play("shatter", -4.0)
			view.say("Over the limit", Look.ALERT, 24)
		"hustle":
			sound.play("hustle", -4.0)
			panels.used["hustle"] = 1.0
			view.say("Side Hustle", Look.GOLD, 22)
		"earn":
			view.earn()
			sound.play("tick", -8.0, 1.5)
		"hustle_stopped":
			sound.play("strike_broken", -6.0)
			view.say("Wages taken", Look.TOOL_COLOR.subscription, 24)
		"strike":
			sound.play("strike", -6.0)
			panels.used["strike"] = 1.0
			view.say("Strike", Look.PAPER, 24)
		"strike_broken":
			sound.play("strike_broken", -4.0)
			view.say("Strike broken", Look.TOOL_COLOR.collector, 24)
		"collector_wakes": sound.play("wake", -12.0)
		"room":
			for tool in sim.tools:
				if tool.kind == "paperwork" and tool.room == e.cell: sound.play("paper", -4.0)
		"look": if sim.plan.exits[sim.cell].size() > 1: sound.play("wake", -18.0, 1.4)
		"choose":
			if overhead: view.chose(e.cell)
			sound.play("click", -2.0)
		"door": sound.play("door", -5.0)
		"pay":
			view.pay()
			sound.play("pay", -6.0, 0.8 + e.paid * 0.02)
		"over":
			sound.play("lost" if e.escaped else "held", -2.0)
			if e.escaped: escaped += 1
			else: caught += 1

# --- After the attempt ------------------------------------------------------

func _report() -> void:
	phase = Phase.REPORT
	if sim.escaped:
		panels.headline = "They got out"
		panels.headline_color = Look.ALERT
	else:
		panels.headline = "Captured" if not sim.at_gate_when_over else "Captured at the gate"
		panels.headline_color = Look.TOOL_COLOR.loan
	panels.insight = (_result_line() + " " + _advice()).strip_edges()
	panels.next_btn.text = "Rebuild and try again" if sim.escaped else "Next attempt"
	var total := 0
	for k in stock: total += stock[k]
	if not sim.escaped and total < plan.slot_count():
		var pool := Defs.TOOL_ORDER.duplicate()
		pool.shuffle()
		panels.insight += " Choose a tool to add."
		panels.show_choices(pool.slice(0, 3))

func _coins(n: int) -> String: return "1 coin" if n == 1 else "%d coins" % n

func _result_line() -> String:
	if sim.escaped: return "They left with %s." % (_coins(sim.coins) if sim.coins > 0 else "nothing left")
	if sim.at_gate_when_over: return "They were %s short." % _coins(Defs.TOLL - sim.paid)
	return "They went broke in room %d of %d." % [sim.room + 1, Defs.ROOMS]

## Names the one thing that cost the most coins, and what would have stopped it.
func _advice() -> String:
	if layout.is_empty(): return "The floor was empty."
	var leaks := {
		"Dash dodged %d of your Surprise Bills. Paperwork in the same room stops that." % sim.dodged: sim.dodged * Defs.BILL_AMOUNT if moves.has("dash") else 0,
		"Insurance covered %s. A Surprise Bill breaks it." % _coins(sim.insured_coins): sim.insured_coins,
		"Their Side Hustle earned %s. A Subscription in that room stops it." % _coins(sim.hustled): sim.hustled + int(sim.debt_cleared),
		"Strikes shut your tools down for %d seconds. A Debt Collector breaks them." % roundi(sim.strike_seconds): int(sim.strike_seconds * 1.2),
	}
	var skipped := layout.filter(func(p): return not sim.path.has(p.room)).size()
	if overhead and skipped > 0:
		leaks["They never entered the rooms holding %d of your %d tools." % [skipped, layout.size()]] = skipped * 4
	var best := ""
	var worst := 5
	for line in leaks:
		if leaks[line] > worst:
			worst = leaks[line]
			best = line
	return best

func _choose(kind: String) -> void:
	stock[kind] += 1
	sound.play("place")
	_advance_attempt()
	_to_build()

func _next() -> void:
	if not sim.escaped: _advance_attempt()
	_to_build()

func _advance_attempt() -> void:
	attempt += 1
	moves = Defs.moves_for(attempt, _rng)
