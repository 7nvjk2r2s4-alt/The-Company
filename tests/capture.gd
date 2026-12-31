extends SceneTree
## Plays the real scene with real mouse events and saves screenshots.
## xvfb-run godot --path . --fixed-fps 60 -s tests/capture.gd -- <out folder> <seed> <attempt> [floor] [power-ups, comma separated]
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

## Drawing is off between shots so the run is quick without a graphics card. This
## needs --fixed-fps 60, and must go if the game ever uses GPU particles.
func shot(n: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out + "/" + n + ".png")
	RenderingServer.render_loop_enabled = false

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: out = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	await process_frame
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	seed(int(a[1]) if a.size() > 1 else 3)
	game._rng.seed = int(a[1]) if a.size() > 1 else 3
	var run: RunState = game.run
	run.attempt = int(a[2]) if a.size() > 2 else 1
	run.money += (run.attempt - 1) * 90
	if a.size() > 4: for id in a[4].split(","): run.take(id)
	if a.size() > 3 and int(a[3]) > 1:
		run.floor_no = int(a[3]) - 2
		run._climb()
		game._open_floor()
	run.in_gate = 14 if run.attempt > 1 else 0
	game._to_build()
	for i in 20: await process_frame
	await shot("01_empty")
	while run.locks_left > 0:
		var doors: Array = game.view._doors.keys().filter(func(d): return run.plan.can_lock(d))
		await click(game.view.door_point(doors[0]))
		print("locked: ", run.plan.locked)
	var placed := 0
	for p in [["loan", 0, 0], ["bill", 4, 0], ["paperwork", 4, 1], ["collector", 1, 0], ["subscription", 8, 0], ["bill", 5, 0], ["paperwork", 7, 1], ["subscription", 7, 0], ["collector", 3, 2], ["bill", 7, 2], ["loan", 3, 0], ["subscription", 5, 2], ["bill", 8, 1]]:
		if run.price(p[0]) > run.money: break
		await drag(game.panels.cards[Defs.TOOL_ORDER.find(p[0])].get_global_rect().get_center(), game.view.slot_point(p[1], p[2]))
		placed += 1
		if run.placed_at(Vector2i(p[1], p[2])) < 0: print("not placed: ", p)
	print("placed ", run.layout.size(), " of ", placed)
	mouse(Vector2(40, 160)); await process_frame
	await shot("02_built")
	await click(game.panels.play_btn.get_global_rect().get_center())
	print("watching: ", game.phase == game.Phase.WATCH)
	var n := 3
	var next := 3.0
	var slammed := false
	var gate := false
	var forked := false
	var guard := 0
	while game.phase == game.Phase.WATCH and guard < 9000:
		guard += 1
		await process_frame
		if game.phase != game.Phase.WATCH: break
		if game.sim.t > next and n < 14:
			next += 7.0; await shot("%02d_t%02d" % [n, int(game.sim.t)]); n += 1
		if not forked and game.sim.looking() and game.sim.look_t > 0.6: forked = true; await shot("19_fork")
		if not slammed and game.view._props.values().any(func(q): return q.slam_t > 0.04 and q.slam_t < 0.2):
			slammed = true; await shot("20_slam")
		if not gate and game.sim.paid > game.sim.paid_before + 8: gate = true; await shot("21_gate")
	print("escaped=", game.sim.escaped, " coins=", game.sim.coins, " paid=", game.sim.paid, " t=", game.sim.t, " earned=", game.sim.earned(), " money=", run.money)
	for i in 30: await process_frame
	await shot("31_report")
	await click(game.panels.next_btn.get_global_rect().get_center())
	if game.phase == game.Phase.DRAFT:
		while not game.draft._yours[0].time > game.draft._yours[0].start_at + 0.3: await process_frame
		await shot("40_spin")
		while not game.draft.ready_to_choose(): await process_frame
		await shot("41_choose")
		await click(game.draft._yours[1].get_global_rect().get_center())
		for i in 60: await process_frame
		print("yours=", run.yours, " theirs=", run.theirs, " building=", game.phase == game.Phase.BUILD)
		mouse(Vector2(44, 290))
	for i in 40: await process_frame
	await shot("50_next")
	quit()
