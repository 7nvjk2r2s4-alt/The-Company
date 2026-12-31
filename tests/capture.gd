extends SceneTree
## Plays the real scene with real mouse events and saves screenshots.
## xvfb-run godot --path . --fixed-fps 60 -s tests/capture.gd -- <out folder> <seed> <attempt> [side]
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

func card(kind: String) -> Vector2: return game.panels.cards[Defs.TOOL_ORDER.find(kind)].get_global_rect().get_center()
func slot(r: int, s: int) -> Vector2: return game.view.slot_point(r, s)

func slam_shows() -> bool:
	if game.overhead: return game.view._props.values().any(func(q): return q.slam_t > 0.04 and q.slam_t < 0.2)
	return game.view._slam.values().any(func(q): return q.t > 0.04 and q.t < 0.2)

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: out = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	await process_frame
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	if a.size() > 3 and a[3] == "side": game.switch_view()
	game._rng.seed = int(a[1]) if a.size() > 1 else 3
	var att := int(a[2]) if a.size() > 2 else 1
	if att > 1:
		game.attempt = att
		game.moves = Defs.moves_for(att, game._rng)
		for i in att - 1: game.stock[Defs.TOOL_ORDER[i % 5]] += 1
		game._to_build()
	for i in 20: await process_frame
	await shot("01_empty")
	var plan := [["loan", 0, 0], ["paperwork", 2, 0], ["bill", 2, 1], ["collector", 3, 0], ["subscription", 4, 1], ["loan", 1, 0], ["paperwork", 4, 0], ["bill", 3, 1], ["collector", 1, 1]]
	if game.overhead: plan = [["loan", 0, 0], ["bill", 4, 0], ["paperwork", 4, 1], ["collector", 1, 0], ["subscription", 8, 0], ["loan", 3, 0], ["bill", 5, 0], ["paperwork", 5, 1], ["collector", 7, 0], ["subscription", 7, 1]]
	var placed := 0
	for p in plan:
		if game.stock_left(p[0]) <= 0: continue
		await drag(card(p[0]), slot(p[1], p[2]))
		placed += 1
		if game.placed_at(Vector2i(p[1], p[2])) < 0: print("not placed: ", p)
	print("placed ", game.layout.size(), " of ", placed)
	mouse(Vector2(640, 480)); await process_frame
	await shot("02_built")
	mouse(Vector2(1000, 676)); await process_frame
	mouse(Vector2(1000, 676), true); await process_frame
	mouse(Vector2(1000, 676), false); await process_frame
	print("watching: ", game.phase == game.Phase.WATCH)
	var n := 3
	var next := 2.0
	var slammed := false
	var gate := false
	var forked := false
	var guard := 0
	while game.phase == game.Phase.WATCH and guard < 9000:
		guard += 1
		await process_frame
		if game.phase != game.Phase.WATCH: break
		if game.sim.t > next and n < 14:
			next += 5.0; await shot("%02d_t%02d" % [n, int(game.sim.t)]); n += 1
		if not forked and game.overhead and game.sim.looking() and game.sim.look_t > 0.7: forked = true; await shot("19_fork")
		if not slammed and slam_shows():
			slammed = true; await shot("20_slam")
		if not gate and game.sim.paid > 14: gate = true; await shot("21_gate")
	await shot("30_end")
	print("escaped=", game.sim.escaped, " coins=", game.sim.coins, " paid=", game.sim.paid, " t=", game.sim.t, " phase=", game.phase)
	for i in 30: await process_frame
	await shot("31_report")
	quit()
