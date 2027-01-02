extends SceneTree
## Plays a whole run through the real game, by mouse, keyboard or controller, from the first click to the last page,
## and says what it didn't like. Nothing of yours is touched: it keeps its own save file.
##   HOW=win SEED=1 godot --headless --path . --fixed-fps 20 --audio-driver Dummy -s tests/play.gd
## HOW    win or lose (running the Company, well or badly), keys or pad (playing as him)
## LEAVE  set to 1, it closes the game at every kind of moment and carries on, and checks nothing changed
## FRESH  set to 1 as well, it compares the floor after every attempt with one that's just been opened
## W, A   which courier, 0 to 2 each.  KNOWN=1  not the first run ever.  SHOTS  a folder for pictures (needs a screen)
var g: Node
var how := OS.get_environment("HOW")
var dice := RandomNumberGenerator.new()
var leaves := OS.get_environment("LEAVE") != ""
var shots := OS.get_environment("SHOTS")
var left := {}              # kind of moment -> times left there
var soft := false
var boss: Manager
var bad := {}
var expect := {}            # what the walk he's on should come to
var speeds := {}
var mine := ""
var told := 0

func him() -> bool: return how in ["keys", "pad"]
func oops(s: String) -> void:
	s = s.replace("\n", " ").left(330)
	bad[s] = bad.get(s, 0) + 1
	if bad[s] <= 2: print("OOPS a%d f%d %s: %s" % [g.run.attempt if g and g.run else -1, g.run.floor_no + 1 if g and g.run else -1, g.Phase.keys()[g.phase] if g else "", s])

func frames(n: int) -> void: for i in n: await process_frame
func until(done: Callable, what: String, most := 4000) -> bool:
	for i in most:
		if done.call(): return true
		await process_frame
	oops("STUCK waiting for " + what)
	if g.sim: print("  more: room %d room_t %.1f shift %.1f doors %s sticks %s held %s still %.1f buying %.1f spun %d desk %d hustle %.1f dash %.1f layout %s coins %d ids %s" % [g.sim.room, g.sim.room_time, g.sim.shift(), g.sim.doors, g.sim.sticks, g.sim.held, g.sim.still_t, g.sim.buying, g.sim.spun, g.sim.at_desk, g.sim.hustle_t, g.sim.dash_t, g.run.layout.map(func(t): return [t.kind, t.room, t.grade]), g.sim.coins, g.run.yours])
	if g.sim: print("  state: sim t %.2f x %.1f cell %d next %d look %.2f over %s deciding %s scratching %s paused %s front %s %s | at_fork %s at_box %s picked %s dir %s freeze %.2f stood %.2f held %s" % [g.sim.t, g.sim.x, g.sim.cell, g.sim.next_cell, g.sim.look_t, g.sim.over, g.sim.deciding(), g.sim.scratching(), g.paused, g.front.visible, g.front._mode, g.at_fork(), g.at_box(), g._you.picked if g._you else "", g._you.dir if g._you else "", g._freeze, g._stood, g.pad.holding])
	return false

func mouse(p: Vector2, down: bool, b := MOUSE_BUTTON_LEFT) -> void:
	p = root.get_final_transform() * p
	var m := InputEventMouseMotion.new(); m.position = p; m.global_position = p
	Input.parse_input_event(m)
	var e := InputEventMouseButton.new()
	e.button_index = b; e.pressed = down; e.position = p; e.global_position = p
	Input.parse_input_event(e); Input.flush_buffered_events()
func click(p: Vector2) -> void:
	mouse(p, true); await process_frame
	mouse(p, false); await process_frame
func mid(c: Control) -> Vector2: return c.get_global_rect().get_center()
func key(code: int, down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = code; e.physical_keycode = code; e.pressed = down
	Input.parse_input_event(e); Input.flush_buffered_events()
func tapkey(code: int) -> void:
	key(code, true); await process_frame
	key(code, false); await process_frame
func button(b: int, down: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = b; e.pressed = down
	Input.parse_input_event(e); Input.flush_buffered_events()
func tap(b: int) -> void:
	button(b, true); await frames(2)
	button(b, false); await frames(2)

var shot_n := 0
func shot(tag: String) -> void:
	if shots == "": return
	RenderingServer.render_loop_enabled = true
	await frames(3)
	await RenderingServer.frame_post_draw
	var im := root.get_texture().get_image()
	im.save_jpg("%s/%02d_%s.jpg" % [shots, shot_n, tag], 0.9)
	shot_n += 1
	RenderingServer.render_loop_enabled = false

# --- What's on screen -----------------------------------------------------------

## Everything you could see or hear, counted.
func looks() -> Dictionary:
	var out := {}
	var add := func(k: String, n := 1.0) -> void: out[k] = snappedf(out.get(k, 0.0) + n, 0.01)
	for n in g.find_children("*", "", true, false):
		if n is Node3D and n.is_visible_in_tree():
			if n is Light3D: add.call("light %s" % n.get_class(), n.light_energy)
			elif n is Label3D:
				if n.text != "" and n.modulate.a > 0.02: add.call("says '%s'" % n.text.replace("\n", "/"))
			elif n is MultiMeshInstance3D: add.call("multi", n.multimesh.visible_instance_count if n.multimesh and n.multimesh.visible_instance_count >= 0 else (n.multimesh.instance_count if n.multimesh else 0))
			elif n is GPUParticles3D or n is CPUParticles3D: if n.emitting: add.call("particles")
			elif n is GeometryInstance3D: add.call("mesh")
		elif n is CanvasItem and n.is_visible_in_tree(): add.call("2d %s" % (n.get_script().get_global_name() if n.get_script() else n.get_class()))
		elif n is AudioStreamPlayer and n.playing and n.volume_db > -50: add.call("sound %s" % (n.stream.resource_path.get_file() if n.stream else ""))
	return out

func compare(a: Dictionary, b: Dictionary, what: String) -> void:
	for k in a.keys() + b.keys().filter(func(x): return not a.has(x)):
		if not (k.begins_with("sound ") and not k.contains("loop") and not k.contains("music") and not k.contains("air")) and absf(a.get(k, 0.0) - b.get(k, 0.0)) > 0.05: oops("%s: %s is %s, and fresh it's %s" % [what, k, a.get(k, 0.0), b.get(k, 0.0)])

## Nothing that belongs to another page is up.
func tidy(where: String) -> void:
	var want := {"card": false, "label": false, "press": where == "draft", "letter": where == "letter", "landing": where == "sign", "fork": false}
	for k in want:
		if k == "fork": if g.at_fork() and where != "watch": oops("a fork on the %s page" % where)
		if k in ["card", "label"] and where == "report": continue      # they fade
		if k != "fork" and g.get(k).visible != want[k]: oops("%s is %s on the %s page" % [k, "up" if g.get(k).visible else "missing", where])
	if g.sound.scratching: oops("still scratching on the %s page" % where)

## Painted words on top of each other, on the floor.
func words(where: String) -> void:
	var cam := root.get_camera_3d()
	if cam == null: return
	var seen := []
	for n in g.view.find_children("*", "Label3D", true, false):
		if not n.is_visible_in_tree() or n.text.strip_edges() == "" or n.modulate.a < 0.1: continue
		var box: AABB = n.global_transform * n.get_aabb()
		if n.billboard != BaseMaterial3D.BILLBOARD_DISABLED: continue
		var top: Node = n.get_parent()
		while top.get_parent() != g.view and top.get_parent().get_parent() != g.view: top = top.get_parent()
		var r := Rect2()
		for i in 8:
			var q := box.get_endpoint(i)
			if cam.is_position_behind(q): continue
			var p := cam.unproject_position(q)
			r = Rect2(p, Vector2.ZERO) if i == 0 else r.expand(p)
		seen.append([n.text.replace("\n", "/"), r, n.global_position, top])
	for i in seen.size(): for j in range(i + 1, seen.size()):
		var x: Rect2 = seen[i][1].intersection(seen[j][1])
		var least := minf(seen[i][1].get_area(), seen[j][1].get_area())
		if Rect2(20, 20, 1240, 680).has_point(x.get_center()) and least > 30.0 and x.get_area() > least * 0.35 and seen[i][3] != seen[j][3] and seen[i][0] != seen[j][0]:
			oops("%s: '%s' over '%s' at %s and %s" % [where, seen[i][0], seen[j][0], seen[i][1].get_center().round(), seen[j][1].get_center().round()])
			var pair: String = seen[i][0].left(4) + seen[j][0].left(4)
			if shots != "" and OS.get_environment("OVER") != "" and not left.has(pair): left[pair] = 1; await shot("over_" + pair.replace(" ", ""))

## Nothing's gone off to nowhere.
func sums(where: String) -> void:
	for n in g.view.find_children("*", "Node3D", true, false):
		if not n.transform.is_finite():
			var chain := ""
			var m: Node = n
			while m != g.view and m: chain += " < %s(%s)" % [m.name, m.get_script().resource_path.get_file() if m.get_script() else m.get_class()]; m = m.get_parent()
			var s: FloorSim = g.sim
			oops("%s: not a number: %s %s" % [where, chain, n.transform])
			return

# --- Leaving --------------------------------------------------------------------

func note_of(run: RunState) -> Dictionary:
	var out := {}
	for f in RunState.KEPT + RunState.LATER: out[f] = var_to_str(run.get(f))
	out.locked = var_to_str(run.plan.locked)
	out.dice = run.rng.state
	out.part = "%.9f" % run.part
	return out

func finish(sim: FloorSim) -> Array:
	while not sim.over and sim.t < 400.0:
		sim.step(); sim.events.clear()
	return [sim.end, sim.earned(), snappedf(sim.clock, 0.001), sim.coins, sim.paid]

func start_game() -> void:
	g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.pace.set_process(false)
	await frames(8)

## Whether to go now. Every kind of moment once, and then now and then.
func leave(kind: String) -> bool:
	if not leaves or him(): return false
	if left.get(kind, 0) > 0 and dice.randf() > 0.04: return false
	left[kind] = left.get(kind, 0) + 1
	soft = not soft
	var was := note_of(g.run)
	var phase: int = g.phase
	var look := looks() if phase == g.Phase.BUILD else {}
	var ends := []
	if phase == g.Phase.WATCH and g.sim and not g.sim.over: ends = finish(g.sim) if not soft else []
	if phase == g.Phase.WATCH and not soft and not ends.is_empty() and expect.has("ends") and ends != expect.ends: oops("watching changed how it went: %s, it should have been %s" % [ends, expect.ends])
	if soft:
		await tapkey(KEY_ESCAPE)
		if not await until(func(): return g.front.visible and g.front._mode == "pause" and g.front._drop <= 0.02, "the pause page at " + kind, 300): return false
		await click(mid(g.front._items[-1]))
		await until(func(): return g.phase == g.Phase.TITLE and g.front._mode == "title", "the title from " + kind, 300)
	else:
		g.free()
		await process_frame
		await start_game()
	tidy("title")
	if not RunState.has_saved():
		oops("no run to carry on with, left at %s (%s)" % [kind, "title" if soft else "closed"])
		return false
	await frames(10)
	if g.front._items[0].big != Story.UI.carry_on:
		oops("the title doesn't offer to carry on, left at " + kind)
		return false
	await click(mid(g.front._items[0]))
	await frames(4)
	var now := note_of(g.run)
	var fine := {"report": ["table", "his_table", "hand", "dealt", "his_hand", "dice"], "chosen": ["yours", "theirs", "table", "his_table", "pending_draw", "hand", "dealt", "his_hand", "stock", "parcels", "dice", "locks_left"]}
	if kind == "chosen" and not soft: fine.chosen = []
	for k in was: if not k in fine.get(kind, []) and str(was[k]) != str(now[k]): oops("left at %s (%s), %s was %s and came back %s" % [kind, "title" if soft else "closed", k, str(was[k]).left(200), str(now[k]).left(200)])
	if phase == g.Phase.WATCH and g.phase != g.Phase.WATCH and not kind in ["over"]: oops("left at %s and came back to %s" % [kind, g.Phase.keys()[g.phase]])
	if phase == g.Phase.BUILD and g.phase == g.Phase.BUILD and not g.panels.gen.waiting and kind == "built":
		await settle()
		compare(look, looks(), "after %d attempts" % (g.run.attempt - 1))
	await until(func(): return not g.front.visible, "the title page to go", 300)
	return true

func settle() -> void:
	g.panels.payslip.finish()
	mouse(Vector2(640, 20), false)
	await frames(260)

# --- Each page ------------------------------------------------------------------

func build() -> void:
	tidy("build")
	var r: RunState = g.run
	var gen: Control = g.panels.gen
	if him():
		await frames(30)
		await words("build")
		await shot("build")
		if how == "pad": await pad_press(mid(g.panels.play_btn), "the button that sends him in")
		else: await click(mid(g.panels.play_btn))
		await until(func(): return g.phase == g.Phase.WATCH, "him to set off", 200)
		return
	if gen.waiting and await leave("button"): return
	await until(func():
		if (gen.running or gen.waiting) and Engine.get_process_frames() % 12 == 0: mouse(Vector2(640, 366), true)
		elif Engine.get_process_frames() % 12 == 2: mouse(Vector2(640, 366), false)
		return not gen.running and not gen.waiting, "the generator", 900)
	mouse(Vector2(640, 20), false)
	r = g.run
	if await leave("numbers"): return
	# by hand: pick one up, put it down, think again, sell it, run it again
	for i in r.stock.size():
		if not gen.can_take(i) or (how == "lose" and i > 0): continue
		var free := []
		for a in 9: for s in r.plan.slots[a]: if r.placed_at(Vector2i(a, s)) < 0: free.append(Vector2i(a, s))
		if free.is_empty(): break
		var to: Vector2i = free[dice.randi() % free.size()]
		var had := r.layout.size()
		await click(gen.ticket_rect(i).get_center())
		if g.carried_stock != i:
			oops("couldn't pick up number %d" % i)
			continue
		if dice.randf() < 0.3 and await leave("in hand"): return
		var p: Vector2 = g.view.slot_point(to.x, to.y)
		if g._over_panel(p): oops("slot %s is under a panel" % to)
		await click(p)
		if r.layout.size() != had + 1:
			oops("couldn't put a %s down in room %d slot %d (at %s)" % [r.kind_of(r.stock[i].n), to.x, to.y, p])
			g._let_go()
	if how == "win":
		boss.care = 4
		boss.set_up(r)
		gen.rest()
		g._changed()
	await settle()
	await words("build")
	if OS.get_environment("FRESH") != "" and told != r.attempt: told = r.attempt; left.erase("built"); soft = true
	if r.layout.size() > 0 and await leave("built"): return
	await shot("build")
	await click(mid(g.panels.play_btn))
	await until(func(): return g.phase == g.Phase.WATCH, "him to set off", 200)

func watch() -> void:
	tidy("watch")
	var sim: FloorSim = g.sim
	expect = {}
	if not him() and not g.run.walking.is_empty():
		var s := RunState.saved()
		if s == null: oops("he's walking and it isn't written down")
		else:
			var was := Records.path
			Records.path = ""
			expect.ends = finish(s.start_attempt(s.walking.seed))
			Records.path = was
	var n: int = [1, 2, 4][dice.randi() % 3]
	if not him():
		await tapkey([KEY_1, KEY_2, KEY_2, KEY_4][n - 1] if n != 4 else KEY_4)
		if g.speed != n: oops("speed %d asked for and it's %d" % [n, g.speed])
		speeds[n] = speeds.get(n, 0) + 1
	var t := 0
	var seen := {}
	while g.phase == g.Phase.WATCH:
		t += 1
		if t > 30000:
			oops("STUCK watching")
			return
		if him(): await hands(t)
		else:
			if t % 400 == 0 and dice.randf() < 0.3:
				await tapkey([KEY_1, KEY_2, KEY_4][dice.randi() % 3])
			var kind := "walking"
			if sim.over: kind = "over"
			elif sim.scratching(): kind = "card"
			elif sim.deciding(): kind = "parcel"
			elif sim.at_gate(): kind = "paywall"
			elif sim.look_t > 0.0: kind = "fork"
			if t > 40 and not seen.has(kind):
				seen[kind] = true
				if t % 3 == 0 and kind in ["walking", "fork"] or kind in ["card", "parcel", "paywall"] and g.view: await words(kind)
				if kind in ["card", "parcel"]: await frames(20)
				if shots != "" and not left.has("s" + kind): left["s" + kind] = 1; await shot(kind)
				if await leave(kind): return
				if kind == "walking" and dice.randf() < 0.2: await hold_still()
		await process_frame
		if g.phase == g.Phase.WATCH and t % 3 == 0: sums("watch")
	if expect.has("ends"):
		var r: Dictionary = g.run.result
		var got := [sim.end, sim.earned(), snappedf(sim.clock, 0.001), sim.coins, sim.paid]
		if got != expect.ends: oops("it ended %s and it should have been %s" % [got, expect.ends])

## Escape, and nothing moves.
func hold_still() -> void:
	await tapkey(KEY_ESCAPE)
	if not await until(func(): return g.front.visible, "the pause page", 60): return
	await frames(6)
	var t: float = g.sim.t
	await frames(50)
	if g.sim.t != t: oops("he walks on while it's paused")
	await tapkey(KEY_ESCAPE)
	if not await until(func(): return not g.front.visible, "the pause page to go", 200): return
	await frames(10)
	if g.sim.t == t and not g.sim.scratching() and not g.sim.deciding(): oops("he doesn't walk on after a pause")

var forks := 0
var boxes := 0
var _moves := {"dash": [KEY_SPACE, JOY_BUTTON_A], "hustle": [KEY_Q, JOY_BUTTON_X], "strike": [KEY_E, JOY_BUTTON_Y]}
func hands(t: int) -> void:
	var s: FloorSim = g.sim
	if g.at_fork():
		await frames(dice.randi_range(1, 25))
		if not g.at_fork(): return
		if forks == 0: await shot("him_fork")
		var was: float = s.t
		await frames(20)
		await frames(20)
		if s.t - was > 0.8: oops("the building moves while you're choosing a door (%.2f)" % (s.t - was))
		var cell: int = s.cell
		var up := dice.randf() < 0.5
		var to: int = g.fork.doors()[0 if up else 1]
		if how == "pad": await tap(JOY_BUTTON_DPAD_UP if up else JOY_BUTTON_DPAD_DOWN)
		else: await tapkey([KEY_W, KEY_UP][dice.randi() % 2] if up else [KEY_S, KEY_DOWN][dice.randi() % 2])
		forks += 1
		if g.at_fork(): oops("picked a door and he's still asking")
		await until(func(): return s.over or s.cell != cell or g.at_box(), "him to go through the door he was told", 900)
		if not s.over and s.cell != cell and s.cell != to: oops("told him room %d and he went to %d" % [to, s.cell])
	elif g.at_box():
		await frames(20)
		if boxes == 0: await shot("him_parcel")
		if not g.at_box(): return
		var yes := dice.randf() < 0.6
		var had: int = s.coins
		if how == "pad": await tap(JOY_BUTTON_DPAD_UP if yes else JOY_BUTTON_DPAD_DOWN)
		else: await tapkey(KEY_W if yes else KEY_S)
		boxes += 1
		await until(func(): return s.over or not s.deciding(), "him to get over the parcel", 400)
		if yes == (s.coins == had) and not s.over: oops("said %s to a parcel and his coins went %d to %d" % ["yes" if yes else "no", had, s.coins])
	elif t % 37 == 0:
		var m: String = ["dash", "hustle", "strike"][dice.randi() % 3]
		if how == "pad": await tap(_moves[m][1])
		else: await tapkey(_moves[m][0])
	elif t % 501 == 0:
		if how == "pad":
			await tap(JOY_BUTTON_START)
			await until(func(): return g.front.visible, "the pause page", 60)
			await frames(20)
			await tap(JOY_BUTTON_START)
		else:
			await tapkey(KEY_ESCAPE); await frames(20); await tapkey(KEY_ESCAPE)
		await until(func(): return not g.front.visible, "the pause page to go", 200)

## Moves the ring to something with the controller, and presses it.
func pad_press(p: Vector2, what: String) -> void:
	for k in 40:
		if g.pad.on and g.pad._spot.grow(4).has_point(p): break
		var way: Vector2 = p - g.pad.at
		var before: Vector2 = g.pad.at
		await tap((JOY_BUTTON_DPAD_RIGHT if way.x > 0 else JOY_BUTTON_DPAD_LEFT) if absf(way.x) > absf(way.y) or k % 5 == 4 else (JOY_BUTTON_DPAD_DOWN if way.y > 0 else JOY_BUTTON_DPAD_UP))
		if g.pad.at == before: await tap((JOY_BUTTON_DPAD_DOWN if way.y > 0 else JOY_BUTTON_DPAD_UP) if absf(way.x) > absf(way.y) else (JOY_BUTTON_DPAD_RIGHT if way.x > 0 else JOY_BUTTON_DPAD_LEFT))
	if not (g.pad.on and g.pad._spot.grow(4).has_point(p)): oops("the controller can't get to %s (it's at %s, wants %s)" % [what, g.pad.at, p])
	await tap(JOY_BUTTON_A)

func report() -> void:
	await frames(30)
	tidy("report")
	await until(func(): return g.panels.next_btn.visible, "the report's button", 900)
	await frames(40)
	if g.label.visible or g.card.visible: oops("a parcel or a card is still up on the report")
	await words("report")
	if shot_n < 40: await shot("report")
	var over: bool = g.run.won() or g.run.lost()
	if not over and not g.run.result.climbed and await leave("report"): return
	if how == "pad": await pad_press(mid(g.panels.next_btn), "the report's button")
	elif how == "keys": await tapkey(KEY_SPACE)
	else: await click(mid(g.panels.next_btn))
	await until(func(): return g.phase != g.Phase.REPORT, "the report to go", 200)

func read() -> void:
	tidy("letter")
	await frames(40)
	if not left.has("sletter"): left.sletter = 1; await frames(200); await shot("letter")
	if await leave("letter"): return
	var t := 0
	while g.phase == g.Phase.LETTER and t < 60:
		t += 1
		if how == "pad": await tap(JOY_BUTTON_A)
		elif how == "keys": await tapkey(KEY_SPACE)
		else: await click(Vector2(700, 500))
		await frames(12)
	if g.phase == g.Phase.LETTER: oops("STUCK on his letter")

func sign_post() -> void:
	tidy("sign")
	await until(func(): return g.landing.ready_to_choose(), "the sign", 300)
	if not left.has("ssign"): left.ssign = 1; await shot("sign")
	if await leave("sign"): return
	var i := dice.randi() % 2
	var to: int = g.landing._arms[i].dept
	await click(mid(g.landing._arms[i]))
	await until(func(): return g.phase == g.Phase.BUILD, "him to climb the stairs", 300)
	if g.run.dept != to: oops("sent him to %d and he's in %d" % [to, g.run.dept])

func draft() -> void:
	tidy("draft")
	var p: Control = g.press
	if him():
		await until(func(): return p._open_hand, "his cards", 900)
		await shot("him_draft")
		var n: int = dice.randi() % p._his.size()
		var id: String = p._his[n].id
		var had: int = g.run.theirs.get(id, 0)
		if how == "pad": await pad_press(p.his_rect(p._his[n]).get_center(), "his card %d" % n)
		else: await click(p.his_rect(p._his[n]).get_center())
		await until(func(): return g.phase == g.Phase.BUILD, "the floor after his card", 400)
		if g.run.theirs.get(id, 0) <= had: oops("took %s and hasn't got it" % id)
		return
	if p.his_turn():
		if await leave("his turn"): return
		await until(func(): return p._took >= 1.0, "him to choose", 900)
		if not left.has("shis"): left.shis = 1; await shot("his_turn")
		await click(Vector2(30, 400)) if dice.randf() < 0.5 else await tapkey(KEY_SPACE)
	if await leave("printing"): return
	var k := 0
	while not p.ready_to_choose() and k < 3000:
		k += 1
		if k % 40 == 39 and dice.randf() < 0.5: await click(Vector2(30, 400))
		await process_frame
	if not p.ready_to_choose():
		oops("STUCK at the press")
		return
	if left.get("sdraft", 0) < 2: left.sdraft = left.get("sdraft", 0) + 1; await shot("draft")
	if await leave("your notes"): return
	# one of them goes back under the press now and then
	var levers: Array = p._again.filter(func(l): return l.visible and not l.disabled)
	if levers.size() > 0 and dice.randf() < 0.4:
		var was: int = g.run.presses
		await click(mid(levers[dice.randi() % levers.size()]))
		await until(func(): return p.ready_to_choose() or p._notes.all(func(n): return n.spoiled > 0.0), "the note to come back", 1500)
		if g.run.presses != was + 1: oops("pulled a lever and it cost nothing")
		if await leave("pressed again"): return
	var best := -1
	for i in p._notes.size():
		if p._notes[i].spoiled <= 0.0 and (best < 0 or p._rarity(p._notes[i]) > p._rarity(p._notes[best])): best = i
	if best < 0:
		oops("(all three spoiled, leaving)")
		await click(mid(p._none))
	else:
		var id: String = p._notes[best].id
		var had: int = g.run.yours.get(id, 0)
		await click(p.note_rect(best).get_center())
		await frames(3)
		if await leave("chosen"): return
		await until(func(): return g.phase != g.Phase.DRAFT, "the press to go", 300)
		if g.run.yours.get(id, 0) <= had and PowerUps.info(id).rarity != PowerUps.MERGER: oops("took %s and haven't got it" % id)
	await until(func(): return g.phase != g.Phase.DRAFT, "the press to go", 300)

func run_through() -> void:
	var first := true
	# from the title
	await until(func(): return g.front._items.size() > 1 and g.front._drop <= 0.02, "the title", 200)
	await frames(20)
	await shot("title")
	if him():
		if how == "pad":
			await tap(JOY_BUTTON_A)
			await pad_press(mid(g.front._items.filter(func(b): return b.big == Story.UI.as_him)[0]), "Play as him")
		else: await click(mid(g.front._items.filter(func(b): return b.big == Story.UI.as_him)[0]))
	else: await click(mid(g.front._fresh))
	await frames(30)
	if g.front._mode == "couriers" and g.front.visible:
		await until(func(): return g.front._board.settled(), "the board", 300)
		await frames(30)
		await shot("board")
		var who := Defs.courier(int(OS.get_environment("W")), int(OS.get_environment("A")))
		if how == "pad": await pad_press(mid(g.front._board._cards[who]), "the courier")
		else: await click(mid(g.front._board._cards[who]))
	await until(func(): return not g.front.visible, "the title page to go", 300)
	print("playing courier %d %d as %s" % [g.run.wealth, g.run.ambition, how])
	var nodes := []
	while g.phase != g.Phase.ENDING:
		match g.phase:
			g.Phase.BUILD:
				nodes.append(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
				await build()
			g.Phase.WATCH: await watch()
			g.Phase.REPORT: await report()
			g.Phase.LETTER: await read()
			g.Phase.LANDING: await sign_post()
			g.Phase.DRAFT: await draft()
			g.Phase.TITLE:
				oops("back at the title")
				break
		if bad.keys().any(func(k): return k.begins_with("STUCK")): break
	if g.phase == g.Phase.ENDING:
		tidy("ending")
		await until(func(): return g.front._t > 1.0, "the ending", 400)
		await frames(300)
		await shot("ending")
		print("ENDED %s at %d after %d attempts, floor %d | %d forks %d parcels | speeds %s | left at %s" % ["free" if g.run.lost() else "retired", g.run.age(), g.run.attempt - 1, mini(5, g.run.floor_no + 1), forks, boxes, speeds, left])
		if not him() and RunState.has_saved(): oops("a finished run is still there to carry on with")
		if him() and Records.runs != told: oops("playing as him was written down")
		# and out of it, back to the title
		var items: Array = g.front._items.filter(func(b): return b is Ticket and b.visible)
		if items.is_empty(): oops("no way off the last page")
		else:
			if how == "pad": await pad_press(mid(items[-1]), "the way off the last page")
			else: await click(mid(items[-1]))
			await frames(60)
			print("after the last page: %s, %s, retired %s, runs %d" % [g.Phase.keys()[g.phase], g.front._mode, Records.retired, Records.runs])
	Node.print_orphan_nodes()
	print("nodes at each build: %s orphans %d" % [nodes, Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)])

func _init() -> void:
	dice.seed = int(OS.get_environment("SEED"))
	seed(dice.seed)
	boss = Manager.new(dice.seed, 4)
	Records.path = "user://play_test.cfg"
	Records.scrap(Records.path)
	RunState.drop_saved()
	if shots != "":
		DirAccess.make_dir_recursive_absolute(shots)
		RenderingServer.render_loop_enabled = false
	await process_frame
	await start_game()
	if OS.get_environment("KNOWN") != "": Records.runs = 2; Records.write(); g.to_title()
	if OS.get_environment("W") + OS.get_environment("A") != "" and not him(): Records.retired = range(8); Records.runs = maxi(Records.runs, 3); Records.write(); g.to_title()
	told = Records.runs
	await run_through()
	print("DONE %s seed %s: %d kinds of trouble" % [how, OS.get_environment("SEED"), bad.size()])
	g.queue_free()
	await frames(3)
	quit()
