extends Node2D
## Runs the game: title, shop and build, run it, watch, report, his letter, the press, go again.

enum Phase { TITLE, BUILD, WATCH, REPORT, LETTER, DRAFT, ENDING, LANDING }

var phase := Phase.TITLE
var run: RunState
var sim: FloorSim
var speed := 1
var paused := false

var view: OverheadView
var panels := Panels.new()
var press := Press.new()
var letter := LetterView.new()
var landing := Landing.new()
var card := ScratchCard.new()
var front := FrontNote.new()      # the title, the pause menu and the endings, all on one big note
var sound := Sound.new()
var pace := Pace.new()
var pad := Pad.new()
var fork := ForkSign.new()        # what's on the screen while you choose a door for him
var label := ParcelLabel.new()    # and while he, or you, makes up his mind about a parcel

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
var carried_stock := -1           # which of today's numbers you're carrying
var carried_from := -1            # or which trap you've picked up off the floor. It's still there until you put it down
var foe: Foe                  # who plays the Company while you're him
var said := ""                    # something the build screen has to tell you before its usual hint
var _trial := false               # you're walking your own floor, and none of it counts
var _their_pick := ""
var _said := {}
var _said_at := 0.0
var _stirred := false              # something happened that could change how this ends

const NOWHERE := Vector2i(-1, -1)
## What each of the traps that goes off once sounds like, and how loud.
const SPRUNG := {"camera": ["shutter", -2.0], "tax": ["levy", -3.0], "revolve": ["revolve", -3.0], "late": ["lapse", -4.0],
	"records": ["drawer", -3.0], "algorithm": ["compute", -4.0], "sale": ["sale", -5.0], "contract": ["sign_here", -4.0]}
const STIRS := ["room", "door", "moment", "choose", "slam", "scratch_over", "gift", "strike", "perk", "queue", "hustle_stopped"]

func _ready() -> void:
	_rng.seed = randi()
	Records.read()
	_fit_window()
	add_child(sound)
	add_child(pace)
	var ui := CanvasLayer.new()
	add_child(ui)
	panels.game = self
	ui.add_child(panels)
	card.game = self
	ui.add_child(card)
	fork.game = self
	ui.add_child(fork)
	label.game = self
	ui.add_child(label)
	press.game = self
	ui.add_child(press)
	letter.game = self
	ui.add_child(letter)
	landing.game = self
	ui.add_child(landing)
	landing.sent.connect(_sent)
	front.game = self
	ui.add_child(front)
	pad.game = self
	add_child(pad)
	if OS.has_feature("web"): _listen_to_the_page()
	panels.gen.picked.connect(_pick)
	panels.gen.again.connect(_run_again)
	panels.let_in.connect(func(): press_play())
	panels.walk_it.connect(walk_it)
	panels.next_pressed.connect(next)
	panels.speed_chosen.connect(_set_speed)
	press.picked.connect(_drafted)
	letter.closed.connect(_letter_read)
	run = RunState.new()
	to_title()

func to_title() -> void:
	press.settle()                                 # a note you'd already taken is yours
	_clear_the_table()
	phase = Phase.TITLE
	run = RunState.new()
	sim = null
	_open_floor()
	_dress_floor()
	view.reset(null)
	front.show_title()
	sound.scene("title")

func new_run(wealth := 0, ambition := 0) -> void:
	run = RunState.new(-1, wealth, ambition)
	_begin()

## A whole run from his side, against the same machine that plays the balance check. Nothing in it is written down.
func play_as_him(wealth := 0, ambition := 0) -> void:
	run = RunState.new(-1, wealth, ambition)
	run.staged = true
	run.end_age = Defs.END_AGE
	foe = Foe.against_you(randi())
	if not run.opening_draw().is_empty(): foe.take_best(run)
	_begin()

## Whether it's you at the keyboard rather than him.
func playing_him() -> bool: return run.staged or _trial

## The run that was left last time, picked up where it stopped.
func carry_on() -> void:
	var left := RunState.saved()
	if left: run = left
	else: run = RunState.new()
	_begin()

func _begin() -> void:
	_clear_the_table()
	front.close()
	_open_floor()
	panels.portrait.jump(run.age())
	_to_build()
	if not run.walking.is_empty(): press_play(run.walking.seed)      # he was on his way when you left. It goes just the same
	elif run.pending_draw: _to_press()
	elif run.at_sign: _at_the_sign()
	elif run.attempt == 1 and not run.staged and run.yours.is_empty() and (run.presses == 0 or run.dealt): _first_draw()

## From the second run on, the press has something for you before he's even arrived.
func _first_draw() -> void:
	var first := run.opening_draw()
	if first.is_empty(): return
	phase = Phase.DRAFT
	_their_pick = ""
	sound.scene("draft")
	press.start([] as Array[String], "", first)

## Whatever was going on, it isn't now.
func _clear_the_table() -> void:
	paused = false
	press.stop()
	practice.stop()
	letter.visible = false
	landing.visible = false
	card.visible = false
	label.drop()
	sound.deciding(false)
	sound.scratching = false

func _open_floor() -> void:
	if view: view.queue_free()
	view = OverheadView.new()
	view.plan = run.plan
	view.floor_no = mini(run.floor_no, Defs.STAKES.size() - 1)
	view.dept = run.dept
	view.age = run.age()
	view.on_pipe_coin = func(): sound.play("vault", -11.0, _rng.randf_range(0.96, 1.04))
	view.watchers.sound = func(what: String): if phase == Phase.WATCH and not sim.over: sound.play(what, -8.0)
	view.on_reach = func(): sound.play("tongs", -8.0)
	view.show.on_tick = func(held: bool): if phase == Phase.WATCH and not sim.over: sound.play("tick", -9.0 if held else -17.0, 0.6)
	view.on_unpacked = func(id: String): if phase == Phase.WATCH and id in ["hat", "heater", "phones", "cream", "pig"]: sound.play("box_" + id)
	view.on_flip = func(): if phase == Phase.WATCH: sound.play("channel", -15.0)
	view.on_all_at_once = func():
		sound.play("epic", -2.0)
		jolt(0.6)
	view.on_step = func(): if phase == Phase.WATCH and speed < 4: sound.step(sim.coins)
	add_child(view)
	_zoom = 0.0

## The title page has a floor behind it with a few things already in it.
func _dress_floor() -> void:
	view.layout = [{"kind": "loan", "room": 0, "slot": 0}, {"kind": "bill", "room": 4, "slot": 0}, {"kind": "collector", "room": 2, "slot": 0}, {"kind": "subscription", "room": 8, "slot": 0}]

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
	_trial = false
	_let_go()
	panels.gen.rest()
	if run.staged:
		foe.set_up(run)
		said = Story.as_him(run, _printed).replace("Your traps", "Its traps")
		_printed = ""
	elif run.pending_draw or run.at_sign: pass     # you came back to the press or the sign. Tomorrow's numbers and boxes come after that, as they always do
	elif run.restock() or run.stock[0].has("new"): panels.gen.wait()      # or you left before you'd pressed the button
	view.layout = run.layout
	view.start_coins = run.coins()
	view.yours = run.yours
	view.parcels = run.parcels
	view.gate_total = run.toll()
	view.gate_paid = run.in_gate
	view.age = run.age()
	view.hang(not run.letter().is_empty() and not run.staged)
	view.reset(null)
	panels.portrait.years = run.age()
	panels.portrait.maybe = 0.0
	panels.portrait.mood = ""
	sound.age = run.age()
	sound.floor_no = run.floor_no
	sound.dept = run.dept
	sound.tension = 0.0
	sound.scene("build")
	panels.men.start()
	panels.payslip.start(run)
	_changed()

## Something on the floor moved, so the odds did too.
func _changed() -> void:
	said = said if run.staged else ""
	_rehearse()
	run.save()                                     # there's nothing you can do in here that closing the window loses

## Ten goes at the floor as it stands. An empty one has nothing to tell you.
func _rehearse() -> void:
	practice.start(run)
	if not run.layout.is_empty() and not run.staged: return
	practice.stop()
	view.clear_marks()
	panels.men.leave()

var practice := Practice.new()

## Takes one of today's numbers off the generator.
func _pick(i: int) -> void:
	view.ghost = run.kind_of(run.stock[i].n)
	carried_stock = i
	said = ""
	_press_at = _mouse
	sound.play("note_slide", -6.0)

## Pays for four new ones. They still don't come up till you press the button.
func _run_again() -> void:
	if not run.rerun(): return
	sound.play("till", -4.0)
	panels.gen.wait()
	run.save()

## What you'd get for the trap in your hand, or -1 if it isn't yours to sell yet.
func selling_for() -> int: return run.layout[carried_from].paid if carried_from >= 0 else -1

## The trap you're pointing at or carrying, as [kind, grade], or nothing.
func pointing_at() -> Array:
	if carried_from >= 0: return [run.layout[carried_from].kind, run.layout[carried_from].grade]
	var i: int = carried_stock if carried_stock >= 0 else panels.gen._hot
	if i >= 0: return [run.kind_of(run.stock[i].n), Defs.grade_of(run.stock[i].n)]
	i = -1 if _over_panel(_mouse) or panels.gen.running or panels.gen.waiting else run.placed_at(view.hover)
	return [run.layout[i].kind, run.layout[i].grade] if i >= 0 else []

## Puts down whatever you're carrying. On the generator that sells it, if it's yours. Anywhere it can't go, it goes back.
func _drop(p: Vector2) -> void:
	var slot := NOWHERE if _over_panel(p) else view.slot_at(p)
	var from := carried_from
	var number := carried_stock
	_let_go()
	if from >= 0:
		if Panels.Gen.HOME.has_point(p): _sell(from)
		elif slot.x >= 0:
			run.move(from, slot)
			sound.play("place", -2.0)
			_changed()
		else: sound.play("note_slide", -8.0)
	elif slot.x >= 0:
		sound.play("place" if run.placed_at(slot) < 0 and run.buy_stock(number, slot) else "strike_broken", -2.0)
		_changed()

func _let_go() -> void:
	view.ghost = ""
	view.lifted = -1
	carried_stock = -1
	carried_from = -1

func _sell(i: int) -> void:
	run.sell(i)
	sound.play("till", -4.0)
	_changed()

func _input(e: InputEvent) -> void:
	if e is InputEventMouse: _mouse = e.position
	if e is InputEventKey and e.pressed and not e.echo: _key(e.keycode, e.physical_keycode if e.physical_keycode != 0 else e.keycode)
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and not front.visible and at_fork():
		var to := fork.door_at(e.position)
		if to >= 0:
			pick_door(-1 if to == 0 else 1)
			get_viewport().set_input_as_handled()
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and not front.visible and at_box():
		var said := label.answer(e.position)
		if said >= 0:
			answer_box(said == 0)
			get_viewport().set_input_as_handled()
	if phase == Phase.BUILD and e is InputEventMouse: view.looking_at = -1 if front.visible or view.ghost != "" or panels.gen.running or panels.gen.waiting or _over_panel(e.position) else view.parcel_at(e.position, pad.active)
	if phase != Phase.BUILD or front.visible or run.staged or panels.gen.running or panels.gen.waiting: return
	if e is InputEventMouse:
		view.hover = view.slot_at(e.position)
		view.locking = run.locks_left > 0 and view.ghost == ""
		view.lock_hover = view.door_at(e.position) if view.locking else Vector2i(-1, -1)
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_LEFT and e.pressed:
			if view.lock_hover.x >= 0:
				if run.lock_door(view.lock_hover): sound.play("lock", -2.0)
				view.lock_hover = Vector2i(-1, -1)
				view.locking = run.locks_left > 0
				_changed()
				get_viewport().set_input_as_handled()
				return
			var i := run.placed_at(view.slot_at(e.position))
			if view.ghost != "":
				# Carried by a click, not a drag: this second click drops it.
				if not _over_panel(e.position): get_viewport().set_input_as_handled()
				_drop(e.position)
			elif i >= 0 and not _over_panel(e.position):
				carried_from = i
				view.lifted = i
				view.ghost = run.layout[i].kind
				said = ""
				_press_at = e.position
				sound.play("note_slide", -6.0)
		elif e.button_index == MOUSE_BUTTON_LEFT and view.ghost != "":
			if e.position.distance_to(_press_at) > 12.0: _drop(e.position)
		elif e.button_index == MOUSE_BUTTON_RIGHT and e.pressed:
			if view.ghost != "": _let_go()
			elif not _over_panel(e.position):
				var j := run.placed_at(view.slot_at(e.position))
				if j >= 0: _sell(j)

func _over_panel(p: Vector2) -> bool:
	return Panels.Gen.HOME.has_point(p) or Panels.COLUMN.has_point(p) or Panels.PLAY.has_point(p) or panels.walk_btn.visible and panels.walk_btn.get_rect().has_point(p)

## `where` is the key in the same place on an American keyboard, for the ones that go by where they are.
func _key(code: int, where := code) -> void:
	if code == KEY_M: sound.toggle_mute()
	elif code == KEY_ESCAPE:
		if letter.visible and letter.alone: letter.shut()
		elif front.visible: front.back()
		else: _pause_page()
	if front.visible: return
	if phase == Phase.BUILD and code in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]: panels.gen.push()
	if phase == Phase.WATCH and playing_him():
		if WAYS.has(where): pick_door(WAYS[where])
		elif YOUR_KEYS.has(code): ask_him(YOUR_KEYS[code])
		return
	match code:
		KEY_SPACE:
			if phase == Phase.WATCH: _set_speed(0)
			elif phase == Phase.REPORT: next()
			elif phase == Phase.DRAFT: press.go_on()
		KEY_1: _set_speed(1)
		KEY_2: _set_speed(2)
		KEY_4: _set_speed(4)

# --- Being him --------------------------------------------------------------

const Foe := preload("res://scripts/sim/manager.gd")
const You := preload("res://scripts/view/player_brain.gd")
const YOUR_KEYS := {KEY_SPACE: "dash", KEY_SHIFT: "dash", KEY_Q: "hustle", KEY_E: "strike"}
const WAYS := {KEY_UP: -1, KEY_W: -1, KEY_DOWN: 1, KEY_S: 1}
const EARLY := 0.5                # a door picked this many seconds before he gets there still counts
var _you: You
var _leaning := 0                 # the way you've said already: -1 the higher door, 1 the lower one
var _lean_t := 0.0
var _stood := 0.0                 # how long he's been standing at this fork, on your own watch
var _printed := ""                # what the Company has just printed itself

## Has a go at your own floor, as him. It's the same walk with the same rules, and none of it counts.
func walk_it() -> void:
	if phase != Phase.BUILD or panels.gen.running or panels.gen.waiting: return
	_trial = true
	press_play()

## He walks on by himself. The one thing you can hold down is the key that keeps him back.
func _hands(dt: float) -> void:
	_you.dir = -1 if Input.is_physical_key_pressed(KEY_LEFT) or Input.is_physical_key_pressed(KEY_A) or pad.back_held() else 1
	_lean_t -= dt
	if _lean_t <= 0.0: _leaning = 0
	elif at_fork(): pick_door(_leaning)

## You're him, and he's on his way.
func walking() -> bool: return phase == Phase.WATCH and playing_him() and not front.visible

## He has come to two doors, and nothing in the building moves until you've said which.
func at_fork() -> bool: return phase == Phase.WATCH and playing_him() and sim.look_t > 0.0 and sim.next_cell < 0 and _you.picked < 0 and not sim.over and not sim.scratching()

## He's standing over a parcel he could have, and nothing in the building moves until you've said whether he will.
func at_box() -> bool: return phase == Phase.WATCH and playing_him() and sim.deciding() and sim.parcel.can and _you.verdict < 0

## For a moment nothing counts, so the key you were pressing for a door doesn't spend his money.
const TOO_SOON := 0.3
func answer_box(buy: bool) -> void: if at_box() and sim.parcel.t >= TOO_SOON: _you.verdict = int(buy)

## -1 is the door that's higher on the screen and 1 is the lower one. Over a parcel the same two keys are the upper answer and the lower.
func pick_door(way: int) -> void:
	if sim.deciding(): answer_box(way < 0)
	elif at_fork():
		_you.picked = fork.doors()[0 if way < 0 else 1]
		_leaning = 0
	else:
		_leaning = way
		_lean_t = EARLY

func ask_him(move: String) -> void: if not at_fork() and not sim.deciding(): _you.ask(move)

# --- With a controller ------------------------------------------------------

## The button in the middle: it stops everything, and it starts it again from wherever you'd got to in there.
func pad_start() -> void:
	if letter.visible and letter.alone: letter.shut()
	elif front.visible and front.pausing(): front.close()
	elif front.visible or phase == Phase.TITLE: pad.click()
	else: _pause_page()

## The one that means no.
func pad_back() -> void:
	if letter.visible and letter.alone: letter.shut()
	elif front.visible: front.back()

func _pause_page() -> void:
	_let_go()
	front.show_pause()

## The controller has gone, and he's halfway across a room.
func unplugged() -> void: if _running(): _pause_page()

# --- While you're away ------------------------------------------------------

var away := false                 # you're looking at another tab or another window
var _page_calls: Array = []       # what the browser calls. They have to be kept somewhere

## Whether anything would go on without you.
func _running() -> bool:
	if front.visible: return false
	match phase:
		Phase.WATCH: return not paused
		Phase.BUILD: return panels.gen.running
		Phase.DRAFT: return press.busy()
	return false

## It's quiet till you're back. If he was on his way, the pause page is up, and it stays up until you say.
func step_away() -> void:
	if away or not front.pause_away: return
	away = true
	sound.away = true
	if _running(): _pause_page()

func come_back() -> void:
	away = false
	sound.away = false

func _notification(what: int) -> void:
	if not is_node_ready(): return
	if what in [NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_APPLICATION_FOCUS_OUT]: step_away()
	elif what in [NOTIFICATION_WM_WINDOW_FOCUS_IN, NOTIFICATION_APPLICATION_FOCUS_IN]: come_back()

## A browser stops drawing a page nobody can see, so it has to say so itself before it does.
func _listen_to_the_page() -> void:
	var page := JavaScriptBridge.get_interface("document")
	var heard := func(_e: Array) -> void:
		if page.hidden or not page.hasFocus(): step_away()
		else: come_back()
	var call_me: JavaScriptObject = JavaScriptBridge.create_callback(heard)
	_page_calls.append(call_me)
	page.addEventListener("visibilitychange", call_me)
	for what in ["blur", "focus"]: JavaScriptBridge.get_interface("window").addEventListener(what, call_me)

# --- Watching ---------------------------------------------------------------

const SETTLES := 0.35             # seconds before he's standing still at a fork

func press_play(with_seed := _rng.randi()) -> void:
	if phase != Phase.BUILD or panels.gen.running or panels.gen.waiting: return
	practice.stop()
	view.clear_marks()
	_let_go()
	said = ""
	view.locking = false
	phase = Phase.WATCH
	sim = run.practice(with_seed) if _trial else run.start_attempt(with_seed)
	if playing_him():
		_you = You.new()
		sim.brain = _you
		_leaning = 0
		speed = 1
	view.reset(sim)
	view.hang(not run.letter().is_empty() and not playing_him())
	panels.men.start()
	panels.clock.start(sim)
	paused = false
	_said.clear()
	_said_at = 0.0
	_acc = 0.0; _slow = 1.0; _freeze = 0.0; _heart = 0.0; _after = 0.0
	sound.scene("watch")
	sound.play("door")
	_say("start")

func _set_speed(n: int) -> void:
	if phase != Phase.WATCH: return
	if n == 0: paused = not paused
	else:
		speed = n
		paused = false
	sound.play("click")

## He says something, at most once an attempt for each reason.
func _say(trigger: String) -> void:
	if _said.has(trigger): return
	_said[trigger] = true
	_said_at = sim.t if sim else 0.0
	if trigger == "start": view.speak(Story.opening(run, _rng.randi_range(0, 99)))
	else: view.speak(Story.says(trigger, run.age(), _rng.randi_range(0, 99), sim.short_by() if sim else 0))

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
	var held_up := paused or front.visible and phase != Phase.TITLE
	if walking() and not paused: _hands(dt)
	var stopped := not held_up and at_fork()
	_stood = _stood + dt if stopped else 0.0
	if stopped: sim_dt = dt if _stood < SETTLES else 0.0        # he finishes his step, and then everything's still
	elif phase == Phase.WATCH and not held_up:
		_slow = lerpf(_slow, lerpf(1.0, 0.45, d), minf(1.0, dt * 6.0))
		_freeze -= dt
		if _freeze <= 0.0: sim_dt = dt * speed * _slow
		_acc += sim_dt
		while _acc >= FloorSim.STEP and not sim.over and _freeze <= 0.0:
			_acc -= FloorSim.STEP
			sim.step()
			for e in sim.events: _on_event(e)
			sim.events.clear()
			if _stirred and not playing_him(): panels.men.stir()
			_stirred = false
		panels.portrait.maybe = sim.clock
		_score(d)
		if d > 0.35:
			_heart -= dt
			if _heart <= 0.0:
				_heart = lerpf(1.0, 0.6, d)
				sound.play("heart", lerpf(-8.0, 0.0, d))
		if sim.scratching() or sim.deciding(): sim_dt = 0.0           # everything holds its breath but the card, or him over his parcel
		sound.deciding(sim.deciding())
		sound.blackout(view._dead(), sim.over)
		if sim.over:
			_after += dt
			sim_dt = dt
			if _after > {"through": 2.8, "old": 4.6}.get(sim.end, 2.0):
				if _trial: _tried()
				else: _report()
	elif phase != Phase.BUILD and phase != Phase.WATCH: sim_dt = dt
	if phase == Phase.BUILD:
		practice.advance(dt, view, sound, panels.men)
	view.hurry = speed
	view.building_it = phase == Phase.BUILD
	view.advance(0.0 if held_up and phase == Phase.WATCH or _stood >= SETTLES else dt, sim_dt)
	_camera(dt, d)

## The band gains a player with every room, and the whistle dries up with his money.
func _score(d: float) -> void:
	sound.tension = d
	sound.rush = maxf(1.0, speed)
	sound.band = 3.0 if sim.at_gate() else minf(2.0, sim.room * 0.7)
	sound.whistle = 0.0 if sim.over and not sim.escaped else clampf((sim.coins - 10) / 15.0, 0.0, 1.0)

func _camera(dt: float, d: float) -> void:
	_shake = maxf(0.0, _shake - dt * 2.6)
	var want := 0.0
	if phase == Phase.WATCH and sim: want = maxf(d, 0.4 if sim.at_gate() else 0.0)
	_zoom = lerpf(_zoom, want, minf(1.0, dt * 3.0))
	var jolt := Vector2(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1)) * _shake * _shake * 13.0
	var shots := {Phase.TITLE: OverheadView.Shot.TITLE, Phase.WATCH: OverheadView.Shot.WATCH, Phase.LETTER: OverheadView.Shot.LETTER, Phase.REPORT: OverheadView.Shot.REPORT, Phase.ENDING: OverheadView.Shot.TITLE, Phase.LANDING: OverheadView.Shot.LANDING}
	view.aim(dt, shots.get(phase, OverheadView.Shot.BUILD), _zoom, jolt)

func jolt(n: float) -> void: _shake = maxf(_shake, n)

func _on_event(e: Dictionary) -> void:
	if e.type in STIRS: _stirred = true
	match e.type:
		"take":
			view.take(e)
			panels.knock(e.n)
			panels.portrait.hurt = 1.0
			sound.coin(view.chain)
			if e.n >= 4: sound.coin(view.chain + 2)
			if e.kind == "collector": sound.play("nag", -10.0)
			jolt(0.25)
			if Defs.TOOLS.has(e.kind) and sim.t - _said_at > 5.0: _say(e.kind)
		"windup":
			view.wind_up(e)
			sound.play("final_windup" if e.final else "windup", -2.0 if e.final else -10.0)
		"slam":
			view.slam(e)
			sound.play("final_slam" if e.final else "slam", 0.0 if e.hit else -5.0)
			_shake = (1.0 if e.hit else 0.55) * (1.5 if e.final else 1.0)
			if e.hit: _freeze = 0.18 if e.final else 0.09
			elif e.dodged: view.dodged(e.tool)
		"dash":
			sound.play("whoosh", -3.0)
			panels.used["dash"] = 1.0
		"cooling":
			view.cooling()
			sound.play("cooling", -2.0)
		"insure":
			sound.play("umbrella", -6.0)
			panels.used["insurance"] = 1.0
		"covered":
			view.flash(e.tool)
			view.say("Insurance paid %d" % e.n, Look.INK, 22)
			sound.play("umbrella", -8.0, 1.4)
		"insurance_broken":
			view.shield_break()
			sound.play("shatter", -4.0)
			view.say("Not covered", Look.INK, 24)
		"hustle":
			sound.play("hustle", -4.0)
			panels.used["hustle"] = 1.0
			view.say("Side Hustle", Look.INK, 22)
		"earn":
			view.earn()
			sound.earned()
		"hustle_stopped":
			sound.play("strike_broken", -6.0)
			view.say("Wages taken", Look.INK, 24)
		"strike":
			sound.play("strike", -6.0)
			panels.used["strike"] = 1.0
			view.say("Walkout" if sim.has("walkout") > 0 else "Strike", Look.INK, 24)
		"collector_wakes": sound.play("phone", -9.0)
		"sit":
			sound.play("sit", -6.0)
			if sim.t - _said_at > 4.0: _say("paperwork")
		"signed": sound.play("signed", -5.0)
		"sprung":
			view.show.sprung(e)
			sound.play(SPRUNG[e.kind][0], SPRUNG[e.kind][1])
			if sim.t - _said_at > 4.0: _say(e.kind)
		"held":
			sound.play("punch_in", -7.0)
			if sim.t - _said_at > 4.0: _say("clock")
		"let_go":
			view.show.let_go()
			sound.play("punch", -4.0)
		"perk":
			var info := PowerUps.info(e.id)
			panels.used[e.id] = 1.0
			view.say(info.name, Look.INK, 24)
			match e.id:
				"terms":
					view.gate_paid = 0
					view.show_gate()
					jolt(1.0)
					sound.play("shatter", -2.0)
				"fund": sound.play("epic", -6.0)
		"room":
			for tool in sim.tools:
				if tool.room != e.cell or tool.off > 0.0: continue
				if tool.kind == "loan" and sim.t - _said_at > 5.0: _say("loan")
			sound.thing(view.thing(e.cell))
		"want": sound.play("mark", -8.0)
		"look":
			if e.options.size() > 1:
				sound.play("look", -5.0)
				sound.ahead(e.options.map(view.thing))
		"choose":
			view.chose(e)
			sound.play("click", -2.0)
			if e.want >= 0: sound.play("mark_yes" if e.got else "mark_no", -3.0)
			if sim.plan.ways(sim.cell).any(func(c): return sim.plan.warned(sim.tools, c)) and not sim.plan.warned(sim.tools, e.cell): sound.play("bea_board", -8.0)
		"door": sound.play("door", -5.0)
		"badge":
			sound.play("badge", -4.0)
			view.watchers.halt()
		"gift":
			view.open_gift(e.cell)
			sound.play("gift", -2.0)
			view.say("+%d" % e.n, Look.INK, 30)
			_say("gift")
		"parcel":
			label.show_it(e, sim.coins)
			sound.play("parcel")
		"parcel_over":
			label.settle(e)
			sound.play("parcel_open" if e.bought else ("parcel_leave" if e.can else "parcel_short"))
			if e.bought: view.open_parcel(e)
			if not playing_him(): _say("box_" + (e.id if e.bought else ("leave" if e.can else "short")))
		"parcel_works":
			view.parcel_works(e)
			sound.play({"pig": "box_pig_smash"}.get(e.id, "box_" + e.id))
		"scratch":
			card.open(e.panels, e.n)
			sound.scratching = true
			sound.play("scratch_card")
			_say("scratch")
		"scratch_panel":
			card.uncovered(e.i)
			if e.i == 2: sound.play("scratch_match" if e.match else "scratch_no")
			elif e.match:
				sound.play("scratch_same")
				_say("scratch_match")
			jolt(0.25 if e.i < 2 or not e.match else 0.6)
		"scratch_over":
			card.finish()
			sound.scratching = false
			_say("scratch_win" if e.n > 0 else "scratch_no")
		"stress":
			panels.clock.stressed(e.n)
			view.show.stressed()
			sound.play("stress", -2.0)
			sound.play("press_3", -6.0, 0.75)
			sound.hush(1.2)
			jolt(0.7)
			_freeze = 0.3
		"year":
			# He looks it, too.
			view.age = run.age() + e.n
			panels.clock.strike(e.n)
			panels.portrait.pop()
			if view.age >= run.end_age:
				view.dusk = true
				sound.retire()
			else: sound.year(e.n)
		"pay":
			_say("gate")
			view.pay()
			sound.pay(e.paid)
		"moment":
			sound.play(e.id)
			_say(e.id)
			view.moment(e.id)
		"closing_soon":
			view.dusk = true
			sound.play("closing_soon")
		"closing": view.closing = true
		"queue":
			view.cut()
			panels.used.queue = 1.0
			view.say(PowerUps.info("queue").name, Look.INK, 24)
			sound.play("queue")
			jolt(0.6)
			_say("queue")
		"over":
			sound.whistle = 1.0 if e.escaped else 0.0
			if e.escaped: sound.play("gate_open", -2.0)
			elif sim.end != "old": sound.play("held", -2.0)
			if e.escaped and view.pinned: view.give_letter()
			sound.lean = 0.0
			_said.erase(sim.end)
			_say(sim.end)

# --- After the attempt ------------------------------------------------------

## You've walked your own floor. It's as you left it.
func _tried() -> void:
	var how := Story.walked(sim)
	_open_floor()
	_to_build()
	said = how

func _report() -> void:
	phase = Phase.REPORT
	run.finish_attempt(sim)
	panels.start_report()
	panels.portrait.maybe = 0.0
	panels.portrait.years = run.age()
	view.age = run.age()
	panels.men.stop()
	view.gate_paid = view.gate_total if sim.escaped else sim.paid
	view.show_gate()
	if not sim.escaped:
		view.gate_paid = run.result.gate_now
		view.show_gate()
	sound.age = run.age()
	sound.tension = 0.0
	sound.scene("build")
	sound.play("till", -4.0)

## What the report's button says.
func next_word() -> String:
	if phase != Phase.REPORT or run.result.is_empty(): return ""
	if not run.result.letter.is_empty(): return Story.UI.next_letter
	if run.lost() or run.won(): return Story.UI.finish
	if not sim.escaped: return Story.UI.next_gift if run.staged else Story.UI.next_draw
	return Story.UI.upstairs if run.next_depts().size() > 1 and not run.staged else Story.UI.next_floor % run.here().name

## The report's button: his letter, the next floor, the press, or the ending.
func next() -> void:
	if phase != Phase.REPORT: return
	sound.play("click")
	if not run.result.letter.is_empty():
		phase = Phase.LETTER
		view.read_letter = true
		letter.open(run.result.letter, run.age())
		sound.scene("letter")
		return
	_move_on()

func _letter_read() -> void:
	if phase != Phase.LETTER: return             # opened from His Post
	view.read_letter = false
	var yours: Dictionary = run.result.for_you
	if yours.is_empty() or view.nobody:
		_move_on()
		return
	# He has left one for you. Nobody is on the step this time, and nobody plays.
	view.read_letter = true
	view.nobody = true
	sound.scene("off")
	letter.open.call_deferred(yours, run.age())

func _move_on() -> void:
	if run.lost() or run.won(): _end()
	elif sim.escaped: _upstairs()
	else: _to_press()

func _upstairs() -> void:
	if run.next_depts().size() > 1:
		if not run.staged:
			_at_the_sign()
			return
		run.send_to(run.next_depts()[randi() % 2])      # it's the Company that points the sign
	_open_floor()
	_to_build()
	sound.play("door")

## At the top of the stairs there's a sign, and you're the one who points it.
func _at_the_sign() -> void:
	phase = Phase.LANDING
	view.nobody = false
	view.carried = run.kept
	view.land()
	view.speak(Story.says("sign", run.age(), run.floor_no + Records.runs))
	landing.open(run.next_depts())

func _sent(dept: int) -> void:
	if phase != Phase.LANDING: return
	run.send_to(dept)
	_open_floor()
	_to_build()
	sound.play("door")

func _to_press() -> void:
	phase = Phase.DRAFT
	sound.scene("draft")
	var his := run.deal_theirs()
	if run.staged:
		_their_pick = ""
		press.start(his.cards, "", [] as Array[String])
		return
	_their_pick = his.pick
	press.start(his.cards, his.pick, run.deal())

## `id` is "" if you ruined all three.
func _drafted(id: String) -> void:
	if run.staged:
		run.take(id)
		var had := run.yours.duplicate()
		foe.draft(run)
		for x in run.yours: if run.yours[x] != had.get(x, 0): _printed = x
		_to_build()
		return
	if _their_pick != "": run.take(_their_pick)
	if id != "": run.take(id)
	else: run.leave_press()
	# If there's a new floor to pick he's off up the stairs, even if you left the run here and came back to it.
	if run.at_sign: _upstairs()
	else: _to_build()

func _end() -> void:
	phase = Phase.ENDING
	var free := run.lost()
	front.show_ending(Story.ending(run, sim), free, run.age())
	if free or run.staged: sound.ending(free)
	else: sound.scene("off")                   # the music waits till the page comes up
