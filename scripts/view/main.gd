extends Node2D
## Runs the game: title, shop and build, call it, watch, report, his letter, the press, go again.

enum Phase { TITLE, BUILD, WATCH, REPORT, LETTER, DRAFT, ENDING, LANDING }

var phase := Phase.TITLE
var run: RunState
var sim: FloorSim
var speed := 1
var paused := false
var bets := {}                    # what each call pays, kept up to date while you build

var view: OverheadView
var panels := Panels.new()
var press := Press.new()
var letter := LetterView.new()
var landing := Landing.new()
var card := ScratchCard.new()
var front := FrontNote.new()      # the title, the pause menu and the endings, all on one big note
var sound := Sound.new()
var pace := Pace.new()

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
var _lifted := false              # what you're carrying came off the floor, so it's sold already
var _their_pick := ""
var _said := {}
var _said_at := 0.0
var _stirred := false              # something happened that could change how this ends

const NOWHERE := Vector2i(-1, -1)
const STIRS := ["room", "door", "moment", "choose", "slam", "scratch_over", "gift", "strike", "perk", "queue", "hustle_stopped"]

func _ready() -> void:
	_rng.randomize()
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
	press.game = self
	ui.add_child(press)
	letter.game = self
	ui.add_child(letter)
	landing.game = self
	ui.add_child(landing)
	landing.sent.connect(_sent)
	front.game = self
	ui.add_child(front)
	panels.pick_started.connect(_pick)
	panels.called.connect(press_play)
	panels.packet_changed.connect(_packet)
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

func new_run() -> void:
	run = RunState.new()
	_begin()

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
	if not run.walking.is_empty(): press_play(run.walking.call, run.walking.seed)      # he was on his way when you left. It goes just the same
	elif run.pending_draw: _to_press()
	elif run.floor_attempts == 0 and run.layout.is_empty() and run.next_depts().size() > 1: _at_the_sign()
	elif run.attempt == 1 and run.yours.is_empty() and (run.presses == 0 or run.dealt): _first_draw()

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
	sound.scratching = false

func _open_floor() -> void:
	if view: view.queue_free()
	view = OverheadView.new()
	view.plan = run.plan
	view.floor_no = mini(run.floor_no, Defs.STAKES.size() - 1)
	view.dept = run.dept
	view.age = run.age()
	view.on_pipe_coin = func(): if _rng.randf() < 0.5: sound.play("tick", -16.0, _rng.randf_range(0.8, 1.2))
	view.watchers.sound = func(what: String): if phase == Phase.WATCH and not sim.over: sound.play(what, -8.0)
	view.on_filled = func(): sound.play("filled")
	view.on_reach = func(): sound.play("tongs", -8.0)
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
	view.layout = run.layout
	view.start_coins = run.coins()
	view.yours = run.yours
	view.gate_total = run.toll()
	view.gate_paid = run.in_gate
	view.age = run.age()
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
	_changed()
	var was: int = run.result.get("packet_was", run.packet)
	panels.packet.open(was, run.result.get("wages", 0) if run.packet > was else 0)

## A year of your own in his packet, or one of them back out.
func _packet(by: int) -> void:
	if phase != Phase.BUILD: return
	if not (run.stuff() if by > 0 else run.unstuff()): return
	panels.packet.bump()
	if by > 0: sound.packet(run.packet)
	else: sound.play("packet_gone", -4.0)
	_changed()

## Something on the floor moved, so the odds did too.
func _changed() -> void:
	bets.clear()
	for call in run.calls(): bets[call] = run.bet(call)
	_rehearse()
	run.save()                                     # there's nothing you can do in here that closing the window loses

## Ten goes at the floor as it stands. An empty one has nothing to tell you.
func _rehearse() -> void:
	practice.start(run, _leaning())
	if not run.layout.is_empty(): return
	practice.stop()
	view.clear_marks()
	panels.men.leave()

## The call the mouse is over. The practice runs show that one.
func _leaning() -> String: return "bait" if panels.calls.has("bait") and panels.calls.bait.is_hovered() else "hold"

var practice := Practice.new()

func _pick(kind: String) -> void:
	if run.money < run.price(kind): return
	view.ghost = kind
	_lifted = false
	_press_at = _mouse
	sound.play("note_slide", -6.0)

func _drop(p: Vector2) -> void: _put_down(NOWHERE if _over_panel(p) else view.slot_at(p))

## Puts down whatever you're carrying. Off the floor and into nobody's hands is a sale.
func _put_down(slot := NOWHERE) -> void:
	var kind := view.ghost
	view.ghost = ""
	if slot.x >= 0: sound.play("place" if run.buy(kind, slot) else "strike_broken", -2.0)
	elif _lifted: sound.play("till", -4.0)
	else: return
	_lifted = false
	_changed()

func _input(e: InputEvent) -> void:
	if e is InputEventMouse: _mouse = e.position
	if e is InputEventKey and e.pressed and not e.echo: _key(e.keycode)
	if phase != Phase.BUILD or front.visible: return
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
				var kind: String = run.layout[i].kind
				run.sell(i)
				_lifted = true
				view.ghost = kind
				_press_at = e.position
				sound.play("note_slide", -6.0)
		elif e.button_index == MOUSE_BUTTON_LEFT and view.ghost != "":
			if e.position.distance_to(_press_at) > 12.0: _drop(e.position)
		elif e.button_index == MOUSE_BUTTON_RIGHT and e.pressed:
			if view.ghost != "": _put_down()
			else:
				var j := run.placed_at(view.slot_at(e.position))
				if j >= 0:
					run.sell(j)
					sound.play("till", -4.0)
					_changed()

func _over_panel(p: Vector2) -> bool:
	return Rect2(16, 460, 260, 242).has_point(p) or Panels.COLUMN.has_point(p) or panels.packet.covers(p) or panels.calls.values().any(func(b): return b.visible and b.get_rect().has_point(p))

func _key(code: int) -> void:
	if code == KEY_M: sound.toggle_mute()
	elif code == KEY_ESCAPE:
		if letter.visible and letter.alone: letter.shut()
		elif front.visible: front.back()
		else:
			if view.ghost != "": _put_down()
			front.show_pause()
	if front.visible: return
	match code:
		KEY_SPACE:
			if phase == Phase.WATCH: _set_speed(0)
			elif phase == Phase.REPORT: next()
		KEY_1: _set_speed(1)
		KEY_2: _set_speed(2)
		KEY_4: _set_speed(4)

# --- Watching ---------------------------------------------------------------

func press_play(call := "hold", with_seed := _rng.randi()) -> void:
	if phase != Phase.BUILD or not bets[call].can: return
	practice.stop()
	view.clear_marks()
	view.ghost = ""
	view.locking = false
	phase = Phase.WATCH
	sim = run.start_attempt(with_seed, call)
	view.reset(sim)
	view.hang(call == "bait", run.packet, not run.letter().is_empty())
	panels.men.start()
	panels.card.start(sim, run.subject(), call == "hold" and (run.attempt > 2 or Records.runs > 0))      # nobody's told you he's paid by the room before that
	if call == "bait": sound.play("envelope_pin")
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
	if phase == Phase.WATCH and not held_up:
		_slow = lerpf(_slow, lerpf(1.0, 0.45, d), minf(1.0, dt * 6.0))
		_freeze -= dt
		if _freeze <= 0.0: sim_dt = dt * speed * _slow
		_acc += sim_dt
		while _acc >= FloorSim.STEP and not sim.over and _freeze <= 0.0:
			_acc -= FloorSim.STEP
			sim.step()
			for e in sim.events: _on_event(e)
			sim.events.clear()
			if _stirred: panels.men.stir()
			_stirred = false
		_score(d)
		if d > 0.35:
			_heart -= dt
			if _heart <= 0.0:
				_heart = lerpf(1.0, 0.6, d)
				sound.play("heart", lerpf(-8.0, 0.0, d))
		if sim.scratching(): sim_dt = 0.0           # everything holds its breath but the card
		if sim.over:
			_after += dt
			sim_dt = dt
			if _after > (2.8 if sim.escaped else 2.0): _report()
	elif phase != Phase.BUILD: sim_dt = dt
	if phase == Phase.BUILD:
		view.start_coins = run.coins(_leaning())      # lean on Bait and he borrows against the years
		if practice.call != _leaning(): _rehearse()
		view.hang(_leaning() == "bait" and run.calls().has("bait"), run.packet, not run.letter().is_empty())
		practice.advance(dt, view, sound, panels.men)
	view.advance(0.0 if held_up and phase == Phase.WATCH else dt, sim_dt)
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
			if e.kind == "collector": sound.play("zap", -12.0)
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
			elif e.dodged: view.dodged()
		"dash":
			sound.play("whoosh", -3.0)
			panels.used["dash"] = 1.0
		"cooling":
			view.cooling()
			sound.play("cooling", -2.0)
		"insure":
			sound.play("umbrella", -6.0)
			panels.used["insurance"] = 1.0
			view.say("Insured", Look.INK, 22)
		"covered":
			view.flash(e.tool)
			view.say("Covered", Look.INK, 18)
			sound.play("umbrella", -18.0, 1.6)
		"insurance_broken":
			view.shield_break()
			sound.play("shatter", -4.0)
			view.say("Over the limit", Look.INK, 24)
		"hustle":
			sound.play("hustle", -4.0)
			panels.used["hustle"] = 1.0
			view.say("Side Hustle", Look.INK, 22)
		"earn":
			view.earn()
			sound.play("tick", -8.0, 1.5)
		"hustle_stopped":
			sound.play("strike_broken", -6.0)
			view.say("Wages taken", Look.INK, 24)
		"strike":
			sound.play("strike", -6.0)
			panels.used["strike"] = 1.0
			view.say("Walkout" if sim.has("walkout") > 0 else "Strike", Look.INK, 24)
		"strike_broken":
			sound.play("strike_broken", -4.0)
			view.say("Strike broken", Look.INK, 24)
		"collector_wakes": sound.play("wake", -12.0)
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
				if tool.kind == "paperwork": sound.play("paper", -4.0)
				if tool.kind in ["paperwork", "loan"] and sim.t - _said_at > 5.0: _say(tool.kind)
		"hour":
			panels.card.punch(e.n)
			if panels.card.up: sound.hour(e.n)
		"look": if e.options.size() > 1: sound.play("look")
		"choose":
			view.chose(e.cell)
			sound.play("click", -2.0)
		"door": sound.play("door", -5.0)
		"badge":
			sound.play("badge", -4.0)
			view.watchers.halt()
		"gift":
			view.open_gift(e.cell)
			sound.play("gift", -2.0)
			view.say("+%d" % e.n, Look.INK, 30)
			_say("gift")
		"letter_seen": _say("bait")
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
		"year":
			# The count stops on the year he'd be too old to leave. After that there's nothing left to win.
			var left := run.end_age - run.age()
			if e.n > left: return
			view.year(e.n, run.end_age if e.n == left else 0)
			panels.portrait.maybe = e.n
			if e.n == left: sound.retire()
			else: sound.year(e.n)
			jolt(0.15 if e.n < left else 0.7)
		"year_pop":
			view.pop_years()
			panels.portrait.maybe = 0.0
			panels.portrait.pop()
			sound.play("year_pop")
			jolt(0.8)
		"pay":
			_say("gate")
			view.pay()
			if panels.card.spoil():
				sound.play("packet_gone")
				jolt(0.6)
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
			sound.play("gate_open" if e.escaped else "held", -2.0)
			if e.escaped and view.pinned: view.give_letter()
			sound.lean = 0.0
			_said.erase(sim.end)
			_say(sim.end)

# --- After the attempt ------------------------------------------------------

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
	if not run.result.staff.is_empty() and run.result.staff.n > 0:
		view.whip_round(run.result.staff.n, run.result.gate_now, run.result.filled)
		sound.play("whip_round", -6.0)
	elif not sim.escaped:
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
	if not sim.escaped: return Story.UI.next_draw
	return Story.UI.upstairs if run.next_depts().size() > 1 else Story.UI.next_floor % run.here().name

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
		_at_the_sign()
		return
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
	_their_pick = his.pick
	press.start(his.cards, his.pick, run.deal())

## `id` is "" if you ruined all three.
func _drafted(id: String) -> void:
	if _their_pick != "": run.take(_their_pick)
	if id != "": run.take(id)
	else: run.leave_press()
	# If they paid his way he's off up the stairs, even if you left the run here and came back to it.
	if run.result.get("filled", false) or run.floor_attempts == 0 and run.layout.is_empty() and run.next_depts().size() > 1: _upstairs()
	else: _to_build()

func _end() -> void:
	phase = Phase.ENDING
	var free := run.lost()
	front.show_ending(Story.ending(run, sim), free, run.age())
	sound.ending(free)
