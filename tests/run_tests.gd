extends SceneTree
## Rule and control checks: godot --headless --path . -s tests/run_tests.gd
var failed := 0
var ran := 0

func check(ok: bool, what: String) -> void:
	ran += 1
	if not ok:
		failed += 1
		print("FAILED: ", what)

func at(kind: String, r: int, s: int) -> Dictionary: return {"kind": kind, "room": r, "slot": s}

func total(layout: Array, moves: Array, field: String, runs := 25) -> float:
	var sum := 0.0
	for i in runs:
		var sim := FloorSim.new()
		sim.setup(layout, moves, 200, 100 + i)
		sim.run_to_end()
		sum += sim.get(field)
	return sum

func rules() -> void:
	var sim := FloorSim.new()
	sim.setup([], Defs.MOVE_ORDER, 84, 1); sim.run_to_end()
	check(sim.over and sim.escaped and sim.paid == Defs.TOLL, "an empty floor lets them pay the toll and leave")

	var rng := RandomNumberGenerator.new(); rng.seed = 5
	for i in 60:
		var lay := []
		for k in rng.randi_range(1, 10): lay.append(at(Defs.TOOL_ORDER[rng.randi_range(0, 4)], k / 2, k % 2))
		var a := FloorSim.new(); a.setup(lay, Defs.MOVE_ORDER, 100, i); a.run_to_end()
		var b := FloorSim.new(); b.setup(lay, Defs.MOVE_ORDER, 100, i); b.run_to_end()
		var taken := 0
		for t in a.tools: taken += t.taken
		check(a.over, "every attempt ends")
		check(a.coins >= 0 and 100 + a.hustled + a.hustle_lost == a.coins + a.paid + taken, "no coin appears or vanishes (run %d)" % i)
		check(a.escaped == (a.paid >= Defs.TOLL), "they leave only by paying the full toll")
		check(a.t == b.t and a.coins == b.coins, "the same seed plays out the same way")

	# Each move is beaten by the tool the game says beats it.
	var bill := [at("bill", 1, 0), at("bill", 3, 0)]
	check(total(bill + [at("paperwork", 1, 1), at("paperwork", 3, 1)], ["dash"], "dodged") < total(bill, ["dash"], "dodged") * 0.5, "Paperwork stops a Dash")
	var small := [at("subscription", 1, 0), at("subscription", 2, 0), at("collector", 1, 1)]
	check(total(small, ["insurance"], "insured_coins") > 100, "Insurance covers small charges")
	check(total(small + [at("bill", 2, 1)], ["insurance"], "insurance_broken") > 0, "a Surprise Bill breaks Insurance")
	check(total([at("loan", 0, 0)], ["hustle"], "hustled") > 100, "a Side Hustle earns coins")
	check(total([at("loan", 0, 0), at("subscription", 0, 1), at("subscription", 1, 0)], ["hustle"], "hustles_stopped") > 10, "a Subscription stops a Side Hustle")
	var fixed := [at("subscription", 1, 0), at("subscription", 3, 0)]
	check(total(fixed + [at("collector", 1, 1), at("collector", 3, 1)], ["strike"], "strike_seconds") < total(fixed, ["strike"], "strike_seconds") * 0.4, "a Debt Collector breaks a Strike")
	check(total([at("loan", 0, 0), at("bill", 2, 0)], [], "coins") < total([at("bill", 2, 0), at("loan", 4, 0)], [], "coins"), "Debt makes later charges bigger, so Loan Offer works best early")

func click(p: Vector2, down: bool, button := MOUSE_BUTTON_LEFT) -> void:
	var m := InputEventMouseMotion.new(); m.position = p; m.global_position = p
	Input.parse_input_event(m)
	var e := InputEventMouseButton.new()
	e.button_index = button; e.pressed = down; e.position = p; e.global_position = p
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func controls() -> void:
	root.size = Vector2i(1280, 720)
	var g: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	for i in 3: await process_frame
	var card := func(i: int) -> Vector2: return Vector2(114 + i * 156, 600)
	var slot := func(r: int, s: int) -> Vector2: return Vector2(Defs.slot_x(r, s), 300)
	click(card.call(0), true); await process_frame
	click(slot.call(0, 0), false); await process_frame
	check(g.layout.size() == 1 and g.layout[0].kind == "subscription", "dragging a card places it")
	check(g.stock_left("subscription") == 0, "a placed tool leaves the tray")
	click(card.call(0), true); await process_frame
	click(slot.call(1, 0), false); await process_frame
	check(g.layout.size() == 1, "an empty card can't be placed")
	click(card.call(1), true); click(card.call(1), false); await process_frame
	check(g.view.ghost == "bill", "clicking a card picks it up")
	click(slot.call(2, 1), true); click(slot.call(2, 1), false); await process_frame
	check(g.layout.size() == 2 and g.view.ghost == "", "a second click places it")
	click(slot.call(2, 1), true); await process_frame
	click(slot.call(0, 0), false); await process_frame
	check(g.layout.size() == 1 and g.layout[0].kind == "bill" and g.stock_left("subscription") == 1, "dropping on a full slot swaps the old tool back to the tray")
	click(slot.call(0, 0), true, MOUSE_BUTTON_RIGHT); await process_frame
	check(g.layout.is_empty(), "right-click removes a tool")
	click(Vector2(1030, 676), true); click(Vector2(1030, 676), false); await process_frame
	check(g.phase == g.Phase.WATCH, "Press play starts the attempt")
	g._set_speed(4)
	for i in 6000:
		await process_frame
		if g.phase == g.Phase.REPORT: break
	check(g.phase == g.Phase.REPORT and g.escaped == 1, "an empty floor ends in an escape and a report")
	check(g.attempt == 1, "after an escape you replay the same attempt")
	g._next(); await process_frame
	check(g.phase == g.Phase.BUILD, "you can rebuild")
	for r in 5: g.layout.append(at("collector", r, 0)); g.layout.append(at("bill", r, 1))
	g.press_play(); g._set_speed(4)
	for i in 6000:
		await process_frame
		if g.phase == g.Phase.REPORT: break
	check(g.caught == 1 and g.panels.choices.size() == 3, "a capture offers three tools")
	var before: int = 0
	for k in g.stock: before += g.stock[k]
	g._choose(g.panels.choices[0].kind); await process_frame
	var after: int = 0
	for k in g.stock: after += g.stock[k]
	check(after == before + 1 and g.attempt == 2 and g.moves.size() == 2, "choosing one starts a harder attempt")

func _init() -> void:
	await process_frame
	rules()
	await controls()
	print("%d checks, %d failed" % [ran, failed])
	quit(1 if failed else 0)
