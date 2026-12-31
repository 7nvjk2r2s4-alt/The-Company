extends Node2D
## Runs the game: shop and build, press play, watch, read the report, pick power-ups, go again.

enum Phase { BUILD, WATCH, REPORT, DRAFT, ENDING }

var phase := Phase.BUILD
var run := RunState.new()
var sim: FloorSim
var speed := 1
var paused := false
var last_age := 0                 # their age during the attempt you just watched

var view: OverheadView
var panels := Panels.new()
var draft := Draft.new()
var sound := Sound.new()

var _rng := RandomNumberGenerator.new()
var _acc := 0.0
var _slow := 1.0
var _freeze := 0.0
var _shake := 0.0
var _zoom := 0.0
var _heart := 0.0
var _after := 0.0
var _press_at := Vector2.ZERO
var _mouse := Vector2.ZERO
var _their_pick := ""

func _ready() -> void:
	_rng.randomize()
	_fit_window()
	add_child(sound)
	var ui := CanvasLayer.new()
	add_child(ui)
	panels.game = self
	ui.add_child(panels)
	draft.sound = sound
	ui.add_child(draft)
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
	panels.next_pressed.connect(next)
	panels.speed_chosen.connect(_set_speed)
	draft.picked.connect(_drafted)
	new_run()

func new_run() -> void:
	run = RunState.new()
	draft.visible = false
	_open_floor()
	_to_build()

func _open_floor() -> void:
	if view: view.queue_free()
	view = OverheadView.new()
	view.plan = run.plan
	view.floor_no = run.floor_no
	view.on_pipe_coin = func(): if _rng.randf() < 0.5: sound.play("tick", -16.0, _rng.randf_range(0.8, 1.2))
	add_child(view)
	_zoom = 0.0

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

# --- Shopping and building --------------------------------------------------

func _to_build() -> void:
	phase = Phase.BUILD
	sim = null
	view.layout = run.layout
	view.start_coins = run.coins()
	view.gate_total = run.toll()
	view.gate_paid = run.in_gate
	view.odds_sense = 1.0 if run.theirs.has("smarts") else FloorPlan.SENSE
	view.reset(null)
	sound.tension = 0.0

func _pick(kind: String) -> void:
	if run.money < run.price(kind): return
	view.ghost = kind
	_press_at = _mouse
	sound.play("click")

func _drop(p: Vector2) -> void:
	var slot := view.slot_at(p)
	var kind := view.ghost
	view.ghost = ""
	if slot.x < 0: return
	sound.play("place" if run.buy(kind, slot) else "strike_broken", -2.0)

func _input(e: InputEvent) -> void:
	if e is InputEventMouse: _mouse = e.position
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_M: sound.toggle_mute()
			KEY_N: new_run()
			KEY_SPACE:
				if phase == Phase.BUILD: press_play()
				elif phase == Phase.WATCH: _set_speed(0)
				elif phase == Phase.REPORT: next()
			KEY_1: _set_speed(1)
			KEY_2: _set_speed(2)
			KEY_4: _set_speed(4)
	if phase != Phase.BUILD: return
	if e is InputEventMouse:
		view.hover = view.slot_at(e.position)
		view.locking = run.locks_left > 0 and view.ghost == ""
		view.lock_hover = view.door_at(e.position) if view.locking else Vector2i(-1, -1)
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_LEFT and e.pressed:
			if view.lock_hover.x >= 0:
				if run.lock_door(view.lock_hover): sound.play("slam", -4.0)
				view.lock_hover = Vector2i(-1, -1)
				view.locking = run.locks_left > 0
				get_viewport().set_input_as_handled()
				return
			var i := run.placed_at(view.slot_at(e.position))
			if view.ghost != "":
				# Carried by a click, not a drag: this second click drops it.
				if view.slot_at(e.position).x >= 0:
					_drop(e.position)
					get_viewport().set_input_as_handled()
				else: view.ghost = ""
			elif i >= 0:
				var kind: String = run.layout[i].kind
				run.sell(i)
				view.ghost = kind
				_press_at = e.position
				sound.play("click")
		elif e.button_index == MOUSE_BUTTON_LEFT and view.ghost != "":
			if e.position.distance_to(_press_at) > 12.0: _drop(e.position)
		elif e.button_index == MOUSE_BUTTON_RIGHT and e.pressed:
			if view.ghost != "": view.ghost = ""
			else:
				var j := run.placed_at(view.slot_at(e.position))
				if j >= 0:
					run.sell(j)
					sound.play("pay")

# --- Watching ---------------------------------------------------------------

func press_play() -> void:
	if phase != Phase.BUILD: return
	view.ghost = ""
	view.locking = false
	phase = Phase.WATCH
	last_age = run.age()
	sim = run.start_attempt(_rng.randi())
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
		var spare := sim.coins * (2 if sim.has("loophole") > 0 else 1) - (sim.toll - sim.paid)
		return clampf(1.0 - absf(spare) / 12.0, 0.0, 1.0)
	return clampf((9.0 - sim.coins) / 6.0, 0.0, 1.0) * 0.6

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
			if _after > (2.6 if sim.escaped else 1.8): _report()
	elif phase != Phase.BUILD: sim_dt = dt
	view.advance(0.0 if paused and phase == Phase.WATCH else dt, sim_dt)
	_camera(dt, d)

func _camera(dt: float, d: float) -> void:
	_shake = maxf(0.0, _shake - dt * 2.6)
	var want := 0.0
	if phase == Phase.WATCH and sim: want = maxf(d, 0.4 if sim.at_gate() else 0.0)
	_zoom = lerpf(_zoom, want, minf(1.0, dt * 3.0))
	var jolt := Vector2(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1)) * _shake * _shake * 13.0
	view.aim(dt, mini(phase, 2), _zoom, jolt)

func _on_event(e: Dictionary) -> void:
	match e.type:
		"take":
			view.take(e)
			sound.coin(view.chain)
			if e.n >= 4: sound.coin(view.chain + 2)
			if e.kind == "collector": sound.play("zap", -12.0)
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
			view.say("Walkout" if sim.has("walkout") > 0 else "Strike", Look.PAPER, 24)
		"strike_broken":
			sound.play("strike_broken", -4.0)
			view.say("Strike broken", Look.TOOL_COLOR.collector, 24)
		"collector_wakes": sound.play("wake", -12.0)
		"perk":
			var info := PowerUps.info(e.id)
			panels.used[e.id] = 1.0
			view.say(info.name, Look.RARITY[info.rarity], 24)
			match e.id:
				"terms":
					view.gate_paid = 0
					view.light_bulbs()
					_shake = 1.0
					sound.play("shatter", -2.0)
					sound.play("legendary", -6.0)
				"fund": sound.play("epic", -6.0)
		"room":
			for tool in sim.tools:
				if tool.kind == "paperwork" and tool.room == e.cell: sound.play("paper", -4.0)
		"look": if e.options.size() > 1: sound.play("wake", -18.0, 1.4)
		"choose":
			view.chose(e.cell)
			sound.play("click", -2.0)
		"door": sound.play("door", -5.0)
		"pay":
			view.pay()
			sound.play("pay", -6.0, 0.7 + 0.6 * float(e.paid) / sim.toll)
		"over": sound.play("lost" if e.escaped else "held", -2.0)

# --- After the attempt ------------------------------------------------------

func _report() -> void:
	phase = Phase.REPORT
	var floor_was: Dictionary = Defs.FLOORS[run.floor_no]
	var held := run.floor_attempts + 1
	var tools_were := run.layout.size()
	var money_was := run.money
	var gate_was := run.in_gate
	run.finish_attempt(sim)
	if sim.escaped:
		panels.headline = "They got through"
		panels.headline_color = Look.ALERT
		panels.insight = "%s held them for %s." % [floor_was.name, _years(held * Defs.YEARS_PER_ATTEMPT)]
		if run.lost(): pass
		elif tools_were > 0: panels.insight += " Your traps sold back for full price, so you can start fresh on the next floor."
	else:
		panels.headline = "Captured at the gate" if sim.at_gate_when_over else "Captured"
		panels.headline_color = Look.TOOL_COLOR.loan
		var put := sim.paid - sim.paid_before
		if sim.asked_again and put < 0: panels.insight = "The gate emptied and asked for it all again."
		elif put > 0: panels.insight = "They put %s in the gate, and it stays there. It needs %d more." % [_coins(put), run.toll() - run.in_gate]
		else: panels.insight = "They went broke in room %d of %d and never reached the gate." % [sim.room + 1, Defs.ROOMS]
		var extra := run.in_gate - sim.paid
		if run.theirs.has("autopay") or run.yours.has("service"):
			panels.insight += " After fees and Autopay, the gate holds %d." % run.in_gate if extra != 0 else ""
		panels.insight += " " + _advice()
	panels.earned = sim.earned()
	panels.next_btn.text = "Go up to %s" % Defs.FLOORS[run.floor_no].name if sim.escaped and not run.lost() else "Choose a power-up"
	if run.lost() or run.won(): panels.next_btn.text = "Finish"
	view.gate_paid = view.gate_total if sim.escaped else gate_was
	if not sim.escaped: view.gate_paid = run.in_gate
	view.light_bulbs()
	panels.money_from = money_was

func _coins(n: int) -> String: return "1 coin" if n == 1 else "%d coins" % n
func _years(n: int) -> String: return "1 year" if n == 1 else "%d years" % n

## Names the one thing that cost the most coins, and what would have stopped it.
func _advice() -> String:
	if sim.tools.is_empty(): return "The floor was empty."
	var leaks := {
		"Dash dodged %d of your Surprise Bills. Paperwork in the same room stops that." % sim.dodged: sim.dodged * Defs.BILL_AMOUNT,
		"Insurance covered %s. A Surprise Bill breaks it." % _coins(sim.insured_coins): sim.insured_coins,
		"Their Side Hustle earned %s. A Subscription in that room stops it." % _coins(sim.hustled): sim.hustled + int(sim.debt_cleared),
		"Strikes shut your traps down for %d seconds. A Debt Collector breaks them." % roundi(sim.strike_seconds): int(sim.strike_seconds * 1.2),
		"Their Spending Limit stopped %d hits. Fewer, bigger hits get around it." % sim.limited: sim.limited,
	}
	var skipped := sim.tools.filter(func(q): return not sim.path.has(q.room)).size()
	if skipped > 0: leaks["They never entered the rooms holding %d of your %d traps." % [skipped, sim.tools.size()]] = skipped * 4
	var best := ""
	var worst := 5
	for line in leaks:
		if leaks[line] > worst:
			worst = leaks[line]
			best = line
	return best

## The report's button: power-ups after a capture, the next floor after a climb, or the ending.
func next() -> void:
	if phase == Phase.ENDING:
		new_run()
		return
	if phase != Phase.REPORT: return
	if run.lost() or run.won(): _end()
	elif sim.escaped:
		_open_floor()
		_to_build()
		sound.play("door")
	else:
		phase = Phase.DRAFT
		var their_cards := PowerUps.deal(PowerUps.THEIRS, run.theirs, _rng)
		_their_pick = PowerUps.their_choice(their_cards, run.layout, _rng)
		draft.start(their_cards, _their_pick, PowerUps.deal(PowerUps.YOURS, run.yours, _rng), run)

func _drafted(id: String) -> void:
	run.take(_their_pick)
	run.take(id)
	_to_build()

func _end() -> void:
	phase = Phase.ENDING
	if run.lost():
		panels.headline = "They got out"
		panels.headline_color = Look.ALERT
		panels.insight = "At %d, the Courier walked out of the front door with %s. The Company has made a note of your performance." % [run.age(), _coins(sim.coins)]
		sound.play("lost")
	else:
		panels.headline = "Term complete"
		panels.headline_color = Look.GOLD
		panels.insight = "The Courier turned %d on floor %d. Their account is now closed. The Company thanks them for a lifetime of loyal spending." % [Defs.END_AGE, run.floor_no + 1]
		sound.play("epic")
	panels.next_btn.text = "Start a new run"
