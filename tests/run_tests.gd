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

func forks() -> void:
	var plan := FloorPlan.block()
	var bait := [at("bill", 1, 0), at("collector", 1, 1), at("bill", 2, 0), at("loan", 4, 0)]
	var odds := plan.room_odds(bait)
	check(is_equal_approx(odds[0], 1.0) and is_equal_approx(odds[8], 1.0), "everyone passes the first and last rooms")
	for rank in [[1, 3], [2, 4, 6], [5, 7]]:
		var sum := 0.0
		for cell in rank: sum += odds[cell]
		check(is_equal_approx(sum, 1.0), "the odds across %s add up to 100%%" % [rank])
	check(odds[1] < 0.5 and odds[3] > 0.5, "traps in one room push them toward the other")
	var seen := []
	for i in 9: seen.append(0)
	var n := 400
	for i in n:
		var sim := FloorSim.new()
		sim.setup(bait, [], 400, i, plan)
		sim.run_to_end()
		check(sim.path.size() == Defs.ROOMS and sim.path[0] == 0 and sim.path[4] == 8 and sim.escaped, "every route is five rooms, start to gate (run %d)" % i)
		for cell in sim.path: seen[cell] += 1
		for t in sim.tools:
			if t.kind != "collector" and not sim.path.has(t.room): check(t.taken == 0, "a trap in a room they skipped takes nothing")
	for cell in 9: check(absf(seen[cell] / float(n) - odds[cell]) < 0.08, "room %d is entered about as often as the screen says (%d%% against %d%%)" % [cell, seen[cell] * 100 / n, roundi(odds[cell] * 100)])

func click(p: Vector2, down: bool, button := MOUSE_BUTTON_LEFT) -> void:
	p = root.get_final_transform() * p      # game position to window position
	var m := InputEventMouseMotion.new(); m.position = p; m.global_position = p
	Input.parse_input_event(m)
	var e := InputEventMouseButton.new()
	e.button_index = button; e.pressed = down; e.position = p; e.global_position = p
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func controls(overhead: bool) -> void:
	var tag := " (overhead)" if overhead else " (side view)"
	root.size = Vector2i(2560, 1440) if overhead else Vector2i(1280, 720)      # one of them at Mac density
	var g: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	for i in 3: await process_frame
	if not overhead: g.switch_view()
	for i in 2: await process_frame
	check(g.overhead == overhead, "V changes the view" + tag)
	# Fill every slot by dragging, the way a player would.
	for r in g.plan.slots.size():
		for s in g.plan.slots[r]:
			g.stock.bill = 20
			click(g.panels.cards[1].get_global_rect().get_center(), true); await process_frame
			click(g.view.slot_point(r, s), false); await process_frame
			check(g.placed_at(Vector2i(r, s)) >= 0, "a tool can be dragged into room %d, slot %d" % [r, s] + tag)
	g.layout.clear()
	for k in Defs.TOOL_ORDER: g.stock[k] = 1
	var card := func(i: int) -> Vector2: return g.panels.cards[i].get_global_rect().get_center()
	var slot := func(r: int, s: int) -> Vector2: return g.view.slot_point(r, s)
	for r in g.plan.slots.size():
		for s in g.plan.slots[r]: check(g.view.slot_at(slot.call(r, s)) == Vector2i(r, s), "pointing at a slot finds it" + tag)
	click(card.call(0), true); await process_frame
	click(slot.call(0, 0), false); await process_frame
	check(g.layout.size() == 1 and g.layout[0].kind == "subscription", "dragging a card places it" + tag)
	check(g.stock_left("subscription") == 0, "a placed tool leaves the tray" + tag)
	click(card.call(0), true); await process_frame
	click(slot.call(1, 0), false); await process_frame
	check(g.layout.size() == 1, "an empty card can't be placed" + tag)
	click(card.call(1), true); click(card.call(1), false); await process_frame
	check(g.view.ghost == "bill", "clicking a card picks it up" + tag)
	click(slot.call(2, 1), true); click(slot.call(2, 1), false); await process_frame
	check(g.layout.size() == 2 and g.view.ghost == "", "a second click places it" + tag)
	click(slot.call(2, 1), true); await process_frame
	click(slot.call(0, 0), false); await process_frame
	check(g.layout.size() == 1 and g.layout[0].kind == "bill" and g.stock_left("subscription") == 1, "dropping on a full slot swaps the old tool back to the tray" + tag)
	click(slot.call(0, 0), true, MOUSE_BUTTON_RIGHT); await process_frame
	check(g.layout.is_empty(), "right-click removes a tool" + tag)
	var play: Vector2 = g.panels.play_btn.get_global_rect().get_center()
	click(play, true); click(play, false); await process_frame
	check(g.phase == g.Phase.WATCH, "Press play starts the attempt" + tag)
	g._set_speed(4)
	for i in 6000:
		await process_frame
		if g.phase == g.Phase.REPORT: break
	check(g.phase == g.Phase.REPORT and g.escaped == 1, "an empty floor ends in an escape and a report" + tag)
	check(g.attempt == 1, "after an escape you replay the same attempt" + tag)
	g._next(); await process_frame
	check(g.phase == g.Phase.BUILD, "you can rebuild" + tag)
	for r in g.plan.slots.size():
		g.layout.append(at("collector", r, 0))
		if g.plan.slots[r] > 1: g.layout.append(at("bill", r, 1))
	g.press_play(); g._set_speed(4)
	for i in 6000:
		await process_frame
		if g.phase == g.Phase.REPORT: break
	check(g.caught == 1 and g.panels.choices.size() == 3, "a capture offers three tools" + tag)
	var before: int = 0
	for k in g.stock: before += g.stock[k]
	g._choose(g.panels.choices[0].kind); await process_frame
	var after: int = 0
	for k in g.stock: after += g.stock[k]
	check(after == before + 1 and g.attempt == 2 and g.moves.size() == 2, "choosing one starts a harder attempt" + tag)
	g.switch_view(); await process_frame
	check(g.attempt == 1 and g.layout.is_empty(), "the other view keeps its own attempts" + tag)
	g.switch_view(); await process_frame
	check(g.attempt == 2 and not g.layout.is_empty(), "coming back finds your floor as you left it" + tag)
	g.queue_free()
	for i in 3: await process_frame

func _init() -> void:
	await process_frame
	rules()
	forks()
	await controls(true)
	await controls(false)
	print("%d checks, %d failed" % [ran, failed])
	quit(1 if failed else 0)
