extends SceneTree
## Plays the real scene with real mouse events and saves screenshots.
## xvfb-run godot --path . --fixed-fps 60 -s tests/capture.gd -- <out folder> <seed> <attempt> [floor] [power-ups, comma separated] [age]
## Power-ups can be "-" for none.
var out := "/tmp/shots"
var game: Node

func mouse(p: Vector2, pressed: Variant = null) -> void:
	p = root.get_final_transform() * p      # game position to window position
	var e: InputEventMouse
	if pressed == null: e = InputEventMouseMotion.new()
	else:
		e = InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = pressed
	e.position = p
	e.global_position = p
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func click(p: Vector2) -> void:
	mouse(p); await process_frame
	mouse(p, true); await process_frame
	mouse(p, false); await process_frame

func drag(from: Vector2, to: Vector2) -> void:
	mouse(from); await process_frame
	mouse(from, true); await process_frame
	mouse(to); await process_frame
	mouse(to, false); await process_frame

func frames(n: int) -> void: for i in n: await process_frame

## Drawing is off between shots so the run is quick without a graphics card. This
## needs --fixed-fps 60, and must go if the game ever uses GPU particles.
func shot(n: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out + "/" + n + ".png")
	RenderingServer.render_loop_enabled = false

func center(c: Control) -> Vector2: return c.get_global_rect().get_center()

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: out = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	Records.path = ""
	await process_frame
	seed(int(a[1]) if a.size() > 1 else 3)
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await frames(30)
	await shot("00_title")
	game._rng.seed = int(a[1]) if a.size() > 1 else 3
	await click(center(game.front._items[0]))
	await frames(40)
	var run: RunState = game.run
	run.rng.seed = int(a[1]) if a.size() > 1 else 3
	run.attempt = int(a[2]) if a.size() > 2 else 1
	run.years = (int(a[5]) - Defs.START_AGE) if a.size() > 5 else (run.attempt - 1) * 4
	run.raises = run.attempt - 1
	run.raised = run.raises > 0
	run.money += 300 + (run.attempt - 1) * 200
	if a.size() > 4 and a[4] != "-": for id in a[4].split(","): run.take(id)
	if a.size() > 3 and int(a[3]) > 1:
		run.floor_no = int(a[3]) - 2
		run._climb()
	game._open_floor()
	run.in_gate = 14 if run.attempt > 1 else 0
	game.panels.portrait.jump(run.age())
	game._to_build()
	game.panels.gen.wait()
	await frames(50)
	await shot("01_payslip")
	while game.panels.gen._at > 0.0: await frames(5)
	await frames(30)
	await shot("01_button")
	game.panels.gen.push()
	await frames(150)
	await shot("01_numbers")
	while game.panels.gen.running: await click(Vector2(640, 366))
	run.reruns = 0
	await frames(20)
	while run.locks_left > 0:
		var doors: Array = game.view.building.doors.keys().filter(func(d): return run.plan.can_lock(d))
		await click(game.view.door_point(doors[0]))
		print("locked: ", run.plan.locked)
	await shot("01_empty")
	var placed := 0
	for p in [["loan", 0, 0], ["bill", 4, 0], ["paperwork", 4, 1], ["collector", 1, 0], ["subscription", 8, 0], ["bill", 5, 0], ["paperwork", 7, 1], ["subscription", 7, 0], ["collector", 3, 2], ["bill", 7, 2], ["loan", 3, 0], ["subscription", 5, 2], ["bill", 8, 1]]:
		if run.price(p[0]) > run.money: break
		run.stock[placed % 4] = {"n": Defs.TOOL_ORDER.find(p[0]) + 101 + 10 * placed + [0, 650, 0, 0, 840, 0][placed % 6], "sold": false}      # one of each as we need it, some of them rare
		await drag(game.panels.gen.ticket_rect(placed % 4).get_center(), game.view.slot_point(p[1], p[2]))
		placed += 1
		if run.placed_at(Vector2i(p[1], p[2])) < 0: print("not placed: ", p)
	print("placed ", run.layout.size(), " of ", placed)
	mouse(center(game.panels.play_btn))
	await frames(60)
	OS.delay_msec(4000)                      # the practice runs are on their own thread
	await frames(120)
	await shot("02_built")
	await click(center(game.panels.play_btn))
	print("watching: ", game.phase == game.Phase.WATCH)
	var n := 3
	var next := 3.0
	var slammed := false
	var gate := false
	var old := false
	var forked := false
	var guard := 0
	while game.phase == game.Phase.WATCH and guard < 9000:
		guard += 1
		await process_frame
		if game.phase != game.Phase.WATCH: break
		if game.sim.t > next and n < 9:
			next += 8.0; await shot("%02d_t%02d" % [n, int(game.sim.t)]); n += 1
		if not forked and game.sim.looking() and game.sim.look_t > 0.6: forked = true; await shot("19_fork")
		if not slammed and game.view._props.values().any(func(q): return q.slam_t > 0.04 and q.slam_t < 0.2):
			slammed = true; await shot("20_slam")
		if not gate and game.sim.paid > game.sim.paid_before + 8: gate = true; await shot("21_gate")
		if not old and game.sim.end == "old" and game._after > 2.6: old = true; await shot("22_old")
	print("end=", game.sim.end, " coins=", game.sim.coins, " paid=", game.sim.paid, " t=", game.sim.t, " earned=", game.sim.earned(), " money=", run.money, " years=", run.result.years)
	await frames(50)
	await shot("31_report")
	var had_letter: bool = not run.result.letter.is_empty()
	await click(center(game.panels.next_btn))
	if game.phase == game.Phase.ENDING:
		await frames(260)
		await shot("33_ending")
	if had_letter:
		await frames(420)
		await shot("32_letter")
		await click(Vector2(900, 400)); await frames(40)
		await click(Vector2(900, 400)); await frames(40)
	if game.phase == game.Phase.DRAFT:
		await frames(70)
		await shot("39_his_three")
		while not game.press._on.visible: await process_frame
		await frames(10)
		await shot("40_his")
		game.press.go_on()
		while game.press._notes[0].strikes < 1: await process_frame
		await frames(30)
		await shot("41_press")
		while not game.press.ready_to_choose(): await process_frame
		await frames(20)
		await shot("42_choose")
		await click(game.press.note_rect(1).get_center())
		await frames(60)
		print("yours=", run.yours, " theirs=", run.theirs, " building=", game.phase == game.Phase.BUILD)
	await frames(60)
	await shot("50_next")
	quit()
