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

func play(layout: Array, coins: int, sd: int, yours := {}, theirs := {}, shut := [], call := "hold") -> FloorSim:
	var sim := FloorSim.new()
	sim.called = call
	sim.moments = false
	sim.setup(layout, coins, sd, FloorPlan.new(shut), yours, theirs)
	sim.run_to_end()
	return sim

## A real attempt, with none of the small things that can happen to him.
func begin(run: RunState, sd: int, call := "hold") -> FloorSim:
	var sim := run.start_attempt(sd, call)
	sim.coming = ""
	return sim

## Takes everything he's got, one coin at a time, once the cooling-off period's over.
func fleece(sim: FloorSim) -> void:
	sim.hours = Defs.COOLING_DOORS
	sim.may_card = false
	while not sim.over: sim._fee(1)

func total(field: String, layout: Array, yours := {}, theirs := {}, coins := 400, runs := 10, call := "hold") -> float:
	var sum := 0.0
	for i in runs:
		var sim := play(layout, coins, 100 + i, yours, theirs, FORCED, call)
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
		var call := "bait" if i % 2 else "hold"
		var x := play(lay, 100, i, yours, theirs, [], call)
		var y := play(lay, 100, i, yours, theirs, [], call)
		var taken := x.fee_taken
		for t in x.tools: taken += t.taken
		check(x.over and x.end != "", "every attempt ends (run %d)" % i)
		check(x.path.size() <= 5 and x.path[0] == 0, "they walk one route (run %d)" % i)
		if yours.has("queue"): check(x.path[-1] == 8 or x.end == "broke", "Back of the Queue still ends at the gate")
		if not theirs.has("loophole") and not yours.has("terms"):
			check(x.coins >= 0 and 100 + x.hustled + x.hustle_lost + x.found == x.coins + x.paid + taken, "no coin appears or vanishes (run %d)" % i)
		check(x.t == y.t and x.coins == y.coins and x.paid == y.paid, "the same seed plays out the same way (run %d)" % i)

	# Each move is beaten by the tool the game says beats it.
	var bill := [at("bill", 1, 0), at("bill", 7, 0)]
	var ins := {"insurance": 1}; var hus := {"hustle": 1}; var stk := {"strike": 1}
	check(total("dodged", bill + [at("paperwork", 1, 1), at("paperwork", 7, 1)]) < total("dodged", bill) * 0.5, "Paperwork stops a Dash")
	var small := [at("subscription", 1, 0), at("subscription", 4, 0), at("collector", 1, 1)]
	check(total("insured_coins", small, {}, ins) > 40, "Insurance covers small charges")
	check(total("insurance_broken", small + [at("bill", 4, 1)], {}, ins) > 0, "a Surprise Bill breaks Insurance")
	check(total("hustled", [at("loan", 0, 0)], {}, hus) > 40, "a Side Hustle earns coins")
	check(total("hustles_stopped", [at("loan", 0, 0), at("subscription", 0, 1), at("subscription", 1, 0)], {}, hus) > 4, "a Subscription stops a Side Hustle")
	var fixed := [at("subscription", 1, 0), at("subscription", 7, 0)]
	check(total("strike_seconds", fixed + [at("collector", 1, 1), at("collector", 7, 1)], {}, stk) < total("strike_seconds", fixed, {}, stk) * 0.4, "a Debt Collector breaks a Strike")
	check(total("earned", [at("loan", 0, 0), at("bill", 4, 0)]) > total("earned", [at("bill", 4, 0), at("loan", 8, 0)]), "Debt makes later charges bigger, so Loan Offer works best early")

## How much longer paperwork keeps him with this many Red Tapes, as a share of a normal walk.
func _taped(copies: int) -> float: return 1.0 / play([], 5, 1, {"red_tape": copies}).red_tape(0.6) - 1.0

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
		"sticky": ["earned", [], 1], "parking": ["earned", [], 1], "wet_floor": ["t", [], 1], "cover": ["earned", mix, 1], "loyalty": ["earned", sub, 1], "survey": ["t", [], 1], "compound": ["earned", debt, 1], "bundle": ["earned", mix, 1], "renew": ["earned", sub, 1],
		"cross_sell": ["earned", mix, 1], "double_bill": ["earned", bill, 1], "everything": ["earned", paper, 1], "queue": ["t", [], 1], "red_tape": ["t", paper, 1], "franchise": ["earned", [at("subscription", 3, 0), at("bill", 5, 0)], 1], "consolidation": ["earned", [at("loan", 0, 0), at("bill", 1, 0), at("bill", 3, 0), at("bill", 4, 0)], 1], "time": ["earned", [], 1],
		"shoes": ["t", [], -1], "crowbar": ["t", [], -1], "master_key": ["t", [], -1], "credit": ["earned", debt, -1],
		"branch": ["earned", [at("subscription", 3, 0), at("bill", 5, 0)], 1], "global": ["earned", [at("subscription", 6, 0), at("collector", 2, 0)], 1],
		"reflexes": ["dodged", bills, 1], "limit": ["earned", sub, -1], "cash_back": ["found", sub, 1],
		"insurance": ["earned", sub, -1], "hustle": ["hustled", debt, 1], "strike": ["earned", sub, -1], "walkout": ["earned", mix, -1, {"strike": 1}],
	}
	for id in cases:
		var c: Array = cases[id]
		var base: Dictionary = c[3] if c.size() > 3 else {}
		var before := total(c[0], c[1], {}, base)
		var ups := base.duplicate()
		var most: int = PowerUps.info(id).max
		for copies in ([1] if most == 1 or id == "red_tape" else [1, most]):
			ups[id] = copies
			var after := total(c[0], c[1], ups if PowerUps.YOURS.has(id) else {}, ups if PowerUps.THEIRS.has(id) else {})
			check((after - before) * c[2] > 0.0, "%s x%d moves %s the right way (%.0f to %.0f)" % [id, copies, c[0], before, after])
			before = after
	# The ones that need their own situation.
	check(total("earned", sub, {"rock_bottom": 1}, {}, 20, 1) >= 0 and play(sub, 20, 3, {"rock_bottom": 1}, {}, FORCED).t < play(sub, 20, 3, {}, {}, FORCED).t, "Rock Bottom ends poor attempts sooner")
	check(play(sub, 12, 3, {}, {"fund": 1}, FORCED).found == 15, "Money in a Sock turns up once")
	check(play([], 84, 3, {"terms": 1}).asked_again and not play([], 84, 3, {"terms": 1}).escaped, "Terms Have Changed empties a full gate")
	check(play([], 30, 3, {}, {"loophole": 1}).escaped, "a Friend in Accounts counts every coin twice")
	var lay := [at("bill", 1, 0), at("collector", 1, 1), at("loan", 3, 0)]
	check(FloorPlan.new().exit_odds(lay, 0, 1.0) == [0.0, 1.0], "a Bargain Hunter always takes the cheaper door")
	for i in 20: check(play(lay, 90, i, {}, {"smarts": 1}).path[1] == 3, "a Bargain Hunter took the cheaper door")
	var short := play([], 58, 3, {}, {}, [], "bait")
	check(short.short_by() == 2 and play([], 58, 3, {"rounding": 1}, {}, [], "bait").years_now() == short.years_now() + 3, "Rounding Up adds 3 years to a near miss")
	check(play([], 50, 3, {"rounding": 1}, {}, [], "bait").years_now() == play([], 50, 3, {}, {}, [], "bait").years_now(), "and nothing when he's 10 short")
	var hard := []
	for r in [0, 1, 4, 7, 8]: for i in 2: hard.append(at("bill", r, i))
	check(play(hard, 30, 3, {}, {}, FORCED, "bait").end == "broke" and play(hard, 30, 3, {"goodwill": 1}, {}, FORCED, "bait").paid == 8, "Goodwill Gesture gets him to the gate with 8 coins")
	check(play(hard, 30, 3, {"goodwill": 1}, {}, FORCED, "hold").end == "broke", "but only on a Bait")
	check(play([], 40, 3, {"postage": 1}, {}, [], "bait").earned() == 40 and play([], 40, 3, {"postage": 1}).earned() == 0, "Postage Due pays you what he pays the gate, on a Bait")
	check(absf(play([], 400, 1).red_tape(0.6) - 0.6) < 0.001 and _taped(1) > 1.33 / 1.0 and absf(_taped(2) - 4.0 * 2.0 / 3.0) < 0.01 and absf(_taped(3) - 8.0 * 2.0 / 3.0) < 0.01, "Red Tape doubles the wait, and doubles it again")
	var lucky := 0
	for i in 60:
		var card := play(sub, 8, i, {}, {"cards": 1}, FORCED)
		check(card.carded and (card.found > 0) == (card.paid > 0 or card.earned() > 8), "a Book of Scratch Cards always has one left")
		lucky += int(card.found > 0)
	check(absf(lucky / 60.0 - Defs.CARD_WIN) < 0.18, "about one in three wins (%d of 60)" % lucky)
	var covered := ["rounding", "goodwill", "postage", "sunk", "rock_bottom", "fund", "cards", "deferred", "important", "shrinkflation", "discount", "terms", "loophole", "smarts", "toll", "service", "lock", "raise"]
	for id in PowerUps.YOURS.keys() + PowerUps.THEIRS.keys(): check(cases.has(id) or covered.has(id), "%s has a check" % id)
	for id in PowerUps.YOURS.keys() + PowerUps.THEIRS.keys():
		var said := range(PowerUps.info(id).max).map(func(i): return PowerUps.words(id, i))
		check(said.all(func(x): return said.count(x) == 1 and not x.contains("%")), "every copy of %s says what they come to (%s)" % [id, said])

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
		var n := 160
		for i in n:
			var sim := play(bait, 400, i, {}, {}, shut)
			check(sim.path.size() == Defs.ROOMS and sim.path[4] == 8 and sim.escaped, "every route is five rooms, start to gate (run %d)" % i)
			for k in 4: check(not shut.has(Vector2i(sim.path[k], sim.path[k + 1])), "nobody walks through a locked door")
			for cell in sim.path: seen[cell] += 1
		for cell in 9: check(absf(seen[cell] / float(n) - odds[cell]) < 0.12, "room %d is entered about as often as the screen says (%d%% against %d%%)" % [cell, seen[cell] * 100 / n, roundi(odds[cell] * 100)])
	plan = FloorPlan.new()
	plan.locked.append(Vector2i(0, 1))
	check(not plan.can_lock(Vector2i(0, 3)) and not plan.can_lock(Vector2i(2, 5)) and plan.can_lock(Vector2i(3, 4)), "a lock never leaves a room with no way on")
	for f in Defs.DEPTS:
		for cell in 8: check(FloorPlan.new(f.shut).ways(cell).size() > 0, "%s has a way through" % f.name)

func whole_run() -> void:
	Records.letters = []
	var run := RunState.new()
	var purse := run.money
	var rng := RandomNumberGenerator.new(); rng.seed = 3
	for i in 200:      # buy and sell at random; it must never make or lose money
		if run.layout.size() > 0 and rng.randf() < 0.45: run.sell(rng.randi_range(0, run.layout.size() - 1))
		else: run.buy(Defs.TOOL_ORDER[rng.randi_range(0, 4)], Vector2i(rng.randi_range(0, 8), rng.randi_range(0, 1)))
		check(run.money >= 0, "you can't spend what you don't have")
	while run.layout.size() > 0: run.sell(0)
	check(run.money == purse, "selling everything returns every coin")
	run = RunState.new(1)
	var sim := begin(run, 1); sim.coins = 20; sim.run_to_end(); run.finish_attempt(sim)
	check(run.in_gate == 20 and run.age() == Defs.START_AGE + Defs.STAKES[0].year and run.floor_no == 0, "coins stay in the gate, and a failed attempt ages him")
	check(run.result.end == "short" and not run.result.right , "Hold is wrong if he reaches the gate")
	run.take("service"); run.take("raise")
	check(run.coins() == Defs.coins_for(2) + 10, "Birthday Money adds coins")
	sim = begin(run, 1)
	check(sim.paid == 20, "the next attempt starts with those coins in the gate")
	sim.coins = 10; sim.run_to_end(); purse = run.money; run.finish_attempt(sim)
	check(run.in_gate == 25 and run.money == purse + 5, "Service Fee takes 5 back out of the gate")
	run.buy("bill", Vector2i(0, 0)); purse = run.money
	sim = begin(run, 1); sim.coins = 300; sim.run_to_end(); run.finish_attempt(sim)
	check(run.floor_no == 1 and run.in_gate == 0 and run.layout.is_empty() and run.money > purse, "a full gate sends him up, and your traps sell back")
	check(run.kept == sim.coins / 2 and run.coins() == Defs.coins_for(run.attempt) + 10 + run.kept, "he keeps what he had left, for his first go upstairs")
	check(not run.result.letter.is_empty() and Records.letters.size() == 1, "the first letter ever sent finds him, whatever you called")
	sim = begin(run, 1); sim.coins = 900; sim.run_to_end(); run.finish_attempt(sim)
	check(run.result.returned and run.result.outside != "" and Records.letters.size() == 1, "after that it goes back if you called Hold, and you see the outside")
	run.floor_no = 1; run.dept = 1; run._open_floor()
	run.take("toll")
	check(run.toll() == Defs.STAKES[1].toll + 15, "Price Increase raises the gate")
	run.take("lock")
	check(run.lock_door(Vector2i(0, 1)) and not run.lock_door(Vector2i(1, 2)), "Out of Order locks one door")

## Hold and Bait, his post, the ghosts and the press.
func calls() -> void:
	Records.letters = []
	var run := RunState.new(2)
	check(run.subject() == Story.NO_NAME, "he has no name until you've read his post")
	var sim := begin(run, 4, "bait")
	var years := []
	while not sim.over:
		sim.step()
		if sim.coins > 60 or sim.t < 1.0: sim.coins = 60
		for e in sim.events: if e.type == "year": years.append(e.n)
		sim.events.clear()
	check(sim.end == "short" and sim.short_by() == run.toll() - 60, "60 coins isn't enough for the first gate")
	var climbs := years.size() > 2
	for i in years.size() - 1: climbs = climbs and years[i] < years[i + 1]
	check(climbs and years[-1] == sim.years_now(), "the years climb while he pays (%s, then %d)" % [years, sim.years_now()])
	check(run.money == Defs.START_MONEY, "a call costs nothing up front")
	run.finish_attempt(sim)
	check(run.result.right and run.result.years == sim.years_now() and run.age() == 22 + sim.years_now(), "a Bait that comes up short takes those years")
	check(int(run.bet("bait").big) > run.here().year and run.bet("hold").big == "1" and run.bet("hold").after == "year" and run.bet("hold").small.contains(" %d " % run.wage()), "the slips say what each call is worth")
	var g := run.ghosts("bait")
	var before := range(Ghosts.COUNT).map(func(i): return str(g.play(i)))
	run.buy("bill", Vector2i(0, 0))
	check(range(Ghosts.COUNT).map(func(i): return str(g.play(i))) == before, "ghosts don't notice changes made after them")
	run.sell(0)
	var again := run.ghosts("bait")
	check(range(Ghosts.COUNT).map(func(i): return str(again.play(i))) == before, "the same floor gives the same ghosts")
	run = RunState.new(2)
	sim = begin(run, 5, "bait"); sim.coins = 300; sim.run_to_end(); run.finish_attempt(sim)
	check(sim.end == "through" and not run.result.letter.is_empty() and run.result.years == Defs.CLIMB_YEARS and run.subject() == Story.NAME, "he reads his letter on a baited climb, and then you know his name")
	check(not run.result.right and run.floor_no == 1, "that was the wrong call, and he's upstairs")

	# A first run explains one thing at a time, and never the same thing twice.
	for good in [true, false]:
		Records.clear()
		run = RunState.new(6)
		var said := [Story.hint(run)]
		run.buy("bill", Vector2i(0, 0)); said.append(Story.hint(run)); run.sell(0)
		for i in 6:
			sim = begin(run, i)
			if good: sim.coins = 9; fleece(sim)
			else: sim.coins = 3; sim.run_to_end()
			run.finish_attempt(sim); run.in_gate = mini(run.in_gate, 20)
			said.append(Story.hint(run))
		check(said[2].begins_with("New today: Bait") and said.filter(func(x): return x != "").all(func(x): return said.count(x) == 1), "one new thing at a time, and nothing twice (%s)" % [said])
	Records.clear()
	for i in 60:
		run = RunState.new(i); run.attempt = 2
		check(run.deal().all(func(id): return not PowerUps.NOT_FIRST.has(id)), "the first press only deals notes about things you've seen")

	# The packet: Hold fills it, Bait hangs it on the gate, and either call going wrong empties it.
	Records.letters = []; Records.runs = 0
	run = RunState.new(3)
	check(run.calls() == ["hold"] and not run.can_stuff(), "the very first time there's only Hold")
	run.money = 5000
	for r in 9: run.buy("subscription", Vector2i(r, 0)); run.buy("bill", Vector2i(r, 1))
	var first := run.ghosts("hold")
	check(Story.ten("hold", range(Ghosts.COUNT).map(func(i): return first.play(i))).contains("in 10 stop before the gate"), "and nobody mentions the packet until he's got one")
	while run.layout.size() > 0: run.sell(0)
	run.money = Defs.START_MONEY
	sim = begin(run, 1, "hold"); sim.coins = 2
	fleece(sim)
	sim.hours = 3
	run.finish_attempt(sim)
	check(run.result.right and run.packet == Defs.pay_for(3) and run.packet_coins == Defs.STAKES[0].wages and run.result.packet == run.packet, "a right Hold pays him for every door he got through, and the last ones pay best")
	check(run.calls().size() == 2 and run.bet("bait").years == run.here().year + Defs.BAIT_MORE and run.bet("bait").most > run.bet("bait").years + run.packet, "then Bait is dealt, and it's worth more")
	for id in range(3): run.pity = 2
	for id in run.deal_theirs().cards: check(PowerUps.THEIRS[id].rarity >= PowerUps.RARE, "sent home often enough, somebody gives him something good")
	check(not run.can_stuff(), "one new thing at a time: the button comes later")
	run.attempt = 5
	var had := [run.money, run.packet, run.stuff_cost()]
	check(run.stuff() and run.stuff() and run.packet == had[1] + 2 and run.stuff_cost() > had[2] and run.money < had[0], "you can put years in yourself, and the price goes up")
	check(run.unstuff() and run.unstuff() and not run.unstuff() and run.money == had[0] and run.packet == had[1] and run.stuff_cost() == had[2], "and take them out again for the same money")
	run.stuff()
	check(run.coins("bait") == run.coins() + roundi(run.packet * Defs.BORROW * run.toll()) and run.coins("bait") > run.coins(), "the more there is in the packet, the more he borrows on the strength of it")
	var quick := begin(run, 9, "bait"); quick.coins = 40; quick.run_to_end()
	check(quick.start_coins == run.coins("bait") and not run.can_unstuff(), "and once he's set off you can't take it back")
	run.packet = 6; run.packet_coins = 100
	run.finish_attempt(quick)
	check(run.result.right and run.packet == 0 and run.result.packet_was == 6, "a right Bait empties it")
	run.packet = 6; run.take("deferred")
	sim = begin(run, 9, "bait"); sim.coins = 5; sim.paid = 0; sim.run_to_end(); run.finish_attempt(sim)
	check(run.packet == 3, "Deferred Payment leaves half of the years in it")
	run = RunState.new(3); run.packet = 6
	sim = begin(run, 9, "hold"); sim.coins = 5; sim.run_to_end(); run.finish_attempt(sim)
	check(not run.result.right and run.packet == 0 and run.result.line.contains("Accounts"), "a wrong Hold empties it too")
	run = RunState.new(3); run.packet = 6; run.packet_coins = 100
	sim = begin(run, 9, "bait"); sim.coins = 300; sim.run_to_end(); var left := sim.coins; run.finish_attempt(sim)
	check(sim.end == "through" and run.kept == left / 2 + 50 and run.packet == 0 and run.coins() == Defs.coins_for(2) + run.kept, "if he gets through on a Bait he takes the coins in it upstairs")

	# Only what he pays goes in his gate, however much you take off him and however full it is.
	run = RunState.new(3)
	sim = begin(run, 9, "hold"); sim.coins = 60
	fleece(sim)
	run.finish_attempt(sim)
	check(run.in_gate == 0 and run.result.gate_now == 0, "you take everything and the gate gets nothing")
	run = RunState.new(3); run.in_gate = run.toll() - 4
	sim = begin(run, 9, "hold"); sim.coins = 60
	fleece(sim)
	run.finish_attempt(sim)
	check(not run.result.climbed and run.floor_no == 0 and run.in_gate == run.toll() - 4, "and a nearly full gate stays exactly as full as he left it")
	run = RunState.new(3); run.layout = []
	sim = begin(run, 1, "bait"); sim.coins = 2
	fleece(sim)
	run.packet = 4; run.finish_attempt(sim)
	check(run.result.right and run.result.years == Defs.STAKES[0].year + Defs.BAIT_MORE and run.packet == 4, "stop him anywhere on a Bait and it costs him what the slip said, and the packet's still there")
	run = RunState.new(3); run.packet = 4
	var slip := run.bet("bait")
	sim = begin(run, 9, "bait"); sim.coins = 40; sim.run_to_end(); run.finish_attempt(sim)
	check(sim.end == "short" and run.result.years == slip.years + 4 + run.result.close and run.result.close > 0 and run.result.years <= slip.most and run.result.line.contains("%d for the Bait, 4 in his packet and %d for getting that close." % [slip.years, run.result.close]), "get him to the gate and he loses the packet as well, and the report adds it up (%s)" % run.result.line)

	# Why he takes what he takes, in the order he decides it.
	var bills := [at("bill", 0, 0), at("bill", 1, 0)]
	check(PowerUps.why(["raise", "strike", "shoes"], "strike", bills) == "It's the rarest of the three." and PowerUps.why(["raise", "reflexes", "shoes"], "reflexes", bills) == "It helps him against your Surprise Bills." and PowerUps.why(["raise", "reflexes", "shoes"], "raise", []) == "He liked the look of it.", "he can say why he took it")

	# Staff Discount, and never the same note twice running.
	run = RunState.new(4); run.money = 5000
	for i in 6: run.buy("bill", Vector2i(3 + i / 3, i % 3))
	run.take("discount"); run.take("discount")
	while run.layout.size() > 0: run.sell(0)
	check(run.money == 5000, "Staff Discount never costs you anything on what you've already bought (%d)" % run.money)
	run.buy("bill", Vector2i(3, 0))
	check(run.price("bill") == Defs.TOOLS.bill.price + 4, "and the price goes up more slowly")
	for i in 40:
		run.deal(); var turned_down := run.hand.slice(1); run.take(run.hand[0])
		if run.yours.size() < 8: check(run.deal().all(func(id): return not turned_down.has(id)), "a note you turned down doesn't come straight back")

	# Mergers.
	for m in PowerUps.YOURS: if PowerUps.YOURS[m].has("of"):
		for half in PowerUps.YOURS[m].of: check(PowerUps.merges(half) == m and PowerUps.YOURS[half].rarity < PowerUps.LEGENDARY, "%s is half of %s" % [half, m])
	run = RunState.new(4); run.take("branch")
	var offered := 0
	for i in 60: run.dealt = false; offered += int(run.deal().any(func(id): return PowerUps.YOURS[id].rarity == PowerUps.MERGER))
	check(offered == 0 and Story.merge_line(run, "bundle") == "You have Branch Offices. They merge." and Story.merge_line(run, "sunk") == "Merges with Red Tape", "half a merger isn't one, but it says what's missing")
	run.take("bundle")
	for i in 60: run.dealt = false; offered += int(run.deal().has("franchise"))
	check(offered > 24 and offered < 48, "with both halves it soon turns up (%d of 60)" % offered)
	run.take("franchise")
	for i in 60: run.dealt = false; check(not run.deal().has("franchise"), "and only once")
	run = RunState.new(4); run.take("shrinkflation")
	sim = begin(run, 9, "hold"); sim.coins = 60
	fleece(sim)
	run.finish_attempt(sim)
	check(run.toll() == Defs.STAKES[0].toll + Defs.SHRINK, "Shrinkflation makes the gate bigger when he doesn't get through")
	var waited := play([at("paperwork", 1, 0), at("paperwork", 3, 0), at("subscription", 4, 0)], 30, 5, {"red_tape": 2, "important": 1})
	check(waited.wage_now() == Defs.pay_for(waited.hours) + int(waited.t / Defs.WAITING) and waited.t > 30.0, "Your Call Is Important pays him for waiting")

	# The last attempt of a run you win.
	run = RunState.new(3); run.years = run.end_age - Defs.START_AGE - 1; run.in_gate = 20
	sim = begin(run, 9, "bait"); sim.coins = 30; sim.run_to_end(); run.finish_attempt(sim)
	check(run.won() and run.result.gate_now == sim.paid and run.result.gate_now > 20 and run.result.short_by == run.toll() - sim.paid, "the last report counts what he put in")

	# Asking what happens next, halfway through.
	run = RunState.new(5); run.money = 900
	for r in [0, 1, 3, 4, 5, 7]: run.buy("bill", Vector2i(r, 0)); run.buy("subscription", Vector2i(r, 1))
	sim = begin(run, 6, "hold")
	while sim.room < 1 and not sim.over: sim.step()
	var here_now := str([sim.t, sim.x, sim.coins, sim.tools, sim.doors, sim.debt])
	var next_men := run.ghosts_from(sim)
	var played := range(Ghosts.COUNT).map(func(i): return next_men.play(i))
	check(here_now == str([sim.t, sim.x, sim.coins, sim.tools, sim.doors, sim.debt]) and played.all(func(p): return p.room >= 1 and p.right == (p.end == "broke")), "asking how it will end doesn't touch the attempt you're watching")
	var men := func(ends: Array) -> Array: return ends.map(func(e): return {"end": e[0], "short": e[1], "pays": e[1], "years": e[1], "right": e[0] != "through"})
	check(Story.ten("hold", men.call([["broke", 2], ["broke", 4], ["broke", 6], ["short", 9]])) == "About 4 years for his packet" and Story.ten("hold", men.call([["broke", 0]])) == "Nothing for his packet", "the line under the men says what a Hold is worth")
	check(Story.ten("hold", men.call([["broke", 4], ["short", 9], ["through", 0]])) == "He'll reach the gate", "or that it isn't one")
	check(Story.ten("bait", men.call([["short", 90], ["short", 40], ["short", 5], ["through", 0]])) == "It'll cost him about 40 years", "and what a Bait is")
	check(Story.ten("bait", men.call([["through", 0], ["through", 0], ["short", 5]])) == "He's going to make it" and Story.ten("bait", men.call([["broke", 9], ["broke", 9], ["short", 5]])) == "It'll cost him about 9 years" and Story.ten("bait", []) == "", "or says it's settled")
	var twin := sim.fork(1); twin.run_to_end()
	var other := sim.fork(1); other.run_to_end()
	check(twin.t == other.t and twin.coins == other.coins, "and the same dice give the same answer")

	# The scratch card.
	var found_one := 0; var panels_ok := true; var twice := false
	run = RunState.new(5)
	for i in 80:
		sim = FloorSim.new(); sim.moments = true; sim.setup([at("subscription", 1, 0), at("subscription", 3, 0), at("subscription", 4, 0)], 25, i, FloorPlan.new()); sim.coming = ""
		var shown := []
		while not sim.over:
			sim.step()
			for e in sim.events:
				if e.type == "scratch":
					found_one += 1
					panels_ok = panels_ok and e.panels.size() == 3 and (e.n > 0) == (e.panels.count(e.panels[0]) == 3) and sim.room >= Defs.CARD_FROM
				if e.type == "scratch_panel": shown.append(e.i)
			sim.events.clear()
		panels_ok = panels_ok and shown in [[], [0, 1, 2]]
	check(panels_ok and found_one > 8, "some days he finds a scratch card, and three the same is a win (%d of 80)" % found_one)
	run.last_card = true
	check(not run.practice(1, "hold").may_card, "but never two days running")
	Records.clear()
	run.take("sticky"); run.take("raise")
	check(Records.printed == {"sticky": 1} and Records.given == {"raise": 1}, "every note you take goes in the specimen book")
	Records.printed = {}; Records.given = {}

	var ok := 0; var tried := 0
	for i in 600:
		run = RunState.new(i); run.money = 100
		run.deal()
		var id := run.hand[0]
		if PowerUps.YOURS[id].rarity != PowerUps.COMMON: continue
		var res := run.reprint(id)
		tried += 1; ok += int(res.ok)
		check(run.money == 100 - Defs.PRESS_COST and run.reprint_cost() > Defs.PRESS_COST, "the press charges you, and then charges more")
		if res.ok: check(PowerUps.YOURS[res.id].rarity == PowerUps.RARE and run.hand[0] == res.id and run.hand.size() == 3, "a better note takes its place")
		else: check(res.id == "" and run.hand.size() == 2 and not run.hand.has(id), "a ruined note is gone")
	check(absf(ok / float(tried) - Defs.PRESS_ODDS[0]) < 0.07, "a common comes out better %d%% of the time" % (100 * ok / tried))
	Records.runs = 0
	check(RunState.new(1).opening_draw().is_empty(), "your first run starts on the floor")
	Records.runs = 1
	for i in 40:
		var cards := RunState.new(i).opening_draw()
		check(cards.size() == 3 and cards.any(func(id): return PowerUps.YOURS[id].rarity > PowerUps.COMMON), "every later run opens with something better than common")
	Records.runs = 0
	Records.held = 2
	check(RunState.new(1).end_age == Defs.END_AGE + 2 * Defs.LATER_EACH_WIN, "the retirement age goes up every time you win")
	Records.held = 0
	run = RunState.new(1); run.money = 10; run.deal()
	check(not run.can_reprint(run.hand[0]), "you can't press a note you can't pay for")

	# Stopping and carrying on.
	Records.path = "user://test_records.cfg"
	run = RunState.new(8)
	run.buy("bill", Vector2i(1, 0)); run.take("sticky"); run.take("raise"); run.take("lock"); run.lock_door(Vector2i(0, 1))
	sim = begin(run, 2, "bait"); sim.coins = 30; sim.run_to_end(); run.finish_attempt(sim)
	var back := RunState.saved()
	check(back != null and back.pending_draw and back.age() == run.age() and back.money == run.money and back.layout == run.layout and back.yours == run.yours
		and back.theirs == run.theirs and back.in_gate == run.in_gate and back.post == run.post and back.plan.locked == run.plan.locked, "a run can be put down and picked up")
	check(back.deal() == run.deal() and str(back.deal_theirs()) == str(run.deal_theirs()), "and the press deals the same notes")
	run.money = 500; run.save()
	var worst: String = run.hand[0]
	for id in run.hand: if PowerUps.YOURS[id].rarity < PowerUps.YOURS[worst].rarity: worst = id
	run.reprint(worst)
	back = RunState.saved()
	check(back.deal() == run.hand and back.money == run.money and back.presses == 1, "leaving the press doesn't take back what it did to your note")
	run.leave_press()
	sim = run.start_attempt(77, "hold"); sim.run_to_end()
	back = RunState.saved()
	var same := back.start_attempt(back.walking.seed, back.walking.call); same.run_to_end()
	check(same.t == sim.t and same.coins == sim.coins and same.end == sim.end and back.money == run.money, "leave while he's walking, come back, and the same thing happens to him")
	run.finish_attempt(sim)
	check(run.walking.is_empty() and RunState.saved().walking.is_empty(), "but only the once")
	var half := FileAccess.get_file_as_string(RunState._saved_path())
	var spoilt := FileAccess.open(RunState._saved_path(), FileAccess.WRITE); spoilt.store_string(half.left(half.length() / 2)); spoilt.close()
	back = RunState.saved()
	check(back != null and back.walking.get("seed") == 77, "if the file's damaged you get the one before it")
	run.save(); run.save()
	for change in [["packet", null], ["yours", {"horse": 1}], ["layout", [{"kind": "horse", "room": 0, "slot": 0}]], ["dept", 9], ["money", "lots"]]:
		run.save()
		var old := ConfigFile.new()
		old.load(RunState._saved_path()); old.set_value("run", change[0], change[1]); old.save(RunState._saved_path())
		check(not RunState.has_saved(), "a run with something wrong with its %s isn't offered" % change[0])
	run.save()
	Records.letters = ["van"]; Records.write(); Records.write()
	spoilt = FileAccess.open(Records.path, FileAccess.WRITE); spoilt.store_string("[him]\nletters=[\"bi"); spoilt.close()
	Records.letters = []; Records.read()
	check(Records.letters == ["van"], "a damaged records file doesn't lose his letters")
	# Runs and records from before his letters were rewritten.
	Records.letters = ["bike", "keys"]; Records.mine = ["thanks"]; Records.write(); Records.read()
	check(Records.letters.is_empty() and Records.mine.is_empty() and run.subject() == Story.NAME, "rewritten letters are all there to be read again, and you still know his name")
	run.delivered = ["bike"]; run.post = {"id": "soup", "from": "Dot", "outside": "", "age": 61, "date": "", "lines": []}; run.save()
	back = RunState.saved()
	check(back != null and back.delivered.is_empty() and Story.SINCE.has(back.post.id), "and a run with an old one in it carries on with a new one")
	Records.told.clear()
	run.floor_no = 4; run.in_gate = run.toll() - 1
	sim = begin(run, 2); sim.coins = 900; sim.run_to_end(); run.finish_attempt(sim)
	check(run.lost() and not RunState.has_saved() and Records.past.size() == 1 and not Records.past[0].kept, "a finished run is filed, not kept")
	Records.scrap(Records.path)
	Records.path = ""; Records.clear()

	# Who gets him next.
	var orders := {}
	for i in 12:
		run = RunState.new(i)
		for f in 4:
			sim = begin(run, i); sim.coins = 900; sim.run_to_end(); run.finish_attempt(sim)
			var offer := run.next_depts()
			check(offer.size() == (2 if f < 2 else 1) and run.dept == offer[0], "climbing offers two departments until there's one left")
			if i % 2: run.send_to(offer[-1])
			check(run.plan.locked == Defs.DEPTS[run.dept].shut and run.here().toll == Defs.STAKES[f + 1].toll and run.start_attempt(1).rule == Defs.DEPTS[run.dept].rule, "the department brings its doors and its rule, the floor sets the stakes")
			run.send_to(0)
			check(run.dept != 0, "you can't send him back to the Office")
		check(run.dept == 4 and run.been.size() == 5 and range(5).all(func(d): return run.been.has(d)), "everybody gets him once, and the front desk is last")
		orders[str(run.been)] = true
	check(orders.size() > 2, "so the order changes from run to run (%s)" % [orders.keys()])
	Records.letters = []

	# Floor rules.
	check(FloorPlan.new([], "blind").exit_odds([at("bill", 1, 0)], 0) == [0.5, 0.5], "he picks blind in the Archive")
	check(FloorPlan.new([], "gift").exit_odds([at("bill", 2, 0), at("bill", 2, 1)], 1)[0] == Defs.GIFT_PULL, "he goes for a gift whatever's round it")
	var plain := play([], 400, 1)
	for rule in ["badge", "gift", "carpet"]:
		sim = FloorSim.new(); sim.rule = rule; sim.moments = false
		sim.setup([], 400, 1, FloorPlan.new([], rule)); sim.run_to_end()
		match rule:
			"badge": check(sim.earned() == 4 * Defs.BADGE_FEE, "every door charges him")
			"gift": check(sim.found == Defs.GIFT_COINS or not (sim.path.has(2) or sim.path.has(6)), "a gift is worth 10 coins")
			"carpet": check(sim.t > plain.t + 1.5, "carpet slows him down")

	# The small things that happen to him: each one turns up, does what it says, and leaves the sums right.
	var met := {}
	for i in 160:
		sim = FloorSim.new(); sim.age = 60
		sim.setup([], 90, i, FloorPlan.new())
		var happened := []
		while not sim.over:
			sim.step()
			for e in sim.events: if e.type == "moment": happened.append(e.id)
			sim.events.clear()
		check(happened.size() <= 2 and (happened.is_empty() or happened[-1] == sim.moment) and (happened.size() < 2 or happened[0] != happened[1]), "at most two small things happen to him, and never the same one twice")
		check(90 + sim.found == sim.coins + sim.paid + sim.fee_taken, "and it never loses a coin (%s)" % sim.moment)
		for id in happened: met[id] = met.get(id, 0) + 1
	for id in Defs.MOMENTS: check(met.get(id, 0) > 3 and Story.SAYS.has(id), "%s turns up, and he says something about it" % id)

	# Words: every letter fits its rules, and everything he says has a line for each age.
	for l in Story.LETTERS:
		var text := " ".join(l.lines)
		check(l.outside != "" and l.lines.size() <= 3 and not text.contains("Company") and not text.contains("system"), "letter %s keeps to the rules" % l.id)
	for i in 14:
		Records.runs = i
		run = RunState.new(1)
		for dept in 5:
			run.dept = dept
			var pinned := Story.notice(run)
			check(pinned.text != "" and pinned.text.length() <= 90 and pinned.from != "", "there's a notice up in every department, on run %d" % (i + 1))
	Records.runs = 0
	for l in Story.LETTERS: check(Story.SINCE.has(l.id), "he mentions %s afterwards" % l.id)
	Records.letters = ["a", "b"]
	run = RunState.new(6)
	sim = begin(run, 5, "bait"); sim.coins = 300; sim.run_to_end(); run.finish_attempt(sim)
	check(run.result.for_you.get("id") == "favour" and Story.for_you().is_empty(), "after three letters he writes to you, once")
	check(Story.opening(run, 1) == Story.SINCE[run.delivered[-1]], "and he mentions his letter when he comes in")
	Records.letters = []; Records.mine = []
	for trigger in Story.SAYS: for age in [22, 40, 60]: for i in 2: check(Story.says(trigger, age, i, 3) != "" and not Story.says(trigger, age, i, 3).contains("%"), "he has something to say (%s)" % trigger)

## Whole runs by somebody pressing buttons at random. Whatever they do, the run has to end and the sums have to hold.
func any_run() -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = 77
	var ends := {}
	for n in 10:
		Records.letters = []; Records.mine = []
		var run := RunState.new(n)
		while not run.won() and not run.lost() and run.attempt < 90:
			for i in rng.randi_range(0, 14): run.buy(Defs.TOOL_ORDER[rng.randi_range(0, 4)], Vector2i(rng.randi_range(0, 8), rng.randi_range(0, 1)))
			if run.layout.size() > 0 and rng.randf() < 0.3: run.sell(rng.randi_range(0, run.layout.size() - 1))
			var call: String = ["hold", "bait"][rng.randi_range(0, 1)]
			if not run.can_call(call): call = "hold"
			if rng.randf() < 0.4: run.stuff()
			var was := [run.age(), run.money, run.floor_no]
			var bet := run.bet(call)
			var rent: int = Defs.BRANCH_RENT * run.layout.size() * run.yours.get("branch", 0)
			var sim := run.start_attempt(rng.randi(), call)
			sim.run_to_end()
			run.finish_attempt(sim)
			var out := run.result
			ends[sim.end] = ends.get(sim.end, 0) + 1
			check(sim.over and out.headline != "" and out.line != "" and out.says != "" and not (out.line + out.says).contains("%"), "every attempt ends and gets a report")
			var most: int = bet.most if sim.found + sim.hustled == 0 else sim.years_top()      # money he finds on the way can take him closer
			check(out.years <= maxi(most, Defs.CLIMB_YEARS if sim.escaped else 1) and (sim.escaped or out.years >= bet.years) and run.age() == mini(was[0] + out.years, run.end_age), "it costs him what the slip said, and never less (%s, slip %s to %s)" % [out.years, bet.years, bet.most])
			check(run.money >= maxi(0, was[1] - rent) + sim.earned() and run.floor_no == was[2] + int(out.climbed), "and pays you what the report said")
			if not run.pending_draw: continue
			run.take(run.deal_theirs().pick)
			run.deal()
			while run.hand.size() > 0 and rng.randf() < 0.5: run.reprint(run.hand[rng.randi_range(0, run.hand.size() - 1)])
			check(run.money >= 0, "the press never puts you in debt")
			if run.hand.is_empty(): run.leave_press()
			else: run.take(run.hand[0])
			for id in run.yours: check(run.yours[id] <= PowerUps.YOURS[id].max, "nothing stacks past its limit")
		check(run.won() or run.lost(), "a run ends (age %d, floor %d, after %d attempts)" % [run.age(), run.floor_no + 1, run.attempt - 1])
		check(Story.ending(run, run.practice(1, "hold")).lines.size() == 3 if run.won() else true, "and it has an ending")
	check(ends.size() == 3, "random play sees all three ways an attempt can end (%s)" % ends)
	Records.clear()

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
	check(g.phase == g.Phase.TITLE and g.front.visible, "the game opens on the title page")
	await press(middle(g.front._items[0]))
	for i in 50: await process_frame
	check(g.phase == g.Phase.BUILD and not g.front.visible, "New run starts a run")
	check(g.panels.calls.hold.visible and not g.panels.calls.bait.visible and not g.panels.packet.visible, "on his first day there's one slip, and no packet yet")
	g._rng.seed = 4
	g.run.money = 9000
	for r in 9:
		for s in g.run.plan.slots[r]:
			check(g.view.slot_at(g.view.slot_point(r, s)) == Vector2i(r, s), "pointing at a slot finds it")
			click(middle(g.panels.cards[1]), true); await process_frame
			click(g.view.slot_point(r, s), false); await process_frame
			check(g.run.placed_at(Vector2i(r, s)) >= 0, "a trap can be dragged into room %d, slot %d" % [r, s])
	g.new_run()
	for i in 50: await process_frame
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

	# The practice runs come back from their own thread and mark the floor. An empty one has none.
	for i in 90: await process_frame
	check(g.run.layout.is_empty() and g.view._marks.is_empty() and g.panels.men.open == 0.0, "there are no practice runs on an empty floor")
	click(middle(g.panels.cards[1]), true); await process_frame
	click(slot.call(4, 0), false); await process_frame
	for i in 400:
		await process_frame
		OS.delay_msec(5)
		if g.view._marks.size() == Ghosts.COUNT: break
	check(g.view._marks.size() == Ghosts.COUNT, "ten practice runs mark the floor")
	check(g.panels.men._men.all(func(m): return m.end != ""), "and the ten men stand on their line to show how far he gets")

	# Escape opens the pause menu and closes it again.
	key(KEY_ESCAPE); await process_frame
	check(g.front.visible, "Escape opens the menu")
	key(KEY_ESCAPE)
	await until(func(): return not g.front.visible)
	check(not g.front.visible and g.phase == g.Phase.BUILD, "and closes it")

	# A capture: the report, both power-ups, then the next attempt.
	for r in 9: for s in g.run.plan.slots[r]: g.run.layout.append(at(["bill", "subscription", "collector"][s], r, s))
	g.run.money = 400
	purse = 400
	await press(middle(g.panels.calls.hold))
	check(g.phase == g.Phase.WATCH and g.sim.called == "hold", "Hold starts the attempt")
	await until_report(g)
	check(g.phase == g.Phase.REPORT and not g.sim.escaped, "a full floor captures him")
	check(g.run.money == purse + g.sim.earned(), "you bank what you took")
	await press(middle(g.panels.next_btn))
	check(g.phase == g.Phase.DRAFT and g.press.visible, "then both sides pick a power-up")
	await until(func(): return g.press._took >= 1.0)
	await process_frame
	check(g.press.his_turn() and g.press._on.visible and g.press._his.size() == 3 and not g.press.ready_to_choose(), "he goes first, and nothing is printed until you've seen what he took")
	await until_ready(g)
	check(g.press.ready_to_choose() and g.press._his.size() == 3, "a click skips the wait, and what he was offered is still there to see")
	check(g.press._again.all(func(b): return not b.visible), "the first press anyone sees has three notes and no levers")
	Records.runs = 1
	await process_frame
	var levers: Array = g.press._again.filter(func(b): return b.visible)
	check(not levers.is_empty(), "after that a note can go back under the press")
	g.run.money = 1000
	var had: int = g.run.money
	await press(middle(levers[0]))
	await until_ready(g)
	check(g.run.money < had, "running it through again costs money")
	var left: Array = g.press._notes.filter(func(n): return n.spoiled <= 0.0)
	var want: String = left[-1].id
	await press(g.press.note_rect(left[-1].slot).get_center())
	await until(func(): return not g.press.visible)
	check(g.phase == g.Phase.BUILD and g.run.yours.get(want, 0) >= 1 and g.run.theirs.size() == 1, "your pick and his both last")

	# His wages: put a year in, take it back out.
	for i in 90: await process_frame
	check(g.panels.calls.bait.visible and g.panels.packet.visible, "the second slip and his packet are on the table")
	g.run.money = 500
	var held: int = g.run.packet
	var most: int = g.bets.bait.most
	await press(middle(g.panels.packet.add))
	check(g.run.packet == held + 1 and g.run.money < 500 and g.bets.bait.most > most, "a year in his packet costs you, and the Bait slip goes up")
	await press(middle(g.panels.packet.back))
	check(g.run.packet == held and g.run.money == 500, "and it comes back out for what you paid")

	# Specimens: the book opens from the pause menu, the pages turn, and Escape puts it away again.
	key(KEY_ESCAPE)
	await until(func(): return g.front.visible and g.front._drop <= 0.0)
	await press(middle(g.front._items[1]))
	check(g.front._mode == "book" and g.front._book.is_visible_in_tree(), "the book opens")
	var printed: int = g.front._book._leaves.map(func(l): return l.get_children().filter(func(q): return q is SpecimenBook.Specimen and q.got and q.yours()).size()).reduce(func(a, b): return a + b)
	check(printed == Records.printed.size() and printed > 0, "with one of every note you've printed in it")
	for turn in 3:
		await press(middle(g.front._book._corners[1]))
		await until(func(): return g.front._book._from < 0)
	check(g.front._book._spread == 3, "a page turns by its corner, as far as the things people gave him")
	key(KEY_ESCAPE); await process_frame
	check(g.front._mode == "pause", "Escape goes back to the menu")
	key(KEY_ESCAPE)
	await until(func(): return not g.front.visible)

	# Two halves make a fifty.
	for half in PowerUps.YOURS.franchise.of: g.run.yours[half] = 1
	var fifty: Array[String] = ["toll", "franchise", "service"]
	g.phase = g.Phase.DRAFT
	g._their_pick = ""
	g.press.start([] as Array[String], "", fifty)
	await until_ready(g)
	check(g.press._notes[1].done and g.press._notes[1].strikes == 5 and not g.press._again[1].visible, "the press runs two notes into one, and there's nothing better to run that into")
	await press(g.press.note_rect(1).get_center())
	await until(func(): return not g.press.visible)
	check(g.run.yours.has("franchise") and g.run.yours.has("branch") and g.phase == g.Phase.BUILD, "and you keep all three")

	# An empty floor on a Bait: he climbs, and we read his letter with him.
	g.run.layout.clear()
	g.run.in_gate = g.run.toll() - 10
	var post: Dictionary = g.run.letter()
	g._changed()
	g.press_play("bait")
	await until_report(g)
	check(g.sim.escaped and g.run.floor_no == 1, "a full gate sends him to the next floor")
	await press(middle(g.panels.next_btn))
	if not post.is_empty():
		check(g.phase == g.Phase.LETTER and g.letter.visible, "a Bait that fills the gate gives him his letter")
		for i in 200:
			if g.phase != g.Phase.LETTER: break
			await press(Vector2(900, 400))
			for k in 20: await process_frame
	check(g.phase == g.Phase.LANDING and g.landing.visible, "at the top of the stairs there's a sign with two arms")
	# Leave him standing there, and he's still standing there when you come back.
	Records.path = "user://test_sign.cfg"
	g.run.save()
	g.to_title()
	check(not g.landing.visible, "the sign goes when you leave the run")
	g.carry_on()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_sign_run.cfg"))
	Records.path = ""
	check(g.phase == g.Phase.LANDING and g.landing.visible, "and it's still up to you when you carry on")
	await until(func(): return g.landing.ready_to_choose())
	var other: int = g.run.next_depts()[1]
	await press(middle(g.landing._arms[1]))
	await until(func(): return g.phase == g.Phase.BUILD)
	check(g.phase == g.Phase.BUILD and g.view.floor_no == 1 and g.view.plan == g.run.plan, "the next floor opens")
	check(g.run.dept == other and g.view.dept == other and not g.landing.visible, "and it's the department you pointed him to")

	# Both endings.
	for ending in ["old", "out"]:
		g.new_run()
		g.press.visible = false
		if ending == "old":
			g.run.attempt = 16
			g.run.years = 47
			for s in 2: g.run.layout.append(at("subscription", 0, s)); g.run.layout.append(at("bill", 8, s))
			g.run.yours = {"time": 1, "terms": 1}
		else:
			g.run.floor_no = 4
			g.run.in_gate = g.run.toll() - 8
		g._open_floor(); g._to_build(); g.press_play("hold")
		await until_report(g)
		await press(middle(g.panels.next_btn))
		check(g.phase == g.Phase.ENDING and g.front._free == (ending == "out"), "the run ends when he turns 70 or leaves the last floor (%s)" % ending)
		await until(func(): return g.front._items.size() > 0)
		await press(middle(g.front._items[0]))
		for i in 50: await process_frame
		check(g.phase == g.Phase.DRAFT and g.run.attempt == 1 and g.run.yours.is_empty(), "the next run starts clean, at the press")
		await until_ready(g)
		await press(g.press.note_rect(0).get_center())
		await until(func(): return not g.press.visible)
		check(g.phase == g.Phase.BUILD and g.run.yours.size() == 1 and g.run.theirs.is_empty(), "with one note for you and nothing for him")
	g.practice.stop()
	g.queue_free()
	for i in 3: await process_frame

## However fast this machine is, wait for the game's own clock.
func until(done: Callable) -> void:
	for i in 6000:
		if done.call(): break
		await process_frame
	await process_frame

func key(code: int) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = true
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func until_report(g: Node) -> void:
	g._set_speed(4)
	for i in 9000:
		await process_frame
		if g.phase == g.Phase.REPORT: break
	await until(func(): return g.panels.next_btn.visible)
	for i in 50: await process_frame      # the report slides in

## Click through the show until the notes can be picked.
func until_ready(g: Node) -> void:
	for i in 1500:
		if g.press.ready_to_choose(): return
		await press(Vector2(30, 400))
		for k in 10: await process_frame

func _init() -> void:
	Records.path = ""
	await process_frame
	var only := OS.get_cmdline_user_args()      # `-- rules` or `-- controls` runs one part
	if only.is_empty() or only.has("rules"): rules(); forks(); whole_run(); calls(); any_run()
	if only.is_empty() or only.has("powers"): power_ups()
	if only.is_empty() or only.has("controls"): await controls()
	print("%d checks, %d failed" % [ran, failed])
	quit(1 if failed else 0)
