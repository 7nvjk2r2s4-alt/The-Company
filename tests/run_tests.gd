extends SceneTree
## Rule and control checks: godot --headless --path . --fixed-fps 60 -s tests/run_tests.gd
var failed := 0
var ran := 0

func check(ok: bool, what: String) -> void:
	ran += 1
	if not ok:
		failed += 1
		print("FAILED: ", what)

func at(kind: String, r: int, s: int) -> Dictionary: return {"kind": kind, "room": r, "slot": s}

func play(layout: Array, coins: int, sd: int, yours := {}, theirs := {}, shut := []) -> FloorSim:
	var sim := FloorSim.new()
	sim.setup(layout, coins, sd, FloorPlan.new(shut), yours, theirs)
	sim.run_to_end()
	return sim

func total(field: String, layout: Array, yours := {}, theirs := {}, coins := 400, runs := 24) -> float:
	var sum := 0.0
	for i in runs:
		var sim := play(layout, coins, 100 + i, yours, theirs, FORCED)
		sum += sim.call(field) if sim.has_method(field) else sim.get(field)
	return sum

## Shut doors that leave one route: rooms 0, 1, 4, 7, 8.
const FORCED := [Vector2i(0, 3), Vector2i(1, 2), Vector2i(4, 5)]

func rules() -> void:
	var sim := play([], 84, 1)
	check(sim.over and sim.escaped and sim.paid == sim.toll, "an empty floor lets them fill the gate")
	sim = play([], 20, 1)
	check(sim.over and not sim.escaped and sim.paid == 20 and sim.at_gate_when_over, "too few coins ends the attempt at the gate")

	var rng := RandomNumberGenerator.new(); rng.seed = 5
	var plan := FloorPlan.new()
	for i in 90:
		var lay := []
		for r in 9: for s in plan.slots[r]: if rng.randf() < 0.5: lay.append(at(Defs.TOOL_ORDER[rng.randi_range(0, 4)], r, s))
		var yours := {}; var theirs := {}
		for k in i % 9:
			var a := PowerUps.deal(PowerUps.YOURS, yours, rng)[0]; yours[a] = yours.get(a, 0) + 1
			var b := PowerUps.deal(PowerUps.THEIRS, theirs, rng)[0]; theirs[b] = theirs.get(b, 0) + 1
		var x := play(lay, 100, i, yours, theirs)
		var y := play(lay, 100, i, yours, theirs)
		var taken := x.fee_taken
		for t in x.tools: taken += t.taken
		check(x.over, "every attempt ends (run %d)" % i)
		check(x.path.size() <= 5 and x.path[0] == 0, "they walk one route (run %d)" % i)
		if not theirs.has("loophole") and not yours.has("terms"):
			check(x.coins >= 0 and 100 + x.hustled + x.hustle_lost + x.found == x.coins + x.paid + taken, "no coin appears or vanishes (run %d)" % i)
		check(x.t == y.t and x.coins == y.coins and x.paid == y.paid, "the same seed plays out the same way (run %d)" % i)

	# Each move is beaten by the tool the game says beats it.
	var bill := [at("bill", 1, 0), at("bill", 7, 0)]
	var ins := {"insurance": 1}; var hus := {"hustle": 1}; var stk := {"strike": 1}
	check(total("dodged", bill + [at("paperwork", 1, 1), at("paperwork", 7, 1)]) < total("dodged", bill) * 0.5, "Paperwork stops a Dash")
	var small := [at("subscription", 1, 0), at("subscription", 4, 0), at("collector", 1, 1)]
	check(total("insured_coins", small, {}, ins) > 100, "Insurance covers small charges")
	check(total("insurance_broken", small + [at("bill", 4, 1)], {}, ins) > 0, "a Surprise Bill breaks Insurance")
	check(total("hustled", [at("loan", 0, 0)], {}, hus) > 100, "a Side Hustle earns coins")
	check(total("hustles_stopped", [at("loan", 0, 0), at("subscription", 0, 1), at("subscription", 1, 0)], {}, hus) > 10, "a Subscription stops a Side Hustle")
	var fixed := [at("subscription", 1, 0), at("subscription", 7, 0)]
	check(total("strike_seconds", fixed + [at("collector", 1, 1), at("collector", 7, 1)], {}, stk) < total("strike_seconds", fixed, {}, stk) * 0.4, "a Debt Collector breaks a Strike")
	check(total("earned", [at("loan", 0, 0), at("bill", 4, 0)]) > total("earned", [at("bill", 4, 0), at("loan", 8, 0)]), "Debt makes later charges bigger, so Loan Offer works best early")

## Every power-up has to change something in the direction its card promises.
func power_ups() -> void:
	var sub := [at("subscription", 1, 0), at("subscription", 7, 0)]
	var bill := [at("bill", 1, 0), at("bill", 7, 0)]
	var paper := [at("paperwork", 1, 0), at("paperwork", 7, 0)]
	var debt := [at("loan", 0, 0), at("subscription", 1, 0), at("subscription", 7, 0)]
	var mix := [at("bill", 1, 0), at("subscription", 1, 1), at("collector", 1, 2)]
	var catcher := [at("collector", 0, 0)]
	var bills := []
	for r in [0, 1, 4, 7, 8]: for i in 2: bills.append(at("bill", r, i))
	# id -> [field, layout, 1 if it should go up or -1 if down, power-ups it needs beside it]
	var cases := {
		"rate_hike": ["earned", sub, 1], "late_fees": ["earned", bill, 1], "compound": ["earned", debt, 1], "overtime": ["earned", catcher, 1],
		"doors": ["t", [], 1], "red_tape": ["t", paper, 1], "filing": ["earned", paper, 1], "bundle": ["earned", mix, 1], "renew": ["earned", sub, 1],
		"cross_sell": ["earned", mix, 1], "monopoly": ["earned", sub, 1], "double_bill": ["earned", bill, 1], "cover": ["earned", [], 1],
		"everything": ["earned", paper, 1], "time": ["earned", [], 1], "skim": ["earned", sub, 1],
		"shoes": ["t", [], -1], "crowbar": ["t", [], -1], "master_key": ["t", [], -1], "haggle": ["earned", bill, -1], "credit": ["earned", debt, -1],
		"branch": ["earned", [at("subscription", 3, 0), at("bill", 5, 0)], 1], "global": ["earned", [at("subscription", 6, 0), at("collector", 2, 0)], 1],
		"reflexes": ["dodged", bills, 1], "limit": ["earned", sub, -1], "reader": ["t", paper, -1], "cash_back": ["found", sub, 1], "adrenaline": ["found", bill, 1],
		"insurance": ["earned", sub, -1], "hustle": ["hustled", debt, 1], "strike": ["earned", sub, -1], "walkout": ["earned", mix, -1, {"strike": 1}],
	}
	for id in cases:
		var c: Array = cases[id]
		var base: Dictionary = c[3] if c.size() > 3 else {}
		var before := total(c[0], c[1], {}, base)
		var ups := base.duplicate()
		var most: int = PowerUps.info(id).max
		for copies in ([1] if most == 1 else [1, most]):
			ups[id] = copies
			var after := total(c[0], c[1], ups if PowerUps.YOURS.has(id) else {}, ups if PowerUps.THEIRS.has(id) else {})
			check((after - before) * c[2] > 0.0, "%s x%d moves %s the right way (%.0f to %.0f)" % [id, copies, c[0], before, after])
			before = after
	# The ones that need their own situation.
	check(total("earned", sub, {"rock_bottom": 1}, {}, 20, 1) >= 0 and play(sub, 20, 3, {"rock_bottom": 1}, {}, FORCED).t < play(sub, 20, 3, {}, {}, FORCED).t, "Rock Bottom ends poor attempts sooner")
	check(play(sub, 12, 3, {}, {"fund": 1}, FORCED).found == 15, "the Emergency Fund pays out once")
	check(play([], 84, 3, {"terms": 1}).asked_again and not play([], 84, 3, {"terms": 1}).escaped, "Terms Have Changed empties a full gate")
	check(play([], 30, 3, {}, {"loophole": 1}).escaped, "a Loophole counts every coin twice")
	var lay := [at("bill", 1, 0), at("collector", 1, 1), at("loan", 3, 0)]
	check(FloorPlan.new().exit_odds(lay, 0, 1.0) == [0.0, 1.0], "a Bargain Hunter always takes the cheaper door")
	for i in 20: check(play(lay, 90, i, {}, {"smarts": 1}).path[1] == 3, "a Bargain Hunter took the cheaper door")
	var covered := ["rock_bottom", "fund", "terms", "loophole", "smarts", "bulk", "toll", "service", "lock", "raise", "autopay"]
	for id in PowerUps.YOURS.keys() + PowerUps.THEIRS.keys(): check(cases.has(id) or covered.has(id), "%s has a check" % id)

	# Rarity: a legendary has to stay rare, and hands never repeat or break a rule.
	var rng := RandomNumberGenerator.new(); rng.seed = 11
	var seen := [0, 0, 0, 0]
	for i in 6000:
		var hand := PowerUps.deal(PowerUps.THEIRS if i % 2 else PowerUps.YOURS, {}, rng)
		check(hand.size() == 3 and hand[0] != hand[1] and hand[1] != hand[2] and hand[0] != hand[2], "a hand is three different power-ups")
		check(not hand.has("walkout"), "Walkout waits for Strike")
		for id in hand: seen[PowerUps.info(id).rarity] += 1
	for i in 4: check(absf(seen[i] / 18000.0 - PowerUps.RARITY[i].odds) < 0.012, "%s turns up %.1f%% of the time" % [PowerUps.RARITY[i].name, seen[i] / 180.0])
	var full := {}
	for id in PowerUps.YOURS: full[id] = PowerUps.YOURS[id].max
	check(PowerUps.deal(PowerUps.YOURS, full, rng).is_empty(), "nothing is dealt past its limit")

func forks() -> void:
	var plan := FloorPlan.new()
	var bait := [at("bill", 1, 0), at("collector", 1, 1), at("bill", 2, 0), at("loan", 4, 0)]
	for shut in [[], [Vector2i(4, 5)], [Vector2i(1, 4), Vector2i(3, 4)]]:
		plan = FloorPlan.new(shut)
		var odds := plan.room_odds(bait)
		check(is_equal_approx(odds[0], 1.0) and is_equal_approx(odds[8], 1.0), "everyone passes the first and last rooms")
		for rank in [[1, 3], [2, 4, 6], [5, 7]]:
			var sum := 0.0
			for cell in rank: sum += odds[cell]
			check(is_equal_approx(sum, 1.0), "the odds across %s add up to 100%%" % [rank])
		var seen := []
		for i in 9: seen.append(0)
		var n := 300
		for i in n:
			var sim := play(bait, 400, i, {}, {}, shut)
			check(sim.path.size() == Defs.ROOMS and sim.path[4] == 8 and sim.escaped, "every route is five rooms, start to gate (run %d)" % i)
			for k in 4: check(not shut.has(Vector2i(sim.path[k], sim.path[k + 1])), "nobody walks through a locked door")
			for cell in sim.path: seen[cell] += 1
		for cell in 9: check(absf(seen[cell] / float(n) - odds[cell]) < 0.09, "room %d is entered about as often as the screen says (%d%% against %d%%)" % [cell, seen[cell] * 100 / n, roundi(odds[cell] * 100)])
	plan = FloorPlan.new()
	plan.locked.append(Vector2i(0, 1))
	check(not plan.can_lock(Vector2i(0, 3)) and not plan.can_lock(Vector2i(2, 5)) and plan.can_lock(Vector2i(3, 4)), "a lock never leaves a room with no way on")
	for f in Defs.FLOORS:
		for cell in 8: check(FloorPlan.new(f.shut).ways(cell).size() > 0, "%s has a way through" % f.name)

func whole_run() -> void:
	var run := RunState.new()
	var purse := run.money
	var rng := RandomNumberGenerator.new(); rng.seed = 3
	for i in 200:      # buy and sell at random; it must never make or lose money
		if run.layout.size() > 0 and rng.randf() < 0.45: run.sell(rng.randi_range(0, run.layout.size() - 1))
		else: run.buy(Defs.TOOL_ORDER[rng.randi_range(0, 4)], Vector2i(rng.randi_range(0, 8), rng.randi_range(0, 1)))
		check(run.money >= 0, "you can't spend what you don't have")
	while run.layout.size() > 0: run.sell(0)
	check(run.money == purse, "selling everything returns every coin")
	run.take("bulk")
	check(run.price("bill") < Defs.price("bill", 0, {}), "Bulk Discount lowers prices")
	run = RunState.new()
	var sim := run.start_attempt(1); sim.coins = 20; sim.run_to_end(); run.finish_attempt(sim)
	check(run.in_gate == 20 and run.age() == 25 and run.floor_no == 0, "coins stay in the gate, and a failed attempt ages them")
	run.take("service"); run.take("autopay"); run.take("raise")
	check(run.coins() == Defs.coins_for(2) + 10, "a Raise adds coins")
	sim = run.start_attempt(1)
	check(sim.paid == 20, "the next attempt starts with those coins in the gate")
	sim.coins = 10; sim.run_to_end(); purse = run.money; run.finish_attempt(sim)
	check(run.in_gate == 32 and run.money == purse + 4, "Autopay adds 6 and Service Fee takes back 4")
	run.buy("bill", Vector2i(0, 0)); purse = run.money
	sim = run.start_attempt(1); sim.coins = 300; sim.run_to_end(); run.finish_attempt(sim)
	check(run.floor_no == 1 and run.in_gate == 0 and run.layout.is_empty() and run.money > purse, "a full gate sends them up, and your traps sell back")
	run.take("toll")
	check(run.toll() == Defs.FLOORS[1].toll + 10, "Price Increase raises the gate")
	run.take("lock")
	check(run.lock_door(Vector2i(0, 1)) and not run.lock_door(Vector2i(1, 2)), "Out of Order locks one door")

func click(p: Vector2, down: bool, button := MOUSE_BUTTON_LEFT) -> void:
	p = root.get_final_transform() * p      # game position to window position
	var m := InputEventMouseMotion.new(); m.position = p; m.global_position = p
	Input.parse_input_event(m)
	var e := InputEventMouseButton.new()
	e.button_index = button; e.pressed = down; e.position = p; e.global_position = p
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func press(p: Vector2) -> void:
	click(p, true); await process_frame
	click(p, false); await process_frame

func middle(c: Control) -> Vector2: return c.get_global_rect().get_center()

func controls() -> void:
	root.size = Vector2i(2560, 1440)      # the Mac's screen density
	var g: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	for i in 4: await process_frame
	g._rng.seed = 4
	g.run.money = 9000
	for r in 9:
		for s in g.run.plan.slots[r]:
			check(g.view.slot_at(g.view.slot_point(r, s)) == Vector2i(r, s), "pointing at a slot finds it")
			click(middle(g.panels.cards[1]), true); await process_frame
			click(g.view.slot_point(r, s), false); await process_frame
			check(g.run.placed_at(Vector2i(r, s)) >= 0, "a trap can be dragged into room %d, slot %d" % [r, s])
	g.new_run(); await process_frame; await process_frame
	var slot := func(r: int, s: int) -> Vector2: return g.view.slot_point(r, s)
	var purse: int = g.run.money
	await press(middle(g.panels.cards[0]))
	check(g.view.ghost == "subscription", "clicking a shop line picks it up")
	await press(slot.call(0, 0))
	check(g.run.layout.size() == 1 and g.view.ghost == "" and g.run.money == purse - Defs.TOOLS.subscription.price, "a second click places it and charges you")
	click(middle(g.panels.cards[1]), true); await process_frame
	click(slot.call(0, 0), false); await process_frame
	check(g.run.layout.size() == 1 and g.run.layout[0].kind == "bill" and g.run.money == purse - Defs.TOOLS.bill.price, "dropping on a full slot sells the old trap")
	click(slot.call(0, 0), true); await process_frame
	click(slot.call(4, 2), false); await process_frame
	check(g.run.layout.size() == 1 and g.run.layout[0].room == 4 and g.run.money == purse - Defs.TOOLS.bill.price, "moving a trap is free")
	click(slot.call(4, 2), true, MOUSE_BUTTON_RIGHT); await process_frame
	check(g.run.layout.is_empty() and g.run.money == purse, "right-click sells a trap")
	g.run.money = 5
	click(middle(g.panels.cards[1]), true); await process_frame
	click(slot.call(0, 0), false); await process_frame
	check(g.run.layout.is_empty() and g.run.money == 5, "you can't buy what you can't afford")
	g.run.money = purse
	g.run.take("lock"); await process_frame
	await press(g.view.door_point(Vector2i(0, 1)))
	check(g.run.plan.locked == [Vector2i(0, 1)] and g.run.locks_left == 0, "clicking a door locks it")

	# A capture: the report, both power-ups, then the next attempt.
	for r in 9: for s in g.run.plan.slots[r]: g.run.layout.append(at(["bill", "subscription", "collector"][s], r, s))
	await press(middle(g.panels.play_btn))
	check(g.phase == g.Phase.WATCH, "Press play starts the attempt")
	g._set_speed(4)
	for i in 9000:
		await process_frame
		if g.phase == g.Phase.REPORT: break
	check(g.phase == g.Phase.REPORT and not g.sim.escaped, "a full floor captures them")
	check(g.run.money == purse + g.sim.earned(), "you bank what you took")
	await press(middle(g.panels.next_btn))
	check(g.phase == g.Phase.DRAFT and g.draft.visible, "then both sides pick a power-up")
	await press(Vector2(640, 300))
	check(g.draft.ready_to_choose(), "a click skips the spin")
	var want: String = g.draft._yours[2].id
	await press(middle(g.draft._yours[2]))
	for i in 60: await process_frame
	check(g.phase == g.Phase.BUILD and g.run.yours.get(want, 0) >= 1 and g.run.theirs.size() == 1, "your pick and theirs both last")

	# An empty floor: they climb.
	g.run.layout.clear()
	g.run.in_gate = 50
	g.press_play(); g._set_speed(4)
	for i in 9000:
		await process_frame
		if g.phase == g.Phase.REPORT: break
	check(g.sim.escaped and g.run.floor_no == 1, "a full gate sends them to the next floor")
	await press(middle(g.panels.next_btn))
	check(g.phase == g.Phase.BUILD and g.view.floor_no == 1 and g.view.plan == g.run.plan, "the next floor opens")

	# Both endings.
	for ending in [["old", 16, 0], ["out", 5, 4]]:
		g.new_run()
		g.run.attempt = ending[1]
		g.run.floor_no = ending[2]
		g.run.in_gate = 0 if ending[0] == "old" else 90
		if ending[0] == "old": for s in 2: g.run.layout.append(at("subscription", 0, s)); g.run.layout.append(at("bill", 8, s))
		if ending[0] == "old": g.run.yours = {"time": 1, "terms": 1}
		g._open_floor(); g._to_build(); g.press_play(); g._set_speed(4)
		for i in 9000:
			await process_frame
			if g.phase == g.Phase.REPORT: break
		await press(middle(g.panels.next_btn))
		check(g.phase == g.Phase.ENDING and g.panels.headline == ("Term complete" if ending[0] == "old" else "They got out"), "the run ends when they turn 70 or leave the last floor (%s)" % ending[0])
		await press(middle(g.panels.next_btn))
		check(g.phase == g.Phase.BUILD and g.run.attempt == 1 and g.run.yours.is_empty(), "a new run starts clean")
	g.queue_free()
	for i in 3: await process_frame

func _init() -> void:
	await process_frame
	var only := OS.get_cmdline_user_args()      # `-- rules` or `-- controls` runs one part
	if only.is_empty() or only.has("rules"): rules(); forks(); whole_run()
	if only.is_empty() or only.has("powers"): power_ups()
	if only.is_empty() or only.has("controls"): await controls()
	print("%d checks, %d failed" % [ran, failed])
	quit(1 if failed else 0)
