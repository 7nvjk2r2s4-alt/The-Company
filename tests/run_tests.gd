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

func play(layout: Array, coins: int, sd: int, yours := {}, theirs := {}, shut := [], boxes := []) -> FloorSim:
	var sim := FloorSim.new()
	sim.moments = false
	sim.parcels = boxes.duplicate(true)
	sim.setup(layout, coins, sd, FloorPlan.new(shut), yours, theirs)
	sim.run_to_end()
	return sim

## A real attempt, with none of the small things that can happen to him.
func begin(run: RunState, sd: int) -> FloorSim:
	var sim := run.start_attempt(sd)
	sim.coming = ""
	return sim

## Takes everything he's got, one coin at a time, once the cooling-off period's over.
func fleece(sim: FloorSim) -> void:
	sim.hours = Defs.COOLING_DOORS
	sim.may_card = false
	while not sim.over: sim._fee(1)

func total(field: String, layout: Array, yours := {}, theirs := {}, coins := 400, runs := 10) -> float:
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
	var all := Defs.TOOLS.keys()
	for i in 90:
		var lay := []
		for r in 9: for s in plan.slots[r]: if rng.randf() < 0.5: lay.append(at(all[rng.randi_range(0, all.size() - 1)], r, s).merged({"grade": Defs.grade_of(rng.randi_range(0, 999))}))
		var yours := {}; var theirs := {}
		for k in i % 9:
			var a := PowerUps.deal(PowerUps.YOURS, yours, rng)[0]; yours[a] = yours.get(a, 0) + 1
			var b := PowerUps.deal(PowerUps.THEIRS, theirs, rng)[0]; theirs[b] = theirs.get(b, 0) + 1
		var boxes := Parcels.deliver(plan, 1 + i % 6, rng, [], i % 3)
		var x := play(lay, 100, i, yours, theirs, [], boxes)
		var y := play(lay, 100, i, yours, theirs, [], boxes)
		var taken := x.fee_taken + x.spent
		for t in x.tools: taken += t.taken
		check(x.over and x.end != "", "every attempt ends (run %d)" % i)
		check(x.path.size() <= 5 and x.path[0] == 0, "they walk one route (run %d)" % i)
		if yours.has("queue"): check(x.path[-1] == 8 or x.end == "broke", "Back of the Queue still ends at the gate")
		if not theirs.has("loophole") and not yours.has("terms"):
			check(x.coins >= 0 and 100 + x.hustled + x.hustle_lost + x.found == x.coins + x.paid + taken, "no coin appears or vanishes (run %d)" % i)
		check(x.t == y.t and x.coins == y.coins and x.paid == y.paid, "the same seed plays out the same way (run %d)" % i)

	# Each move does what it would in real life, and is stopped by what the game says stops it.
	var bill := [at("bill", 1, 0), at("bill", 7, 0)]
	var ins := {"insurance": 1}; var hus := {"hustle": 1}; var stk := {"strike": 1}
	var caught := 0
	for i in 12:
		sim = FloorSim.new(); sim.moments = false
		sim.setup(bill + [at("paperwork", 1, 1), at("paperwork", 7, 1)], 400, i, FloorPlan.new(FORCED))
		while not sim.over:
			var seated := sim.at_desk >= 0
			sim.step()
			for e in sim.events:
				if e.type == "dash": check(not seated, "nobody Dashes out of a chair")
				if e.type == "slam" and seated: caught += int(e.hit); check(e.hit, "a Surprise Bill can't miss somebody sitting down")
			sim.events.clear()
	check(caught > 20, "so Paperwork keeps him there for the Surprise Bills (%d)" % caught)
	var small := [at("subscription", 1, 0), at("subscription", 4, 0), at("collector", 1, 1)]
	check(total("insured_coins", small, {}, ins) == 0, "Insurance has nothing to do with Subscriptions or Debt Collectors")
	check(total("insured_coins", bill, {}, ins) > 60, "Insurance pays for Surprise Bills")
	var final := [at("bill", 1, 0).merged({"grade": 3}), at("bill", 7, 0).merged({"grade": 3})]
	check(total("insured_coins", final, {}, ins) == 0 and total("insurance_broken", final, {}, ins) > 0, "but not for a Final Demand")
	for i in 12:
		sim = FloorSim.new(); sim.moments = false
		sim.setup([at("bill", 1, 0), at("bill", 1, 1), at("bill", 1, 2), at("paperwork", 1, 0)], 400, i, FloorPlan.new(FORCED), {}, ins)
		var paid_for := 0
		while not sim.over and sim.room < 2:
			sim.step()
			for e in sim.events: if e.type == "covered": paid_for += 1
			sim.events.clear()
		check(paid_for == 1, "it pays one claim in a room (%d)" % paid_for)
	check(total("hustled", [at("loan", 0, 0)], {}, hus) > 40, "a Side Hustle earns coins")
	check(total("hustles_stopped", [at("loan", 0, 0), at("collector", 0, 1), at("collector", 1, 0)], {}, hus) > 4 and total("hustles_stopped", [at("loan", 0, 0), at("subscription", 0, 1)], {}, hus) == 0, "a Debt Collector takes the wages from a Side Hustle")
	var fixed := [at("subscription", 1, 0), at("subscription", 7, 0)]
	sim = FloorSim.new(); sim.setup(fixed, 400, 3, FloorPlan.new(FORCED), {}, stk)
	check(sim.can("strike"), "he can go on Strike")
	sim.debt = 2.0
	check(not sim.can("strike"), "but nobody in Debt can afford to")
	check(total("earned", [at("loan", 0, 0), at("bill", 4, 0)]) > total("earned", [at("bill", 4, 0), at("loan", 8, 0)]), "Debt makes later charges bigger, so Loan Offer works best early")

## Says yes or no to every parcel, whatever he'd have done himself.
class Shopper extends SubjectBrain:
	var yes := true
	func parcel(sim: FloorSim) -> int: return -1 if sim.parcel.t < sim.parcel.long else int(yes)

## An attempt where he's offered one thing in one room, and buys it or doesn't. `each` is called after every step.
func boxed(id: String, layout: Array, coins: int, sd: int, yes := true, cell := 1, yours := {}, each := Callable()) -> FloorSim:
	var sim := FloorSim.new()
	sim.moments = false
	sim.parcels = [Parcels.box(id, cell, 1)]
	sim.setup(layout, coins, sd, FloorPlan.new(FORCED), yours)
	var him := Shopper.new()
	him.rng.seed = sd
	him.yes = yes
	sim.brain = him
	while not sim.over and sim.t < 300.0:
		sim.step()
		if each.is_valid(): each.call(sim)
		sim.events.clear()
	return sim

## The boxes from Alas.
func parcels() -> void:
	# How many, where, and what.
	var rng := RandomNumberGenerator.new(); rng.seed = 11
	var plan := FloorPlan.new(FORCED)
	var seen := {}
	var how_many := [0, 0, 0]
	var last := []
	for i in 600:
		var a := 1 + i % 12
		var out := Parcels.deliver(plan, a, rng, last)
		check(out.size() <= 2, "never more than two parcels in the building")
		how_many[out.size()] += 1
		for p in out:
			seen[p.id] = true
			check(p.cell in [1, 4, 7], "a parcel is always in a room he can get to, and never the first or the last")
			check(not last.has(p.id), "nothing comes two tries running")
			check(p.price == roundi(Parcels.ALL[p.id].price * pow(1.1, a - 1)), "a parcel goes up 10% a try, like everything else")
			check(Parcels.text(p.id, p.n).length() <= 64 and not Parcels.text(p.id, p.n).contains("%") and Parcels.ALL[p.id].name.length() <= 18, "%s fits on its label" % p.id)
		if out.size() == 2: check(out[0].cell != out[1].cell and out[0].id != out[1].id, "two different parcels in two different rooms")
		last = out.map(func(p): return p.id)
	check(seen.size() == Parcels.ALL.size() and how_many.min() > 60, "every parcel turns up, and some days there are none (%s)" % [how_many])
	for i in 200:
		for p in Parcels.deliver(FloorPlan.new(), 2, rng, [], 2, [at("bill", 4, 0), at("tax", 6, 0)]):
			check(p.id != "phones", "no Headphones while there's nothing to hear")
			if p.id == "cutout": check(p.cell in [4, 6], "the Cut-Out comes to a room with traps in it")
	for id in Parcels.ALL: check(not PowerUps.THEIRS.has(id) and not PowerUps.THEIRS.values().any(func(q): return q.name == Parcels.ALL[id].name), "%s isn't one of his power-ups" % id)

	# Buying one: what it says is what he pays, you get it, and nothing moves while he makes up his mind.
	var traps := [at("subscription", 1, 0), at("bill", 1, 1), at("bill", 4, 0), at("collector", 4, 1), at("paperwork", 7, 0), at("bill", 7, 1)]
	for id in Parcels.ALL:
		for yes in [true, false]:
			var seen_at := {"t": -1.0, "steps": 0, "over": {}, "was": 0, "now": 0}
			var sim := boxed(id, traps, 300, 4, yes, 1, {"time": 1}, func(s: FloorSim):
				for e in s.events:
					if e.type == "parcel_over":
						seen_at.over = e
						seen_at.now = s.coins
				if s.deciding():
					if seen_at.steps == 0: seen_at.merge({"t": s.t, "was": s.coins, "clock": s.clock, "x": s.x, "tools": s.tools.duplicate(true)}, true)
					seen_at.steps += 1
					check(s.t == seen_at.t and s.clock == seen_at.clock and s.x == seen_at.x and s.coins == seen_at.was and s.tools == seen_at.tools, "time stands still while he reads the label"))
			check(absf(seen_at.steps * FloorSim.STEP - Parcels.READS) < 0.1, "he takes %.1f seconds over it (%.1f)" % [Parcels.READS, seen_at.steps * FloorSim.STEP])
			var cost: int = Parcels.price(id, 1)
			check(seen_at.over.bought == yes and seen_at.over.price == cost and seen_at.now == seen_at.was - (cost if yes else 0), "%s costs exactly what it says" % id)
			check(sim.spent == (cost if yes else 0) and sim.boxed.has(id) == yes and sim.parcels[0].state == ("bought" if yes else "left"), "and he's got it, or he hasn't")
			check(sim.earned() == sim.fee_taken + sim.spent - sim.invoiced + sim.tools.reduce(func(sum, t): return sum + t.taken, 0), "what he spends on it goes to the Company")
			check(300 + sim.found == sim.coins + sim.paid + sim.fee_taken + sim.spent + sim.tools.reduce(func(sum, t): return sum + t.taken, 0), "and no coin appears or vanishes with %s" % id)
	for id in Parcels.ALL.keys() + ["leave", "short"]:
		check(Story.SAYS.has("box_" + id) and Story.SAYS["box_" + id].size() == 3, "he's got something to say about %s at any age" % id)
	check(Parcels.ALL.keys().all(func(id): return Parcels.WHY.has(id)), "and there's a reason for having every one")
	# He needs the money on him, and a coin over.
	for coins in [Parcels.price("hat", 1), Parcels.price("hat", 1) + 1]:
		var s := boxed("hat", [], coins, 1)
		check(s.spent == (0 if coins == Parcels.price("hat", 1) else coins - 1) and s.coins + s.paid == coins - s.spent, "he can only buy with what he's got (%d)" % coins)

	# Each one does what it does in real life.
	var big := [at("bill", 4, 0), at("bill", 4, 1), at("bill", 7, 0), at("subscription", 1, 0), at("subscription", 7, 1)]
	var without := 0; var wrapped := 0; var halved := 0
	for i in 12:
		without += boxed("wrap", big, 400, i, false).lost_all
		var w := boxed("wrap", big, 400, i)
		wrapped += w.lost_all
		check(w.wrap == 0, "the Bubble Wrap runs out")
		halved += boxed("hat", big, 400, i).lost_all
	check(absf((without - wrapped) / 12.0 - Parcels.number("wrap", 1)) < 9.0, "Bubble Wrap takes about its %d coins for him (%.0f)" % [Parcels.number("wrap", 1), (without - wrapped) / 12.0])
	check(absf(halved / float(without) - 0.5) < 0.08, "a Bowler Hat halves every charge (%.2f)" % (halved / float(without)))
	var fused := {"on": 0.0, "hit": 0}
	boxed("heater", big, 400, 2, true, 1, {}, func(s: FloorSim):
		if s.fuse > 0.0:
			fused.on += FloorSim.STEP
			for e in s.events: if e.type == "take": fused.hit += 1)
	check(absf(fused.on - Parcels.ALL.heater.n) < 0.1 and fused.hit == 0, "a Space Heater kills every trap for exactly %d seconds (%.1f, %d charges)" % [Parcels.ALL.heater.n, fused.on, fused.hit])
	var decoyed := {"here": 0, "works": 0, "after": 0}
	for i in 6: boxed("cutout", [at("bill", 1, 0), at("paperwork", 1, 1), at("collector", 1, 2), at("subscription", 4, 0)], 400, i, true, 1, {}, func(s: FloorSim):
		for e in s.events:
			if e.type in ["take", "sit"] and s.boxed.has("cutout") and s.room == 1: decoyed.here += 1
			if e.type == "parcel_works": decoyed.works += 1
			if e.type == "take" and s.room == 2: decoyed.after += 1)
	check(decoyed.here == 0 and decoyed.works > 6 and decoyed.after > 6, "the traps in that room go for the Cut-Out, and the next room's don't (%s)" % decoyed)
	for i in 6:
		var pig := {"most": 0, "low": 999, "smashed": 0}
		var s := boxed("pig", [at("bill", 1, 0), at("bill", 1, 1), at("bill", 4, 0), at("bill", 4, 1), at("tax", 4, 2), at("bill", 7, 0), at("bill", 7, 1), at("bill", 7, 2)], 60, i, true, 1, {"time": 1}, func(q: FloorSim):
			pig.most = maxi(pig.most, q.pig)
			if q.pig > 0: pig.low = mini(pig.low, q.coins)
			for e in q.events: if e.type == "parcel_works": pig.smashed = e.n)
		check(pig.most > 10 and pig.low >= pig.most and pig.smashed == pig.most and s.end == "short" and s._fed >= 1, "what's in the Piggy Bank gets to the paywall (%s)" % pig)
	var slow := [at("paperwork", 1, 0), at("paperwork", 4, 0), at("paperwork", 7, 0)]
	var s := boxed("knit", slow, 200, 3)
	check(s.knitted >= 36 and s.knitted < 60, "Paperwork pays him while he knits (%d)" % s.knitted)
	check(boxed("knit", [], 200, 3).knitted < 16, "and there isn't much in it if nothing keeps him waiting (%d)" % boxed("knit", [], 200, 3).knitted)
	s = boxed("cream", traps, 200, 3)
	check(s.years_now() == 0 and boxed("cream", traps, 200, 3, false).years_now() >= 2, "nobody gets older with Anti-Ageing Cream on")
	s = boxed("cream", [], 200, 3); s = FloorSim.new(); s.moments = false; s.parcels = [Parcels.box("cream", 1, 1)]; s.setup([], 60, 3, FloorPlan.new(FORCED)); var him := Shopper.new(); s.brain = him
	while not s.boxed.has("cream"): s.step()
	var years := s.years_now()
	fleece(s)
	check(s.end == "broke" and s.years_now() == years and s.extra.is_empty(), "not even from financial stress")
	s = boxed("phones", [at("paperwork", 1, 0), at("collector", 1, 1), at("paperwork", 7, 0), at("collector", 4, 0)], 200, 3)
	check(s.sat == 0.0 and s.tools.all(func(t): return t.taken == 0), "nobody can call him over with Headphones on")
	s = boxed("invoice", [at("subscription", 1, 0), at("subscription", 4, 0)], 200, 3)
	var hits := s.tools.reduce(func(sum, t): return sum + t.taken, 0) as int
	check(s.invoiced == hits * 2 and s.earned() == Parcels.price("invoice", 1) - hits, "a Subscription costs you money once he's sending Invoices (%d charges)" % hits)

	# In a run: nobody's first try, always on the second, new ones every try, and nothing carried over.
	var was_runs := Records.runs
	Records.runs = 0
	for i in 20:
		var run := RunState.new(900 + i)
		run.restock()
		check(run.parcels.is_empty(), "no parcels on the very first try there is")
		var sim := run.start_attempt(i); sim.run_to_end(); run.finish_attempt(sim); run.restock()
		check(run.parcels.size() == 1, "and always one on the next")
	Records.runs = 3
	var run := RunState.new(77)
	var before := []
	for i in 6:
		run.restock()
		check(run.parcels.size() <= 2 and run.parcels.all(func(p): return p.state == "waiting" and not before.has(p.id)), "new parcels every try")
		check(run.plan.boxes == run.parcels.map(func(p): return p.cell), "and he can see them from the door")
		var held: Array = run.parcels.duplicate(true)
		run.rerun()
		check(run.parcels == held, "New numbers don't change them")
		before = run.parcels.map(func(p): return p.id)
		var sim := run.start_attempt(50 + i)
		check(sim.boxed.is_empty() and sim.wrap == 0 and sim.pig == 0, "nothing is left of last time's")
		sim.run_to_end()
		check(run.parcels.all(func(p): return p.state == "waiting"), "a walk leaves the run's own list alone")
		var purse: int = run.money
		run.finish_attempt(sim)
		check(run.money == maxi(0, purse + sim.earned()) and run.result.spent == sim.spent, "his parcels are your money")
	Records.runs = was_runs
	# A bait: he'd sooner go through a door with a box behind it.
	var open := FloorPlan.new()
	check(open.exit_odds([], 0) == [0.5, 0.5], "two empty rooms look the same")
	open.boxes = [3]
	check(open.exit_odds([at("bill", 3, 0)], 0) == [1.0 - Defs.GIFT_PULL, Defs.GIFT_PULL], "but he'll go out of his way for a parcel")
	check(FloorPlan.new([], "blind").exit_odds([], 0) == [0.5, 0.5], "if he can see it")

	# What the computer does: it buys some and leaves some, for reasons, and never with money he hasn't got.
	var tally := {"bought": 0, "left": 0, "short": 0}
	var whys := {}
	for i in 240:
		var id: String = Parcels.ALL.keys()[i % Parcels.ALL.size()]
		var lay := []
		for r in [1, 4, 7]: for q in 3: if rng.randf() < 0.5: lay.append(at(Defs.TOOL_ORDER[rng.randi_range(0, 8)], r, q))
		var sim := play(lay, rng.randi_range(12, 110), i, {}, {}, FORCED, [Parcels.box(id, [1, 4, 7][i % 3], 1)])
		if sim.parcels[0].state == "waiting": continue
		tally["bought" if sim.spent > 0 else "left"] += 1
	check(tally.bought > 40 and tally.left > 40, "he buys some and leaves some (%s)" % tally)

## Rare traps, and what the generator says about them.
func loot() -> void:
	# The number says it all: how rare it is, and which trap. A number that ends in 0 is the floor's own.
	for dept in Defs.DEPTS.size():
		var seen := [0, 0, 0, 0]
		var kinds := {}
		var best := {}
		for n in 1000:
			var kind := Defs.kind_of(n, dept)
			seen[Defs.grade_of(n)] += 1
			kinds[kind] = kinds.get(kind, 0) + 1
			if Defs.grade_of(n) == 3: best[kind] = true
			check(kind == (Defs.SPECIALS[dept] if n % 10 == 0 else Defs.TOOL_ORDER[n % 10 - 1]), "the last figure of %d says which trap it is" % n)
		check(seen == [750, 190, 50, 10] and kinds.size() == 10 and best.size() == 10 and kinds.values().all(func(k): return k == 100), "three in four are common, one in a hundred is legendary, and every trap is as likely (%s)" % [seen])
		check(Defs.SPECIALS.all(func(kind): return kinds.has(kind) == (kind == Defs.SPECIALS[dept])) and Defs.TOOLS[Defs.SPECIALS[dept]].floor == Defs.DEPTS[dept].name, "%s has one trap of its own, and nobody else's" % Defs.DEPTS[dept].name)
	var run := RunState.new(4)
	check(run.restock() and run.stock.map(func(s): return s.n) == Defs.FIRST_HAND and not run.restock(), "the first day anyone plays has the same four numbers, and it only runs once a day")
	run.money = 500
	var purse := run.money
	check(run.buy_stock(1, Vector2i(0, 0)) and not run.buy_stock(1, Vector2i(1, 0)) and run.stock[1].sold and run.layout.size() == 1, "each number is one trap")
	run.move(0, Vector2i(4, 1))
	check(run.layout[0].room == 4 and run.layout[0].slot == 1 and run.money == purse - Defs.TOOLS[run.layout[0].kind].price, "moving one's free")
	run.buy_stock(0, Vector2i(1, 0))
	run.move(0, Vector2i(1, 0))
	check(run.placed_at(Vector2i(1, 0)) == 0 and run.placed_at(Vector2i(4, 1)) == 1, "and if there's one there already they swap")
	run.sell(0); run.sell(0)
	check(run.money == purse and run.stock.all(func(s): return not s.sold), "you get back what you paid, and today's are still there to buy")
	var first := run.rerun_cost()
	check(run.rerun() and run.money == purse - first and run.rerun_cost() > first and run.stock.size() == Defs.HAND, "running it again costs money, and then more")
	run.money = 3
	check(not run.rerun() and not run.buy_stock(0, Vector2i(0, 0)) and run.money == 3, "and not if you haven't got it")
	run.money = 500
	run.buy_stock(2, Vector2i(5, 0))
	var sim := begin(run, 3); sim.coins = 30; sim.run_to_end(); run.finish_attempt(sim)
	check(run.stock.is_empty() and run.reruns == 0 and run.rerun_cost() == first and run.layout.size() == 1, "tomorrow there are new ones, and what you've built is still there")
	var best := 0
	for i in 400:
		run.stock.clear(); run.restock()
		var ns := run.stock.map(func(s): return s.n)
		check(ns.all(func(n): return ns.count(n) == 1 and n != run.layout[0].n), "four different numbers, and none you've already got")
		best += ns.filter(func(n): return n >= 990).size()
	check(best >= 6 and best <= 30, "a legendary turns up about once in a hundred (%d in 1600)" % best)
	# What a better one does.
	for kind in ["subscription", "bill", "collector"]:
		var one := total("earned", [at(kind, 1, 0), at(kind, 7, 0)])
		for grade in [1, 2]: check(absf(total("earned", [at(kind, 1, 0).merged({"grade": grade}), at(kind, 7, 0).merged({"grade": grade})]) / one - Defs.GRADE_STRENGTH[grade]) < 0.25, "a %s %s takes %d times as much" % [PowerUps.RARITY[grade].name, kind, Defs.GRADE_STRENGTH[grade]])
	var sat := func(grade: int, ups := {}) -> float:
		var s := FloorSim.new(); s.moments = false
		s.setup([at("paperwork", 1, 0).merged({"grade": grade})], 400, 3, FloorPlan.new(FORCED), ups)
		var n := 0
		while not s.over: s.step(); n += int(s.at_desk >= 0)
		return n * FloorSim.STEP
	check(absf(sat.call(0) - Defs.DESK_TIME) < 0.1 and absf(sat.call(1) - 2 * Defs.DESK_TIME) < 0.1 and absf(sat.call(3) - 5 * Defs.DESK_TIME) < 0.1, "he sits there as long as the form is (%.1f, %.1f and %.1f s)" % [sat.call(0), sat.call(1), sat.call(3)])
	check(absf(sat.call(0, {"red_tape": 1}) - 2 * Defs.DESK_TIME) < 0.1 and absf(sat.call(0, {"red_tape": 2}) - 4 * Defs.DESK_TIME) < 0.1, "and Red Tape doubles it, and doubles it again")
	# The number on the Loan Offer is what it does.
	sim = FloorSim.new(); sim.debt = 9.0
	sim.setup([at("bill", 1, 0)], 4000, 3, FloorPlan.new())
	sim.hours = 2
	sim._charge(sim.tools[0], 100.0, true)
	check(sim.tools[0].taken == int(100.0 * (1.0 + sim.owing())) and absf(sim.tools[0].lent - sim.tools[0].taken * sim.owing() / (1.0 + sim.owing())) < 1.0, "+%d%% on the sign is %d%% on the bill" % [roundi(sim.owing() * 100), roundi(sim.owing() * 100)])
	var grew := FloorSim.new()
	grew.setup([], 90, 3, FloorPlan.new(), {"compound": 2}); grew.debt = 9.0
	var was := grew.owing()
	while grew.room < 1: grew.step()
	check(absf(grew.owing() / was - 1.5) < 0.01, "Compound Interest puts it up by half at a door, like it says")
	# The legendary ones have a trick of their own.
	var clingy := FloorSim.new(); clingy.moments = false
	clingy.setup([at("subscription", 1, 0).merged({"grade": 3})], 900, 3, FloorPlan.new(FORCED))
	while clingy.room < 3: clingy.step()
	var by_then: int = clingy.tools[0].taken
	while clingy.room < 4: clingy.step()
	check(clingy.tools[0].taken > by_then + 8, "a Lifetime Membership goes on for ever")
	var office := FloorSim.new(); office.moments = false
	office.setup([at("collector", 0, 0).merged({"grade": 3})], 900, 3, FloorPlan.new(FORCED))
	while office.room < 4: office.step()
	check(office.tools[0].following, "Head Office rings him wherever he goes")
	# Notes about traps you haven't got aren't worth printing.
	for i in 60:
		run = RunState.new(i); run.attempt = 5
		check(run.deal().all(func(id): return not PowerUps.YOURS[id].has("needs_trap")), "no note is about a trap you don't own")
	# When you're him nothing's written down.
	Records.clear()
	Records.path = "user://test_staged.cfg"
	run = RunState.new(9); run.staged = true
	var foe := Manager.new(3, 1)
	for i in 6:
		foe.set_up(run)
		sim = begin(run, i); sim.run_to_end(); run.finish_attempt(sim)
		if run.pending_draw:
			var three: Array = run.deal_theirs().cards
			check(not three.has("smarts"), "nobody gives you a thing that only helps him")
			run.take(three[0]); foe.draft(run)
	check(run.attempt == 7 and run.yours.size() > 0 and not FileAccess.file_exists("user://test_staged_run.cfg") and not FileAccess.file_exists("user://test_staged.cfg") and Records.seen.is_empty() and Records.given.is_empty() and Records.printed.is_empty() and Records.letters.is_empty() and Records.told.is_empty(), "a run where you're him leaves nothing behind")
	Records.path = ""

## How much longer paperwork keeps him with this many Red Tapes, as a share of a normal walk.
func _taped(copies: int) -> float: return 1.0 / play([], 5, 1, {"red_tape": copies}).red_tape(0.6) - 1.0

## Every power-up has to change something in the direction its card promises.
## How many lines this takes up on a card.
func lines(font: Font, words: String, width: float, size: int) -> int:
	var tall := func(s: String) -> float: return font.get_multiline_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, width, size).y
	return 1 + roundi((tall.call(words) - tall.call("A")) / (tall.call("A\nA") - tall.call("A")))

## What a card says has to stop before whoever signed it, however many of them you've got: three lines on one of his, four on a note.
func words_fit() -> void:
	var lost := {"tag": 20.0, "cloth": 24.0, "ticket": 26.0, "badge": 12.0, "torn": 9.0}      # what the kind of paper takes off each line (see GiftCard.face)
	for id in PowerUps.THEIRS:
		var width: float = Press.HIS.x - 93.0 - lost.get(GiftCard.SHAPES.get(id, "torn"), 0.0)
		for n in PowerUps.THEIRS[id].max:
			var words := PowerUps.words(id, n)
			check(lines(Look.body, words, width, 14) <= 3, "his card runs over its signature: %s" % words)
	for id in PowerUps.YOURS:
		var d: Dictionary = PowerUps.YOURS[id]
		for n in d.max:
			var words: String = PowerUps.words(id, n) + (" " + d.small if d.has("small") else "")
			check(lines(Look.close, words, 168.0 if d.rarity == PowerUps.MERGER else 182.0, 14) <= 4, "a note runs over its signature: %s" % words)

func power_ups() -> void:
	words_fit()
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
		"master_key": ["t", [], -1], "credit": ["earned", sub, -1],
		"branch": ["earned", [at("subscription", 3, 0), at("bill", 5, 0)], 1], "global": ["earned", [at("subscription", 6, 0), at("collector", 2, 0)], 1],
		"reflexes": ["dodged", bills, 1], "limit": ["earned", sub, -1], "cash_back": ["found", sub, 1],
		"insurance": ["earned", bill, -1], "hustle": ["hustled", debt, 1], "strike": ["earned", sub, -1], "walkout": ["earned", mix, -1, {"strike": 1}],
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
	var warned := RunState.new(4)
	for i in 16:
		warned = RunState.new(4)
		warned.money = 900
		warned.buy("tax", Vector2i(1, 0)); warned.buy("paperwork", Vector2i(3, 0)); warned.buy("bill", Vector2i(3, 1), 1)
		warned.sore = ["tax", "bill"][i % 2]
		warned.take("bea")
		var walk := warned.start_attempt(i)
		walk.coins = 200; walk.run_to_end()
		check(walk.path[1] == [3, 1][i % 2], "Bea's told him about the %s, so he goes the other way, however it looks" % warned.sore)
		warned.finish_attempt(walk)
		check(walk.tools.all(func(q): return q.taken <= walk.tools.filter(func(w): return w.kind == warned.sore).map(func(w): return w.taken).max()) if warned.sore != "" else walk.tools.all(func(q): return q.taken == 0), "the next one he hears about is the one that took most off him")
	warned = RunState.new(4)
	warned.money = 900
	warned.buy("tax", Vector2i(1, 0)); warned.buy("paperwork", Vector2i(3, 0))
	warned.sore = "tax"; warned.take("bea")
	check(warned.plan.exit_odds(warned.layout, 0) == [0.0, 1.0] and warned.ghosts().run.practice(1).plan.exit_odds(warned.layout, 0) == [0.0, 1.0] and Story.bea(warned).contains("with Income Tax"), "the marks on the doors know it, and so do the practice men, and you're told")
	warned = RunState.new(4)
	warned.money = 900
	warned.buy("camera", Vector2i(1, 0)); warned.buy("subscription", Vector2i(1, 1)); warned.buy("bill", Vector2i(3, 0))
	check(warned.plan.exit_odds(warned.layout, 0)[0] > 0.5, "a Speed Camera and a Subscription look cheaper than one Surprise Bill")
	warned.take("glasses")
	check(warned.plan.exit_odds(warned.layout, 0)[0] < 0.5 and warned.ghosts().run.practice(1).plan.glasses, "until he's got his glasses on")
	warned = RunState.new(4)
	warned.money = 900
	warned.buy("tax", Vector2i(1, 0)); warned.buy("paperwork", Vector2i(3, 0))
	warned.sore = "tax"; warned.take("bea")
	warned.sell(0)
	check(warned.plan.exit_odds(warned.layout, 0) != [0.0, 1.0], "sell it and he's got nothing to go round")
	# The ones that are about the clock. It runs for as long as he's here, and anything that slows him down gives it longer.
	var years := func(yours := {}, coins := 58, layout := []) -> FloorSim: return play(layout, coins, 3, yours)
	var short: FloorSim = years.call()
	check(short.end == "short" and absf(short.clock - short.t / Defs.YEAR) < 0.001 and short.years_now() == int(short.t / Defs.YEAR) and short.years_now() >= 2, "a year goes by every %d seconds he's in there (%.1f s, %.2f years)" % [Defs.YEAR, short.t, short.clock])
	check(total("t", [at("paperwork", 1, 0), at("paperwork", 4, 0), at("paperwork", 7, 0)]) > total("t", []) * 1.15 and total("clock", [at("paperwork", 1, 0), at("paperwork", 4, 0), at("paperwork", 7, 0)], {"red_tape": 1}) > total("clock", [], {"red_tape": 1}) * 1.3, "Paperwork uses up more of his life, and Red Tape a lot more")
	var rounded: FloorSim = years.call({"rounding": 1})
	check(rounded.years_now() == short.years_now() + 1 and rounded.clock == rounded.years_now() and rounded.extra == {"rounding": 1}, "Rounding Up finishes the year he's in")
	check(years.call({"rounding": 2}).years_now() == short.years_now() + 2, "and then another")
	check(years.call({"sunk": 2}).years_now() == short.years_now() + 2 and years.call({"sunk": 2}).extra == {"sunk": 2}, "Sunk Cost charges him for paying and not getting through")
	check(play([], 400, 3, {"rounding": 2, "sunk": 3}).extra.is_empty(), "but nothing's added if he gets through")
	var owing := play([at("loan", 0, 0)], 58, 3, {"deferred": 1}, {}, FORCED)
	check(owing.clock > owing.t / Defs.YEAR * 1.6 and years.call({"deferred": 1}).clock == short.clock, "Sleepless Nights runs the clock twice as fast once he owes you something")
	var hard := []
	for r in [0, 1, 4, 7, 8]: for i in 2: hard.append(at("bill", r, i))
	check(play(hard, 30, 3, {}, {}, FORCED).end == "broke" and play(hard, 30, 3, {"goodwill": 1}, {}, FORCED).paid == 8, "Goodwill Gesture gets him to the paywall with 8 coins")
	check(play([], 40, 3, {"postage": 1}).earned() == 40 and play([], 40, 3).earned() == 0, "Commission pays you what he pays the paywall")
	check(absf(play([], 400, 1).red_tape(0.6) - 0.6) < 0.001 and _taped(1) > 1.33 / 1.0 and absf(_taped(2) - 4.0 * 2.0 / 3.0) < 0.01 and absf(_taped(3) - 8.0 * 2.0 / 3.0) < 0.01, "Red Tape doubles the wait, and doubles it again")
	var lucky := 0
	for i in 60:
		var card := play(sub, 8, i, {}, {"cards": 1}, FORCED)
		check(card.carded and (card.found > 0) == (card.paid > 0 or card.earned() > 8), "a Book of Scratch Cards always has one left")
		lucky += int(card.found > 0)
	check(absf(lucky / 60.0 - Defs.CARD_WIN) < 0.18, "about one in three wins (%d of 60)" % lucky)
	var covered := ["rounding", "goodwill", "postage", "sunk", "rock_bottom", "fund", "cards", "deferred", "important", "shrinkflation", "discount", "terms", "loophole", "smarts", "bea", "glasses", "toll", "service", "lock", "raise",
		"rent_rise", "doomscroll", "inflation", "wage_freeze", "inheritance", "burnout"]      # these are in on_him()
	for id in PowerUps.YOURS.keys() + PowerUps.THEIRS.keys(): check(cases.has(id) or covered.has(id), "%s has a check" % id)
	for id in PowerUps.YOURS.keys() + PowerUps.THEIRS.keys():
		var said := range(PowerUps.info(id).max).map(func(i): return PowerUps.words(id, i))
		check(said.all(func(x): return (said.count(x) == 1 or not PowerUps.info(id).has("n")) and not x.contains("%d") and not x.contains("%s")), "every copy of %s says what they come to (%s)" % [id, said])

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

## The mark on a door: which one you'd want him to take, and whether he'd take it anyway.
func wants() -> void:
	var run := RunState.new(7)
	run.money = 9000
	run.parcels = []
	run.plan.boxes = []
	run.buy("paperwork", Vector2i(1, 0)); run.buy("subscription", Vector2i(1, 1), 1)      # looks cheaper than it is
	run.buy("tax", Vector2i(3, 0)); run.buy("bill", Vector2i(3, 1))                        # and the other way round
	run.layout[1].grade = 0
	var s := run.scout()
	check(not s.go(10) and s.go(1000000), "a scout can be sent a bit at a time")
	var first: Dictionary = s.forks()[0]
	check(first.from == 0 and first.doors == [1, 3] and first.likes == 1, "he goes for the door that looks cheaper")
	Records.clear()
	var told := RunState.new(8)
	told.attempt = 2
	told.money = 500
	told.buy("bill", Vector2i(1, 0))
	check(Story.hint(told).begins_with("His feet are"), "with a trap down, you're told what the marks on the doors are")
	check(s.forks().all(func(f): return f.want == -1 or f.want in f.doors) and s.forks().size() == 4, "one answer for every fork he could come to")
	var marked := 0
	for i in 60:
		var it := RunState.new(i)
		it.money = 900
		Manager.new(i, 1).set_up(it)
		var seed_it := 50 + i
		var sim := it.start_attempt(seed_it)
		var plain := it.practice(seed_it)
		check(sim.scouting and not plain.scouting, "only the man you're watching has somebody sent ahead of him")
		while not sim.over and sim.t < 300.0:
			sim.step()
			if sim.look_t > 0.0 and sim.next_cell < 0: check(sim._scout == null and (sim.want == -1 or sim.want in sim.plan.ways(sim.cell)), "you know which door you want by the time he stops to look")
			for e in sim.events:
				if e.type == "choose":
					marked += int(e.want >= 0)
					check(e.got == (e.cell == e.want) and (not e.fooled or e.got and e.cell == sim.likes), "and it says whether you got it")
				if e.type == "room": check(sim.want == -1 or sim.want in sim.plan.ways(sim.cell), "the mark comes down when he's through the door")
			sim.events.clear()
		plain.run_to_end()
		check([sim.end, sim.coins, sim.t, sim.path, sim.paid] == [plain.end, plain.coins, plain.t, plain.path, plain.paid], "knowing which door you want changes nothing")
		check(sim.doors_won <= sim.doors_met and sim.doors_met <= 3 + 3 * int(sim._queued), "he comes to three forks at most")
	check(marked > 20, "some of them matter (%d)" % marked)
	var him := RunState.new(3)
	him.staged = true
	him.money = 900
	Manager.new(3, 2).set_up(him)
	var you := him.start_attempt(5)
	while not you.over and you.t < 300.0:
		you.step()
		if you.want >= 0: break
	check(you.want == -1, "if you're him, nobody tells you which one it is")
	# Nobody who's playing should have to stand and watch a clock for 48 seconds.
	var bought := {true: [], false: []}
	for kind in [true, false]:
		for i in 12:
			var it := RunState.new(i)
			it.restock()
			it.money = 900
			it.stock = [990, 950, 700, 100].map(func(n): return {"n": n, "sold": false}) as Array
			var foe := Manager.against_you(i) if kind else Manager.new(i, 1)
			foe._spend(it)
			for t in it.layout: if t.kind == "clock": bought[kind].append(Defs.SHIFT * Defs.strength("clock", t.grade))
	check(bought[true].size() > 5 and bought[true].max() <= Manager.LONGEST and bought[false].max() == 48.0, "against you it only buys short Time Clocks (%s)" % [bought[true].max()])
	check(Manager.against_you(1).too_long(2.0, 1) and not Manager.against_you(1).too_long(1.0, 1), "and Red Tape counts")
	for d in Defs.DEPTS.size():
		for c in range(1, 8): check(Defs.ROOMS_ON[d][c].name.length() <= 14 and Defs.ROOMS_ON[d][c].the.length() > 3, "room %d on floor %d has a short name" % [c, d])
	check(Story.in_room(0, 1) == "the canteen" and Story.in_room(0, 7) == "Accounts" and Story.in_room(3, 8) == "the last room", "and they read properly in a sentence")

func whole_run() -> void:
	Records.letters = []
	var run := RunState.new()
	var purse := run.money
	var rng := RandomNumberGenerator.new(); rng.seed = 3
	run.restock()
	for i in 200:      # buy, sell and move at random; it must never make or lose money
		if run.layout.size() > 0 and rng.randf() < 0.2: run.move(rng.randi_range(0, run.layout.size() - 1), Vector2i(rng.randi_range(0, 8), rng.randi_range(0, 1)))
		elif rng.randf() < 0.3: run.buy_stock(rng.randi_range(0, 3), Vector2i(rng.randi_range(0, 8), rng.randi_range(0, 1)))
		elif run.layout.size() > 0 and rng.randf() < 0.45: run.sell(rng.randi_range(0, run.layout.size() - 1))
		else: run.buy(Defs.TOOL_ORDER[rng.randi_range(0, 8)], Vector2i(rng.randi_range(0, 8), rng.randi_range(0, 1)))
		check(run.money >= 0, "you can't spend what you don't have")
	while run.layout.size() > 0: run.sell(0)
	check(run.money == purse, "selling everything returns every coin")
	run = RunState.new(1)
	var sim := begin(run, 1); sim.coins = 20; sim.run_to_end(); run.finish_attempt(sim)
	check(run.in_gate == 20 and run.age() == Defs.START_AGE + int(sim.t / Defs.YEAR) and run.floor_no == 0, "coins stay in the gate, and a failed attempt ages him")
	check(run.result.end == "short" and run.result.headline == "55 short", "and the report says how close he came")
	run.take("service"); run.take("raise")
	check(run.coins() == Defs.wage(1) + 10, "Birthday Money adds coins")
	sim = begin(run, 1)
	check(sim.paid == 20, "the next attempt starts with those coins in the gate")
	sim.coins = 10; sim.run_to_end(); purse = run.money; run.finish_attempt(sim)
	check(run.in_gate == 22 and run.money == purse + 8, "Service Fee takes 8 back out of the gate")
	run.buy("bill", Vector2i(0, 0)); purse = run.money
	sim = begin(run, 1); sim.coins = 300; sim.run_to_end(); run.finish_attempt(sim)
	check(run.floor_no == 1 and run.in_gate == 0 and run.layout.size() == 1 and run.placed_at(Vector2i(0, 0)) == 0 and run.money == purse + sim.earned(), "a full gate sends him up, and your traps go with him")
	check(run.kept == sim.coins / 2 and run.coins() == Defs.wage(run.attempt - 1) + 10 + run.kept, "he keeps what he had left, for his first go upstairs")
	check(not run.result.letter.is_empty() and Records.letters.size() == 1, "and his letter's waiting for him on the other side")
	run.sell(0)
	sim = begin(run, 1); sim.coins = 900; sim.run_to_end(); run.finish_attempt(sim)
	check(not run.result.letter.is_empty() and Records.letters.size() == 2, "and there's another behind the next one")
	run.floor_no = 1; run.dept = 1; run._open_floor()
	run.take("toll")
	check(run.toll() == Defs.STAKES[1].toll + 20, "Price Increase raises the gate")
	run.take("lock")
	check(run.lock_door(Vector2i(0, 1)) and not run.lock_door(Vector2i(1, 2)), "Out of Order locks one door")

## The clock, his post, the ghosts and the press.
func attempts() -> void:
	Records.letters = []
	var run := RunState.new(2)
	check(run.subject() == Story.NO_NAME, "he has no name until you've read his post")
	var sim := begin(run, 4)
	var years := []
	var when := []
	while not sim.over:
		sim.step()
		if sim.coins > 60 or sim.t < 1.0: sim.coins = 60
		for e in sim.events: if e.type == "year": years.append(e.n); when.append(sim.t)
		sim.events.clear()
	check(sim.end == "short" and sim.short_by() == run.toll() - 60, "60 coins isn't enough for the first paywall")
	check(years == range(1, sim.years_now() + 1) and years.size() >= 2 and range(years.size()).all(func(i): return absf(when[i] - (i + 1) * Defs.YEAR) < 0.02), "the clock strikes once a year, on time (%s at %s)" % [years, when])
	check(run.money == Defs.BUDGET[0][0], "letting him in costs nothing")
	run.finish_attempt(sim)
	check(not run.result.climbed and run.result.years == years.size() and run.age() == 22 + years.size() and absf(run.part - (sim.t / Defs.YEAR - years.size())) < 0.001, "those years are gone, and the part of one he was in the middle of is kept")
	var before_part := run.part
	var next_one := begin(run, 4)
	check(next_one.clock == before_part and next_one.years_left == run.end_age - run.age(), "the clock picks up where it left off")
	next_one.coins = 60; next_one.run_to_end(); run.finish_attempt(next_one)
	check(absf(run.years + run.part - (sim.t + next_one.t) / Defs.YEAR) < 0.001, "so not a second of it goes missing")
	# He can run out of years anywhere, and that's the end of it.
	for place in ["walking", "paying"]:
		Records.held = 0; Records.runs = 0
		run = RunState.new(2); run.years = 47; run.part = 0.5 if place == "walking" else 0.0
		sim = begin(run, 4); sim.coins = 900; sim.toll = 9000
		if place == "paying": sim.clock = 0.9; sim.x = sim.gate_x(); sim.room = 4; sim.cell = 8; sim.path = [0, 1, 4, 7, 8]
		sim.run_to_end()
		var had := sim.coins
		run.finish_attempt(sim)
		check(sim.end == "old" and run.age() == 70 and run.won() and not run.pending_draw and had > 0 and run.result.years == 1 and run.result.headline == "He's 70", "he gets to 70 while he's %s, and stops there" % place)
		check((sim.paid > 0) == (place == "paying") and sim.t < Defs.YEAR + 0.1, "whatever he still had in his pocket (%s)" % place)
	Records.held = 0
	run = RunState.new(2); run.years = 47; run.take("rounding")
	sim = begin(run, 4); sim.coins = 5; sim.clock = 0.3; fleece(sim); run.finish_attempt(sim)
	check(run.won() and run.age() == 70 and sim.end == "broke", "and Rounding Up can be what does it")
	Records.held = 0; Records.runs = 0
	run = RunState.new(2)
	sim = begin(run, 4); sim.coins = 60; sim.run_to_end(); run.finish_attempt(sim)

	var g := run.ghosts()
	var before := range(Ghosts.COUNT).map(func(i): return str(g.play(i)))
	var slow := Ghosts.Slowly.new(g)
	var slowly := []
	while not slow.done(): slowly.append_array(slow.go(1000).map(func(out): return str(out)))
	check(slowly == before, "played a little at a time, as a web page has to, they end the same way")
	run.buy("bill", Vector2i(0, 0))
	check(range(Ghosts.COUNT).map(func(i): return str(g.play(i))) == before, "ghosts don't notice changes made after them")
	run.sell(0)
	var again := run.ghosts()
	check(range(Ghosts.COUNT).map(func(i): return str(again.play(i))) == before, "the same floor gives the same ghosts")
	run = RunState.new(2)
	sim = begin(run, 5); sim.coins = 300; sim.run_to_end(); run.finish_attempt(sim)
	check(sim.end == "through" and not run.result.letter.is_empty() and run.result.years == int(sim.t / Defs.YEAR) and run.subject() == Story.NAME, "he gets his letter when he gets through, and then you know his name")
	check(run.result.climbed and run.floor_no == 1 and run.kept == sim.coins / 2, "and he's upstairs, with half of what he had left")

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
		check(said[0].contains("15 seconds") and said[2].begins_with("He goes for the door") and said[3].begins_with("Every attempt you get four") and said[4].begins_with("The clock only runs") and said.filter(func(x): return x != "").all(func(x): return said.count(x) == 1), "one new thing at a time, and nothing twice (%s)" % [said])
	Records.clear()
	for i in 60:
		run = RunState.new(i); run.attempt = 2
		check(run.deal().all(func(id): return not PowerUps.NOT_FIRST.has(id)), "the first press only deals notes about things you've seen")

	run = RunState.new(3); run.pity = 2
	for id in run.deal_theirs().cards: check(PowerUps.THEIRS[id].rarity >= PowerUps.RARE, "sent home often enough, somebody gives him something good")

	# Only what he pays goes in his gate, however much you take off him and however full it is.
	run = RunState.new(3)
	sim = begin(run, 9); sim.coins = 60
	fleece(sim)
	run.finish_attempt(sim)
	check(run.in_gate == 0 and run.result.gate_now == 0, "you take everything and the gate gets nothing")
	run = RunState.new(3); run.in_gate = run.toll() - 4
	sim = begin(run, 9); sim.coins = 60
	fleece(sim)
	run.finish_attempt(sim)
	check(not run.result.climbed and run.floor_no == 0 and run.in_gate == run.toll() - 4, "and a nearly full gate stays exactly as full as he left it")
	run = RunState.new(3); run.take("sunk"); run.take("rounding")
	sim = begin(run, 9); sim.coins = 40; sim.run_to_end(); run.finish_attempt(sim)
	check(sim.end == "short" and run.part == 0.0 and run.result.sum.contains("%d on the clock, 1 for Sunk Cost and 1 for Rounding Up" % (run.result.years - 2)), "the report says where the extra years came from (%s)" % run.result.sum)

	# Why he takes what he takes, in the order he decides it.
	var bills := [at("bill", 0, 0), at("bill", 1, 0)]
	check(PowerUps.why(["raise", "strike", "glasses"], "strike", bills) == "It's the rarest of the three." and PowerUps.why(["raise", "reflexes", "glasses"], "reflexes", bills) == "He can dodge more of your Surprise Bills." and PowerUps.why(["raise", "insurance", "strike"], "insurance", bills) == "It pays for your Surprise Bills." and PowerUps.why(["raise", "reflexes", "glasses"], "raise", []) == "He liked the look of it.", "he can say why he took it")

	# Staff Discount, and never the same note twice running.
	run = RunState.new(4); run.money = 5000
	for i in 6: run.buy("bill", Vector2i(3 + i / 3, i % 3))
	run.take("discount"); run.take("discount")
	while run.layout.size() > 0: run.sell(0)
	check(run.money == 5000, "Staff Discount never costs you anything on what you've already bought (%d)" % run.money)
	run.buy("bill", Vector2i(3, 0))
	check(run.price("bill") == roundi(Defs.TOOLS.bill.price * 0.8) and PowerUps.words("discount", 1).contains("20%"), "and with two of them everything's 20% off, like it says")
	for i in 40:
		run.deal(); var turned_down := run.hand.slice(1); run.take(run.hand[0])
		if run.yours.size() < 8: check(run.deal().all(func(id): return not turned_down.has(id) or PowerUps.YOURS[id].rarity == PowerUps.MERGER), "a note you turned down doesn't come straight back (%s, then %s)" % [turned_down, run.hand])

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
	sim = begin(run, 9); sim.coins = 60
	fleece(sim)
	run.finish_attempt(sim)
	check(run.toll() == Defs.STAKES[0].toll + Defs.SHRINK, "Dynamic Pricing makes the paywall bigger when he doesn't get through")
	var waited := play([at("paperwork", 1, 0), at("paperwork", 3, 0), at("subscription", 4, 0)], 30, 5, {"red_tape": 2, "important": 1})
	check(waited.t > 40.0 and absf(waited.clock - (waited.t + waited.t - Defs.WAITING) / Defs.YEAR) < 0.01, "Your Call Is Important runs the clock twice as fast after half a minute")

	# The last attempt of a run you win.
	run = RunState.new(3); run.years = run.end_age - Defs.START_AGE - 1; run.in_gate = 20
	sim = begin(run, 9); sim.coins = 30; sim.clock = 0.0; sim.x = sim.gate_x(); sim.room = 4; sim.cell = 8; sim.run_to_end(); sim._tick(1.0); run.finish_attempt(sim)
	check(run.won() and run.result.gate_now == sim.paid and run.result.gate_now > 20 and run.result.short_by == run.toll() - sim.paid, "the last report counts what he put in")

	# Asking what happens next, halfway through.
	run = RunState.new(5); run.money = 900
	for r in [0, 1, 3, 4, 5, 7]: run.buy("bill", Vector2i(r, 0)); run.buy("subscription", Vector2i(r, 1))
	sim = begin(run, 6)
	while sim.room < 1 and not sim.over: sim.step()
	var here_now := str([sim.t, sim.x, sim.coins, sim.tools, sim.doors, sim.debt])
	var next_men := run.ghosts_from(sim)
	var played := range(Ghosts.COUNT).map(func(i): return next_men.play(i))
	check(here_now == str([sim.t, sim.x, sim.coins, sim.tools, sim.doors, sim.debt]) and played.all(func(p): return p.room >= 1 and p.right == (p.end != "through")), "asking how it will end doesn't touch the attempt you're watching")
	var men := func(ends: Array) -> Array: return ends.map(func(e): return {"end": e[0], "years": e[1], "right": e[0] != "through"})
	check(Story.ten(men.call([["broke", 2], ["short", 4], ["short", 5], ["through", 3]])) == "About 4 years older" and Story.ten(men.call([["broke", 0]])) == "He'll hardly be any older", "the line under the men says how much older he'll be")
	check(Story.ten(men.call([["through", 0], ["through", 0], ["short", 5]])) == "He's going to make it" and Story.ten(men.call([["old", 2], ["old", 2], ["through", 2]])) == "This is his last go" and Story.ten([]) == "", "or says it's settled")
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
	check(not run.practice(1).may_card, "but never two days running")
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
	check(RunState.new(1).end_age == Defs.END_AGE, "he retires at 70 however many you've retired")
	Records.held = 0
	run = RunState.new(1); run.money = 10; run.deal()
	check(not run.can_reprint(run.hand[0]), "you can't press a note you can't pay for")

	# Stopping and carrying on.
	Records.path = "user://test_records.cfg"
	run = RunState.new(8)
	run.restock(); run.buy_stock(1, Vector2i(1, 0)); run.take("sticky"); run.take("raise"); run.take("lock"); run.lock_door(Vector2i(0, 1))
	sim = begin(run, 2); sim.coins = 30; sim.run_to_end(); run.finish_attempt(sim)
	var back := RunState.saved()
	check(back != null and back.pending_draw and back.age() == run.age() and back.part == run.part and run.part > 0.0 and back.money == run.money and back.layout == run.layout and back.yours == run.yours
		and back.theirs == run.theirs and back.in_gate == run.in_gate and back.post == run.post and back.plan.locked == run.plan.locked, "a run can be put down and picked up")
	check(back.deal() == run.deal() and str(back.deal_theirs()) == str(run.deal_theirs()), "and the press deals the same notes")
	run.money = 500; run.save()
	var worst: String = run.hand[0]
	for id in run.hand: if PowerUps.YOURS[id].rarity < PowerUps.YOURS[worst].rarity: worst = id
	run.reprint(worst)
	back = RunState.saved()
	check(back.deal() == run.hand and back.money == run.money and back.presses == 1, "leaving the press doesn't take back what it did to your note")
	run.leave_press()
	sim = run.start_attempt(77); sim.run_to_end()
	back = RunState.saved()
	var same := back.start_attempt(back.walking.seed); same.run_to_end()
	check(same.t == sim.t and same.coins == sim.coins and same.end == sim.end and back.money == run.money, "leave while he's walking, come back, and the same thing happens to him")
	run.finish_attempt(sim)
	check(run.walking.is_empty() and RunState.saved().walking.is_empty(), "but only the once")
	var half := FileAccess.get_file_as_string(RunState._saved_path())
	var spoilt := FileAccess.open(RunState._saved_path(), FileAccess.WRITE); spoilt.store_string(half.left(half.length() / 2)); spoilt.close()
	back = RunState.saved()
	check(back != null and back.walking.get("seed") == 77, "if the file's damaged you get the one before it")
	run.save(); run.save()
	for change in [["in_gate", null], ["wealth", 3], ["ambition", -1], ["raises", -2], ["part", 1.5], ["yours", {"horse": 1}], ["layout", [{"kind": "horse", "room": 0, "slot": 0}]], ["stock", [{"n": 1400, "sold": false}]], ["dept", 9], ["money", "lots"]]:
		run.save()
		var old := ConfigFile.new()
		old.load(RunState._saved_path()); old.set_value("run", change[0], change[1]); old.save(RunState._saved_path())
		check(not RunState.has_saved(), "a run with something wrong with its %s isn't offered" % change[0])
	run.save()
	Records.letters = ["rise"]; Records.write(); Records.write()
	spoilt = FileAccess.open(Records.path, FileAccess.WRITE); spoilt.store_string("[him]\nletters=[\"bi"); spoilt.close()
	Records.letters = []; Records.read()
	check(Records.letters == ["rise"], "a damaged records file doesn't lose his letters")
	# His parcels: the same ones when you come back, even if he's already had one open. And a run from before there were any.
	run.stock = []; run.restock(); run.parcels = [Parcels.box("hat", 1, 3), Parcels.box("pig", 3, 3)]; run.plan.boxes = [1, 3]; run.save()
	back = RunState.saved()
	check(back != null and back.parcels == run.parcels and back.plan.boxes == [1, 3], "the same parcels are there when you come back")
	sim = back.start_attempt(12)
	while not sim.over and sim.spent == 0: sim.step()
	back = RunState.saved()
	same = back.start_attempt(back.walking.seed); same.run_to_end(); sim.run_to_end()
	check(same.boxed == sim.boxed and same.spent == sim.spent and same.coins == sim.coins and same.t == sim.t, "and he makes up his mind the same way")
	var v11 := ConfigFile.new()
	v11.load(RunState._saved_path())
	for field in ["parcels", "last_parcels"]: v11.erase_section_key("run", field)
	v11.save(RunState._saved_path())
	back = RunState.saved()
	check(back != null and back.parcels.is_empty() and back.money == run.money, "a run saved in v1.1 carries on")
	v11.set_value("run", "his_hand", {"cards": ["shoes", "hustle", "limit"], "pick": "shoes"}); v11.set_value("run", "pending_draw", true)
	v11.save(RunState._saved_path())
	var three: Dictionary = RunState.saved().deal_theirs()
	check(three.cards.size() == 3 and three.pick in three.cards and not three.cards.has("shoes"), "and if he'd picked something nobody gives him any more, he's brought three others")
	back.stock = []; back.restock(); back.start_attempt(4).run_to_end()
	for change in [[{"id": "horse", "cell": 1, "price": 3, "n": 0, "state": "waiting"}], [{"id": "hat", "cell": 0, "price": 3, "n": 0, "state": "waiting"}], ["hat"]]:
		run.save()
		v11.load(RunState._saved_path()); v11.set_value("run", "parcels", change); v11.save(RunState._saved_path())
		check(not RunState.has_saved(), "a run with something wrong with its parcels isn't offered (%s)" % [change])
	run.parcels = []; run.plan.boxes = []; run.walking = {}; run.save()
	# A run from before there was a clock.
	run.save()
	var older := ConfigFile.new()
	older.load(RunState._saved_path()); older.set_value("run", "part", null); older.set_value("run", "packet", 5); older.set_value("run", "walking", {"seed": 5, "call": "bait"}); older.save(RunState._saved_path())
	back = RunState.saved()
	check(back != null and back.part == 0.0 and back.age() == run.age() and back.start_attempt(back.walking.seed) != null, "a run saved before the clock carries on with it")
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
		for word in ["signature", "come home", "let you go", "building", "still not back"]: check(not text.contains(word), "nobody's holding him anywhere in letter %s" % l.id)
	for i in 14:
		Records.runs = i
		run = RunState.new(1)
		for dept in 5:
			run.dept = dept
			var pinned := Story.notice(run)
			check(pinned.text != "" and pinned.text.length() <= 90 and pinned.from != "", "there's a notice up in every department, on run %d" % (i + 1))
	Records.runs = 0
	for l in Story.LETTERS: check(Story.SINCE.has(l.id), "he mentions %s afterwards" % l.id)
	Records.letters = ["a", "b"]; Records.mine = []
	run = RunState.new(6)
	sim = begin(run, 5); sim.coins = 300; sim.run_to_end(); run.finish_attempt(sim)
	check(run.result.for_you.get("id") == "luck" and Story.for_you().is_empty(), "after three letters he writes to you, once")
	check(Story.opening(run, 1) == Story.SINCE[run.delivered[-1]], "and he mentions his letter when he comes in")
	Records.letters = []; Records.mine = []
	for trigger in Story.SAYS: for age in [22, 40, 60]: for i in 2: check(Story.says(trigger, age, i, 3) != "" and not Story.says(trigger, age, i, 3).contains("%"), "he has something to say (%s)" % trigger)

## Whole runs by somebody pressing buttons at random. Whatever they do, the run has to end and the sums have to hold.
func any_run() -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = 77
	var ends := {}
	for n in 16:
		Records.letters = []; Records.mine = []
		var run := RunState.new(n)
		if n % 2: run.years = 34
		if n % 3 == 0: run.money = 1500
		while not run.won() and not run.lost() and run.attempt < 90:
			run.restock()
			for i in rng.randi_range(0, 9): run.buy_stock(rng.randi_range(0, 3), Vector2i(rng.randi_range(0, 8), rng.randi_range(0, 1)))
			for k in 6 if n % 3 == 0 else 1: if rng.randf() < 0.5 and run.rerun(): for i in 4: run.buy_stock(i, Vector2i(rng.randi_range(0, 8), rng.randi_range(0, 1)))
			if run.layout.size() > 0 and rng.randf() < 0.3: run.sell(rng.randi_range(0, run.layout.size() - 1))
			var was := [run.age(), run.money, run.floor_no]
			var rent: int = Defs.BRANCH_RENT * run.layout.size() * run.yours.get("branch", 0)
			var sim := run.start_attempt(rng.randi())
			sim.run_to_end()
			run.finish_attempt(sim)
			var out := run.result
			ends[sim.end] = ends.get(sim.end, 0) + 1
			check(sim.over and out.headline != "" and out.line != "" and out.says != "" and not (out.line + out.says).contains("%"), "every attempt ends and gets a report")
			check((sim.boxed.has("cream") or out.years >= mini(int(sim.t / Defs.YEAR), run.end_age - was[0])) and run.age() == was[0] + out.years and run.age() <= run.end_age, "the clock says how much older he is (%s after %.0f s)" % [out.years, sim.t])
			check(run.won() if sim.end == "old" else (not run.won() or not out.extra.is_empty()), "and when it gets to 70 that's the end (%s)" % sim.end)
			check(run.money >= maxi(0, was[1] - rent + sim.earned()) and run.floor_no == was[2] + int(out.climbed), "and pays you what the report said")
			if not run.pending_draw: continue
			run.take(run.deal_theirs().pick)
			run.deal()
			while run.hand.size() > 0 and rng.randf() < 0.5: run.reprint(run.hand[rng.randi_range(0, run.hand.size() - 1)])
			check(run.money >= 0, "the press never puts you in debt")
			if run.hand.is_empty(): run.leave_press()
			else: run.take(run.hand[0])
			for id in run.yours: check(run.yours[id] <= PowerUps.YOURS[id].max, "nothing stacks past its limit")
		check(run.won() or run.lost(), "a run ends (age %d, floor %d, after %d attempts)" % [run.age(), run.floor_no + 1, run.attempt - 1])
		check(Story.ending(run, run.practice(1)).lines.size() == 3 if run.won() else true, "and it has an ending")
	check(ends.size() == 4, "random play sees all four ways an attempt can end (%s)" % ends)
	Records.clear()

## His pay, the nine of him, and what it does to him to lose it all at once.
func couriers() -> void:
	Records.clear()
	# One rule: 70 to start with, and a 10% raise every try. A trap's price goes up by the same 10%.
	var run := RunState.new(3)
	for i in 8:
		check(run.coins() == roundi(70 * pow(1.1, i)) and run.raises == i, "he gets a 10%% raise every try (%d on try %d)" % [run.coins(), i + 1])
		check(run.payslip()[0].up == (run.coins() - roundi(70 * pow(1.1, i - 1)) if i > 0 else 0), "and his payslip says how much of it is new")
		var alone := Defs.TOOLS.keys().map(func(k): return run.price(k))
		check(range(alone.size()).all(func(k): return alone[k] == roundi(Defs.TOOLS.values()[k].price * pow(1.1, i))), "and a trap costs 10% more every try")
		run.money = 99999
		for r in [1, 3, 4, 5]: run.buy("bill", Vector2i(r, 0))
		check(Defs.TOOLS.keys().map(func(k): return run.price(k)) == alone and run.layout.all(func(t): return t.paid == run.price("bill")), "and the same however many you've got")
		while not run.layout.is_empty(): run.sell(0)
		var sim := begin(run, i); sim.coins = 1; sim.run_to_end(); run.floor_no = 0; run.in_gate = 0; run.finish_attempt(sim); run.pending_draw = false; run.years = 0
	# Every line on the payslip, whatever he's got and whatever you've done to him, adds up to what he walks in with.
	var seen := {}
	for id in 9:
		for infl in 3: for rise in 4: for down in 3: for given in [0, 1, 6]: for kept in [0, 17]:
			run = RunState.new(1, id / 3, id % 3)
			run.attempt = 1 + down * 5; run.raises = down * 5; run.kept = kept
			for up in [["inflation", infl], ["rent_rise", rise], ["inheritance", down]]: if up[1] > 0: run.yours[up[0]] = up[1]
			if given > 0: run.theirs.raise = given
			var slip := run.payslip()
			var sum := 0
			for line in slip: sum += line.n; seen[line.id] = true
			if sum != run.coins() or sum < 10 or slip.any(func(line): return line.text == "" or line.n == 0): check(false, "his payslip adds up (%s)" % [slip])
			var sim := run.practice(1)
			if sim.start_coins != sum: check(false, "and that's what he walks in with")
	check(seen.size() == 6, "every line turns up on it somewhere (%s)" % [seen.keys()])
	# The nine of him. Wealth and ambition do what Jonathan's table says.
	for w in 3: for a in 3:
		run = RunState.new(1, w, a)
		var last := RunState.new(1, w, a); last.attempt = 9; last.raises = 8
		var late := Defs.wage(8)
		check(run.coins() == [70, 140, 140][w] and last.coins() == [late, late + 70, late * 2][w], "%s: double to start with, and for a Trust Fund double every try (%d, then %d)" % [Defs.WEALTH[w].name, run.coins(), last.coins()])
		check(run.gait() == [1.0, 1.5, 2.0][a] and run.practice(1).gait == run.gait(), "%s walks at %d%%" % [Defs.AMBITION[a].name, roundi(run.gait() * 100)])
		check(run.money == Defs.BUDGET[w][a] and (w == 0 or run.money > Defs.BUDGET[w - 1][a]) and (a == 0 or run.money == Defs.BUDGET[w][a - 1]), "and the richer he is, the more you're given to spend on him")
		check(run.end_age == 70, "all nine of him retire at 70")
	var quick := func(gait: float) -> float:
		var sim := FloorSim.new(); sim.moments = false; sim.gait = gait
		sim.setup([], 400, 2, FloorPlan.new(FORCED))
		while sim.x < 200.0: sim.step()
		var from := [sim.x, sim.t]
		sim.step()
		return (sim.x - from[0]) / FloorSim.STEP
	check(absf(quick.call(1.5) / quick.call(1.0) - 1.5) < 0.01 and absf(quick.call(2.0) / quick.call(1.0) - 2.0) < 0.01, "50% faster is 50% faster, and 100% is twice as fast")
	# They open one step at a time, and retiring the strongest finishes the job.
	check(range(9).filter(func(c): return Records.is_open(c / 3, c % 3)) == [0], "you start with the poorest and laziest")
	var order := [[0, [0, 1, 3]], [1, [0, 1, 2, 3, 4]], [3, [0, 1, 2, 3, 4, 6]], [4, [0, 1, 2, 3, 4, 5, 6, 7]], [5, [0, 1, 2, 3, 4, 5, 6, 7, 8]], [8, [0, 1, 2, 3, 4, 5, 6, 7, 8]]]
	for step in order:
		run = RunState.new(2, step[0] / 3, step[0] % 3); run.years = 47; run.part = 0.5
		check(not Records.retired.has(step[0]) and not Records.job_done(), "not done yet")
		var sim := begin(run, 4); sim.coins = 900; sim.toll = 9000; sim.run_to_end(); run.finish_attempt(sim)
		check(run.won() and run.result.first and Records.retired.has(step[0]) and range(9).filter(func(c): return Records.is_open(c / 3, c % 3)) == step[1], "retiring number %d marks him off, and opens the next ones up" % step[0])
		check(Records.past[-1].wealth == step[0] / 3 and Records.past[-1].ambition == step[0] % 3, "and it's in the records which one he was")
	check(Records.job_done(), "retiring a Dreamer with a Trust Fund finishes the job")
	run = RunState.new(2, 1, 1); run.years = 47; run.part = 0.5
	var again := begin(run, 4); again.coins = 900; again.toll = 9000; again.run_to_end(); run.finish_attempt(again)
	check(run.won() and not run.result.first and Records.retired.size() == 6, "nobody's marked off twice")
	run = RunState.new(2, 2, 0); run.floor_no = 4; run.in_gate = run.toll() - 1
	var out := begin(run, 2); out.coins = 900; out.run_to_end(); run.finish_attempt(out)
	check(run.lost() and not Records.retired.has(6), "and one who gets out isn't marked off at all")
	run = RunState.new(2, 2, 2); run.staged = true; run.years = 47; run.part = 0.5
	Records.retired = []
	again = begin(run, 4); again.coins = 900; again.toll = 9000; again.run_to_end(); run.finish_attempt(again)
	check(run.won() and Records.retired.is_empty(), "nor is anybody while you're him")
	# It's all still there tomorrow.
	Records.path = "user://test_couriers.cfg"
	Records.retired = [0, 3]; Records.write(); Records.retired = []; Records.read()
	check(Records.retired == [0, 3], "who you've retired is written down")
	run = RunState.new(8, 2, 1); run.take("wage_freeze"); run.take("inheritance")
	again = begin(run, 2); again.coins = 30; again.run_to_end(); run.finish_attempt(again)
	again = begin(run, 2); again.coins = 30; again.run_to_end(); run.finish_attempt(again)
	var back := RunState.saved()
	check(back != null and back.wealth == 2 and back.ambition == 1 and back.raises == run.raises and back.frozen == run.frozen and back.raised == run.raised and back.coins() == run.coins() and back.payslip() == run.payslip() and back.gait() == run.gait(), "and so is which one he is, and what he's paid")
	# Runs and records from v1.0, when there was only one of him.
	for field in ["wealth", "ambition", "raises", "raised", "frozen"]:
		var old := ConfigFile.new()
		old.load(RunState._saved_path()); old.set_value("run", field, null); old.save(RunState._saved_path())
	var file := ConfigFile.new()
	file.load(RunState._saved_path()); file.set_value("run", "attempt", 6); file.set_value("run", "in_gate", 74); file.set_value("run", "end_age", 72)
	file.set_value("run", "yours", {"toll": 1}); file.set_value("run", "layout", [{"kind": "bill", "room": 1, "slot": 0, "grade": 1, "paid": 62, "n": 801}]); file.set_value("run", "stock", [{"n": 410, "sold": false}, {"n": 801, "sold": true}]); file.save(RunState._saved_path())
	back = RunState.saved()
	check(back != null and back.wealth == 0 and back.ambition == 0 and back.raises == 5 and back.coins() == Defs.wage(5) and back.layout[0].paid == 62 and back.in_gate == 74 and back.end_age == 72, "a run from v1.0 carries on as the first of the nine, with the raises he'd have had")
	file.set_value("run", "in_gate", 120); file.save(RunState._saved_path())
	back = RunState.saved()
	check(back != null and back.in_gate == back.toll() - 1, "and he hasn't already paid for a paywall that's cheaper now")
	back.start_attempt(5).run_to_end()
	for held in [0, 2]:
		file = ConfigFile.new(); file.set_value("you", "held", held); file.set_value("you", "runs", 3); file.save(Records.path)
		Records.scrap(Records.path + ".old"); Records.clear_memory(); Records.read()
		check(Records.retired == ([0] if held > 0 else []) and Records.held == held, "if you'd won in v1.0, the first of them is marked off")
	RunState.drop_saved(); Records.scrap(Records.path)
	Records.path = ""; Records.clear()

	# Losing everything quickly costs him years as well.
	for s in range(Defs.STRESS.size()): check(s == 0 or Defs.STRESS[s][0] > Defs.STRESS[s - 1][0] and Defs.STRESS[s][1] < Defs.STRESS[s - 1][1], "the quicker it goes, the more it costs him")
	for s in Defs.STRESS + [[Defs.STRESS[-1][0] + 20.0, 0]]:
		run = RunState.new(3)
		var sim := begin(run, 9); sim.coins = 60; sim.t = s[0] - 1.0; sim.clock = 0.25
		check(sim.stress() == s[1], "he'd lose %d years if it all went now" % s[1])
		var told := []
		sim.hours = 2; sim.may_card = false
		while not sim.over: sim._fee(1)
		for e in sim.events: if e.type == "stress": told.append(e.n)
		run.finish_attempt(sim)
		check(sim.end == "broke" and sim.extra.get("stress", 0) == s[1] and run.result.years == s[1] and absf(run.part - 0.25) < 0.001 and told == ([s[1]] if s[1] > 0 else []), "broke after %d seconds is %d years of stress (%s)" % [s[0] - 1.0, s[1], sim.extra])
		check(run.result.sum.contains("financial stress") == (s[1] > 0) and not (run.result.sum + run.result.line).contains("%"), "and the report says so (%s %s)" % [run.result.sum, run.result.line])
	var poor := play([], 30, 3)
	check(poor.end == "short" and poor.extra.is_empty(), "running out at the paywall isn't stress. He spent it himself")
	var late := FloorSim.new(); late.moments = false
	late.setup([], 30, 3, FloorPlan.new()); late.t = late.shuts_at() - 0.01; late.step()
	check(late.end == "broke" and late.closed and late.extra.is_empty(), "nor is being sent home at closing time")
	late = FloorSim.new(); late.setup([], 60, 3, FloorPlan.new()); late.years_left = 1; late.clock = 0.5; late.hours = 2; late.may_card = false
	while not late.over: late._fee(1)
	check(late.years_now() == 1 and late.extra.stress == 1, "and it can't take him past 70")
	var sock := play([at("bill", 1, 0), at("bill", 1, 1), at("bill", 4, 0), at("bill", 4, 1)], 20, 3, {}, {"fund": 1}, FORCED)
	check(sock.extra.size() <= 1, "he only goes broke once")
	Records.clear()

## What the new traps say they do, to the coin and to the second.
func new_traps() -> void:
	var room_of := func(kind: String, grade: int, coins := 1000, gait := 1.0, before: Array = [], yours := {}, theirs := {}) -> FloorSim:
		var sim := FloorSim.new(); sim.moments = false; sim.gait = gait; sim.age = 42
		sim.setup(before + [at(kind, 4, 0).merged({"grade": grade})], coins, 3, FloorPlan.new(FORCED), yours, theirs)
		while sim.room < 2 and not sim.over: sim.step(); sim.events.clear()
		return sim
	## Plays on to the next room, and gives back [coins it took, seconds in the room, how many times it went off].
	var through := func(sim: FloorSim) -> Array:
		var tool: Dictionary = sim.tools[-1]
		var from: int = tool.taken
		var t0 := sim.t; var times := 0
		while sim.room < 3 and not sim.over:
			sim.step()
			for e in sim.events: if e.type == "sprung" and e.tool == tool.id: times += 1
			sim.events.clear()
		return [tool.taken - from, sim.t - t0, times]
	var said := func(kind: String, grade: int, what: String) -> bool: return Defs.tool_does(kind, grade).contains(what)
	for kind in Defs.TOOLS: for grade in 4:
		check(Defs.tool_does(kind, grade) != "" and not Defs.tool_does(kind, grade).contains("%d") and Defs.BEST_STRENGTH.has(kind) and FloorPlan.LOOKS.has(kind) and Defs.TOOLS[kind].tip != "", "%s has its words" % kind)
	# Speed Camera: the fine is for how fast he's going.
	var times_of := [1, 2, 3, 5]
	for grade in 4:
		var speed := lerpf(Defs.PACE_YOUNG, Defs.PACE_OLD, 20.0 / 48.0)
		for gait in [1.0, 2.0]:
			var got: Array = through.call(room_of.call("camera", grade, 1000, gait))
			check(absi(got[0] - int(Defs.CAMERA_AMOUNT * speed * gait * times_of[grade])) <= 1 and got[2] == 1, "a camera fines him %d at %d%% speed (%s)" % [got[0], gait * 100, grade])
	check(said.call("camera", 0, "%d coins" % Defs.CAMERA_AMOUNT) and said.call("camera", 3, "five times"), "and that's what it says")
	# Income Tax: a share of what he's holding when he walks in.
	for grade in 4:
		var share: float = Defs.TAX_SHARE * Defs.strength("tax", grade)
		for coins in [1000, 237]:
			var sim: FloorSim = room_of.call("tax", grade, coins)
			check(absi(through.call(sim)[0] - int(coins * share)) <= 1 and said.call("tax", grade, "%d%%" % roundi(share * 100)), "the tax is %d%% of what he's got" % roundi(share * 100))
	# Revolving Door: back to the way in, as many times as it says.
	var plain: float = through.call(room_of.call("loan", 0))[1]
	var turns := [1, 2, 3, 5]
	for grade in 4:
		var got: Array = through.call(room_of.call("revolve", grade))
		check(got[2] == turns[grade] and got[1] > plain + turns[grade] * 3.0, "a Revolving Door puts him back %d times (%d, %.1f s against %.1f)" % [turns[grade], got[2], got[1], plain])
	var spins := FloorSim.new(); spins.moments = false
	spins.setup([at("tax", 4, 0), at("camera", 4, 1), at("revolve", 4, 2)], 1000, 3, FloorPlan.new(FORCED))
	var went := {}
	while not spins.over:
		spins.step()
		for e in spins.events: if e.type == "sprung": went[e.kind] = went.get(e.kind, 0) + 1
		spins.events.clear()
	check(went == {"tax": 2, "camera": 2, "revolve": 1} and spins.end != "", "and everything else in the room gets another go (%s)" % [went])
	for r in [0, 8]:
		var ends := play([at("revolve", r, 0)], 60, 4, {}, {}, FORCED)
		check(ends.over and ends.at_gate_when_over and ends.path[-1] == 8 and ends.t > play([], 60, 4, {}, {}, FORCED).t + 2.0, "in the first room and the last one too")
	# Late Fee: by the clock.
	for grade in 4:
		var sim: FloorSim = room_of.call("late", grade)
		sim.t = 40.0
		var got: int = through.call(sim)[0]
		var rate: float = Defs.strength("late", grade) / Defs.LATE_EVERY
		check(got >= int(40.0 * rate) and got <= int(45.0 * rate), "a Late Fee is %.2f coins a second since he came in (%d)" % [rate, got])
	check(said.call("late", 0, "a coin for every %d seconds" % Defs.LATE_EVERY) and Defs.strength("late", 3) == 2 * Defs.LATE_EVERY and said.call("late", 3, "two coins for every second"), "and that's what it says")
	# Time Clock: nobody leaves early, however quick he is and whoever has a key.
	for grade in 4:
		var shift: float = Defs.SHIFT * Defs.strength("clock", grade)
		check(said.call("clock", grade, "%d" % shift), "it says %d seconds" % shift)
		for gait in [1.0, 2.0]:
			for theirs in [{}, {"master_key": 1}]:
				var sim: FloorSim = room_of.call("clock", grade, 1000, gait, [], {}, theirs)
				var got: float = through.call(sim)[1]
				check(got >= shift and got < shift + 6.0, "and he's in there for %d seconds (%.1f)" % [shift, got])
	var shifts := FloorSim.new(); shifts.moments = false; shifts.gait = 2.0
	shifts.setup([at("clock", 8, 0).merged({"grade": 1})], 60, 3, FloorPlan.new(FORCED))
	var holds := 0; var lets := 0
	while not shifts.over:
		shifts.step()
		if shifts.paying: check(shifts.room_time >= Defs.SHIFT * 2, "he can't pay his way out before the shift's over")
		for e in shifts.events: holds += int(e.type == "held"); lets += int(e.type == "let_go")
		shifts.events.clear()
	check(holds == 1 and lets == 1 and shifts.paid == 60, "at the paywall he waits for the bell, and then he pays")
	check(through.call(room_of.call("clock", 0, 1000, 2.0, [], {"red_tape": 1}))[1] >= Defs.SHIFT * 2, "Red Tape makes the shift twice as long")
	# A Strike shuts the clock off, and a one-off trap he's past has missed him.
	var struck := FloorSim.new(); struck.moments = false
	struck.setup([at("tax", 4, 0), at("clock", 4, 1)], 1000, 3, FloorPlan.new(FORCED))
	while struck.room < 2: struck.step()
	for tool in struck.tools: tool.off = Defs.STRIKE_TIME
	check(struck.shift() == 0.0, "nobody's watching the clock while it's on strike")
	while struck.room < 3: struck.step()
	check(struck.tools[0].taken == 0, "and a tax he walked past while it was off doesn't catch him up")
	# Old Records: what the last room cost him, again.
	for grade in 4:
		var sim: FloorSim = room_of.call("records", grade, 1000, 1.0, [at("subscription", 0, 0), at("subscription", 1, 0), at("bill", 1, 1)])
		var last := sim.lost_last; var everything := 1000 - sim.coins
		var got: int = through.call(sim)[0]
		check(last > 8 and everything > last and absi(got - int([0.5, 1.0, 1.5, 2.0][grade] * everything)) <= 1, "Old Records charges him %d for the %d he's lost since he came in" % [got, everything])
	check(play([at("records", 0, 0)], 400, 3, {}, {}, FORCED).earned() == 0, "and there's nothing on file when he's only just walked in")
	# The Algorithm: the biggest charge so far, again.
	for grade in 4:
		var sim: FloorSim = room_of.call("algorithm", grade, 2000, 1.0, [at("bill", 1, 0), at("bill", 0, 0)])
		var most := sim.biggest
		check(most >= 4 and through.call(sim)[0] == most * [1, 2, 3, 4][grade], "The Algorithm finds the %d, and charges it %d times" % [most, [1, 2, 3, 4][grade]])
	# Flash Sale: he goes for it, and he buys something.
	for grade in 4:
		var n: int = Defs.SALE_AMOUNT * [1, 2, 3, 4][grade]
		check(through.call(room_of.call("sale", grade))[0] == n and said.call("sale", grade, "%d" % n), "he spends %d at the sale" % n)
	var plan := FloorPlan.new()
	var offers := [at("sale", 1, 0), at("bill", 1, 1), at("bill", 1, 2)]
	check(plan.exit_odds(offers, 0) == [Defs.GIFT_PULL, 1.0 - Defs.GIFT_PULL] and plan.exit_odds([at("sale", 3, 0)], 0) == [1.0 - Defs.GIFT_PULL, Defs.GIFT_PULL] and plan.exit_odds([at("sale", 1, 0), at("sale", 3, 0)], 0) == [0.5, 0.5], "he nearly always picks the door to the sale, whatever's round it")
	check(FloorPlan.new([], "blind").exit_odds(offers, 0) == [0.5, 0.5], "unless he can't see it")
	var lured := 0
	for i in 60: lured += int(play(offers, 400, i).path[1] == 1)
	check(lured >= 46, "and he does (%d of 60)" % lured)
	check(plan.room_odds(offers)[1] == Defs.GIFT_PULL, "and the map says so")
	# Non-Compete: nothing anybody gave him works in there.
	for grade in 4:
		var n: int = Defs.CONTRACT_AMOUNT * [1, 2, 3, 3][grade]
		check(through.call(room_of.call("contract", grade))[0] == n and said.call("contract", grade, "%d" % n), "signing it costs him %d" % n)
		var gifts := {"reflexes": 1, "insurance": 1, "strike": 1, "hustle": 1, "limit": 2, "cash_back": 2, "master_key": 1, "smarts": 1, "loophole": 1, "fund": 1}
		var sim: FloorSim = room_of.call("contract", grade, 1000, 1.0, [], {}, gifts)
		check(sim.muted and gifts.keys().all(func(id): return sim.has(id) == 0) and not sim.can("strike") and not sim.can("hustle") and not sim.can("insurance") and sim.can("dash") and sim.doors[2] == 0.0 and sim.sense() == FloorPlan.SENSE, "nothing he's been given works in the room")
		through.call(sim)
		check(sim.muted == (grade == 3) and sim.has("reflexes") == (0 if grade == 3 else 1) and (sim.doors[3] == 0.0) == (grade == 3), "and it all works again in the next one, unless it's Golden Handcuffs")
		sim.run_to_end()
	var skint := play([at("contract", 4, 0), at("bill", 4, 1), at("bill", 4, 2), at("bill", 1, 0), at("bill", 1, 1)], 40, 5, {}, {"fund": 1}, FORCED)
	check(skint.over, "and he can go broke in there")
	# From the room next door they work at the strength the card says.
	var near := play([at("revolve", 3, 0), at("clock", 5, 0), at("contract", 3, 1), at("tax", 5, 1)], 1000, 3, {"global": 1}, {"reflexes": 1}, FORCED)
	check(near.over and near.tools[3].taken > 0 and not near.muted, "they all reach the whole building with Going Global")
	var half := FloorSim.new(); half.moments = false
	half.setup([at("clock", 3, 0)], 400, 3, FloorPlan.new(FORCED), {"branch": 1})
	check(absf(half.shift() - Defs.SHIFT * 0.2) < 0.001, "a fifth of a shift from a fifth of its strength")
	# Asked halfway through what happens next, the twins agree.
	var sim2: FloorSim = room_of.call("contract", 3, 300, 1.0, [at("revolve", 4, 1), at("clock", 7, 0), at("sale", 7, 1)], {}, {"glasses": 2})
	for i in 260: sim2.step()
	var a := sim2.fork(3); var b := sim2.fork(3)
	a.run_to_end(); b.run_to_end()
	check(a.t == b.t and a.coins == b.coins and a.muted and a.signed_away, "and the same dice still give the same answer")

## The power-ups that change him instead of your traps.
func on_him() -> void:
	var ids := PowerUps.YOURS.keys().filter(func(id): return PowerUps.YOURS[id].get("on_him", false))
	check(ids.size() == 6, "there are six that weaken him (%s)" % [ids])
	var run := RunState.new(1, 2, 2); run.raises = 4
	var was := run.coins()
	run.take("inflation")
	check(run.coins() == was - roundi(was * 0.3) and PowerUps.words("inflation", 0).contains("30%"), "Inflation takes 30% of his income")
	run.raises = 7
	check(run.coins() == Defs.wage(7) * 2 - roundi(Defs.wage(7) * 2 * 0.3), "every try")
	run.take("inflation")
	check(run.coins() == Defs.wage(7) * 2 - roundi(Defs.wage(7) * 2 * 0.5) and PowerUps.words("inflation", 1).contains("half"), "and a second one makes it half")
	run = RunState.new(1); run.raises = 4; was = run.coins()
	for i in 3:
		run.take("rent_rise")
		check(run.coins() == was - 8 * (i + 1) and PowerUps.words("rent_rise", i).contains("%d coins" % (8 * (i + 1))), "Rent Increase takes %d coins" % (8 * (i + 1)))
	run = RunState.new(1, 0, 1)
	for i in 3:
		run.take("doomscroll")
		check(absf(run.gait() / 1.5 - (1.0 - 0.15 * (i + 1))) < 0.001 and PowerUps.words("doomscroll", i).contains("%d%%" % (15 * (i + 1))), "Doomscrolling slows him by %d%%" % (15 * (i + 1)))
	# Wage Freeze: three raises he'd have had.
	var pay := func(r: RunState) -> Array:
		var got := [r.payslip()[0].n]
		for i in 6:
			var sim := begin(r, i); sim.coins = 1; sim.run_to_end(); r.in_gate = 0; r.years = 0; r.finish_attempt(sim)
			got.append(r.payslip()[0].n)
		return got
	run = RunState.new(1)
	var first := begin(run, 1); first.coins = 1; first.run_to_end(); run.finish_attempt(first)
	check(run.payslip()[0].n == 77 and run.payslip()[0].up == 7, "he was about to have a raise")
	run.take("wage_freeze")
	check(run.payslip()[0].n == 70 and run.payslip()[0].up == 0 and pay.call(run) == [70, 70, 70, 77, 85, 93, 102], "Wage Freeze means he misses three")
	run = RunState.new(1); run.take("wage_freeze")
	check(pay.call(run) == [70, 70, 70, 70, 77, 85, 93], "from the start too")
	run = RunState.new(1); run.take("wage_freeze"); run.take("wage_freeze")
	check(pay.call(run) == [70, 70, 70, 70, 70, 70, 70] and run.raises == 0 and run.frozen == 0, "and two of them is six")
	# Burnout and Inheritance Tax take him down a step, and nobody's dealt one that would do nothing.
	run = RunState.new(1, 2, 2); run.raises = 3
	run.take("burnout"); check(run.gait() == 1.5 and run.ambition == 2, "Burnout: a Dreamer's only Driven")
	run.take("burnout"); check(run.gait() == 1.0, "and then he's Lazy")
	run.take("inheritance"); check(run.coins() == Defs.wage(3) + 70 and run.payslip()[1].text == "From his parents", "Inheritance Tax: a Trust Fund is only Upper Middle Class")
	run.take("inheritance"); check(run.coins() == Defs.wage(3) and run.payslip().size() == 1, "and then it's Poverty")
	for who in [[0, 0], [0, 1], [1, 0], [2, 2]]:
		var dealt := {}
		for i in 500:
			run = RunState.new(i, who[0], who[1]); run.attempt = 5
			for id in run.deal(): dealt[id] = true
			if i % 5 == 0: run.money = 900; run.reprint(run.hand[0]); for id in run.hand: dealt[id] = true
		check(dealt.has("inheritance") == (who[0] > 0) and dealt.has("burnout") == (who[1] > 0), "%s and %s is only dealt what would work on him" % [Defs.WEALTH[who[0]].name, Defs.AMBITION[who[1]].name])
		check(["inflation", "rent_rise", "doomscroll", "wage_freeze"].all(func(id): return dealt.has(id)), "and the rest turn up for everybody")
	run = RunState.new(1, 1, 1); run.take("burnout"); run.take("inheritance")
	check(run._no_use() == ["inheritance", "burnout"], "and once it's used up it isn't dealt again")
	check(PowerUps.YOURS.values().all(func(d): return PowerUps.YOURS.values().filter(func(o): return o.name == d.name).size() == 1), "no two of them have the same name")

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

## Waits for the generator, and presses its button, and then hurries it.
func numbers(g: Node) -> void:
	for i in 5: await process_frame
	while g.panels.gen.running or g.panels.gen.waiting: await press(Vector2(640, 366))

func controls() -> void:
	seed(4)      # the same dice every time, or a check fails one day in three for no reason
	root.size = Vector2i(2560, 1440)      # the Mac's screen density
	var g: Node = load("res://scenes/main.tscn").instantiate()
	var ticket := func(i: int) -> Vector2: return g.panels.gen.ticket_rect(i).get_center()
	root.add_child(g)
	for i in 4: await process_frame
	check(g.phase == g.Phase.TITLE and g.front.visible, "the game opens on the title page")
	await press(middle(g.front._items[0]))
	for i in 50: await process_frame
	check(g.phase == g.Phase.BUILD and not g.front.visible, "New run starts a run")
	check(g.panels.play_btn.visible and g.panels.play_btn.line == "48 years to go", "there's one button to let him in, and it says how long you've got to keep him")
	g._rng.seed = 4
	check(g.panels.gen.waiting and g.run.stock.size() == Defs.HAND, "the generator waits for you to press it")
	await press(middle(g.panels.play_btn))
	check(g.phase == g.Phase.BUILD, "and nothing else can be pressed till they have")
	await numbers(g)
	check(not g.panels.gen.running and g.panels.gen._at == 1.0, "a click skips to the end of it")
	g.run.money = 9000
	for r in 9:
		for s in g.run.plan.slots[r]:
			check(g.view.slot_at(g.view.slot_point(r, s)) == Vector2i(r, s), "pointing at a slot finds it")
			g.run.stock[1].sold = false
			click(ticket.call(1), true); await process_frame
			click(g.view.slot_point(r, s), false); await process_frame
			check(g.run.placed_at(Vector2i(r, s)) >= 0, "a trap can be dragged into room %d, slot %d" % [r, s])
	g.new_run()
	for i in 50: await process_frame
	await numbers(g)
	var slot := func(r: int, s: int) -> Vector2: return g.view.slot_point(r, s)
	var purse: int = g.run.money
	await press(ticket.call(0))
	check(g.view.ghost == "subscription", "clicking a number picks its trap up")
	await press(slot.call(0, 0))
	check(g.run.layout.size() == 1 and g.view.ghost == "" and g.run.money == purse - Defs.TOOLS.subscription.price, "a second click places it and charges you")
	var spent: int = Defs.TOOLS.subscription.price
	click(ticket.call(1), true); await process_frame
	click(slot.call(0, 0), false); await process_frame
	check(g.run.layout.size() == 1 and g.run.layout[0].kind == "subscription" and g.run.money == purse - spent and not g.run.stock[1].sold, "you can't lose a trap by dropping another on it")
	click(slot.call(0, 0), true); await process_frame
	check(g.selling_for() == spent and g.run.layout.size() == 1, "picking one up doesn't sell it")
	click(Vector2(900, 60), false); await process_frame
	check(g.run.layout.size() == 1 and g.run.layout[0].room == 0 and g.view.ghost == "" and g.view.lifted == -1, "let go of it anywhere else and it's back where it was")
	click(slot.call(0, 0), true); await process_frame
	click(slot.call(4, 2), false); await process_frame
	check(g.run.layout.size() == 1 and g.run.layout[0].room == 4 and g.run.money == purse - spent, "moving a trap is free")
	click(slot.call(4, 2), true); await process_frame
	click(g.panels.gen.key_rect().get_center(), false); await process_frame
	check(g.run.layout.is_empty() and g.run.money == purse and not g.run.stock[0].sold, "drop it on the generator and it's sold")
	await press(ticket.call(0)); await press(slot.call(4, 2))
	click(slot.call(4, 2), true, MOUSE_BUTTON_RIGHT); await process_frame
	check(g.run.layout.is_empty() and g.run.money == purse, "right-click sells a trap")
	var came: Array = g.run.stock.map(func(s): return s.n)
	await press(g.panels.gen.key_rect().get_center())
	check(g.panels.gen.waiting and g.run.money == purse - Defs.RERUN_COST and g.run.stock.map(func(s): return s.n) != came, "the key gets new numbers, for money, and it waits for the button again")
	await numbers(g)
	g.run.stock = Defs.FIRST_HAND.map(func(n): return {"n": n, "sold": false})
	g.run.money = 5
	click(ticket.call(1), true); await process_frame
	click(slot.call(0, 0), false); await process_frame
	check(g.run.layout.is_empty() and g.run.money == 5, "you can't buy what you can't afford")
	g.run.money = purse
	g.run.take("lock"); await process_frame
	await press(g.view.door_point(Vector2i(0, 1)))
	check(g.run.plan.locked == [Vector2i(0, 1)] and g.run.locks_left == 0, "clicking a door locks it")

	# The practice runs come back from their own thread and mark the floor. An empty one has none.
	for i in 90: await process_frame
	check(g.run.layout.is_empty() and g.view._marks.is_empty() and g.panels.men.open == 0.0, "there are no practice runs on an empty floor")
	click(ticket.call(1), true); await process_frame
	click(slot.call(4, 0), false); await process_frame
	for i in 400:
		await process_frame
		OS.delay_msec(5)
		if g.view._marks.size() == Ghosts.COUNT: break
	check(g.view._marks.size() == Ghosts.COUNT, "ten practice runs mark the floor")
	check(g.panels.men._men.all(func(m): return m.end != ""), "and the ten men stand on their line to show how far he gets")

	# You can have a go at your own floor, and it's as if you hadn't.
	var as_it_was := [g.run.money, g.run.attempt, g.run.years, g.run.part, g.run.in_gate, g.run.layout.duplicate(true), g.run.stock.duplicate(true)]
	await press(middle(g.panels.walk_btn))
	check(g.phase == g.Phase.WATCH and g.sim.brain is PlayerBrain and not g.panels.speed_btns[1].visible, "you can walk it yourself")
	for i in 60: await process_frame
	check(g.sim.x > 24.0, "he sets off by himself")
	await until(func(): return g.at_fork())
	var stood := [g.sim.t, g.sim.clock, g.sim.coins]
	for i in 90: await process_frame
	check(g.sim.next_cell == -1 and g.fork.visible and stood == [g.sim.t, g.sim.clock, g.sim.coins], "and at a fork everything stops for you to say")
	key(KEY_DOWN)
	await until(func(): return g.sim.next_cell >= 0)
	check(g.view.door_point(Vector2i(0, g.sim.next_cell)).y > g.view.door_point(Vector2i(0, 1 if g.sim.next_cell == 3 else 3)).y, "down is the lower door")
	hold(KEY_SPACE, true); await process_frame; await process_frame; hold(KEY_SPACE, false)
	check(g.sim.cooldowns.dash > 0.0 and not g.paused, "Space is a Dash")
	g.sim.coins = 1; g.sim.hours = 2; g.sim.may_card = false; g.sim._fee(1)
	await until(func(): return g.phase == g.Phase.BUILD)
	check(as_it_was == [g.run.money, g.run.attempt, g.run.years, g.run.part, g.run.in_gate, g.run.layout, g.run.stock] and g.said.contains("None of that counted") and not g.panels.gen.running, "and then everything's where you left it")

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
	await press(middle(g.panels.play_btn))
	check(g.phase == g.Phase.WATCH and not g.panels.play_btn.visible, "the button lets him in")
	g._set_speed(4)
	await until(func(): return g.panels.clock.years > 0 or g.sim.over)
	check(g.panels.clock.years == 1 and g.view.age == g.run.age() + 1 and g.panels.portrait.maybe >= 1.0, "a year goes by on the clock while you watch, and he looks it")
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

	for i in 90: await process_frame

	await numbers(g)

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

	# An empty floor: he climbs, and we read his letter with him.
	g.run.layout.clear()
	g.run.in_gate = g.run.toll() - 10
	var post: Dictionary = g.run.letter()
	await numbers(g)
	g._changed()
	g.press_play()
	await until_report(g)
	check(g.sim.escaped and g.run.floor_no == 1, "a full gate sends him to the next floor")
	await press(middle(g.panels.next_btn))
	if not post.is_empty():
		check(g.phase == g.Phase.LETTER and g.letter.visible, "filling the paywall gives him his letter")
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
			g.run.part = 0.9      # and it's nearly his birthday
			for s in 2: g.run.layout.append(at("subscription", 0, s)); g.run.layout.append(at("bill", 8, s))
			g.run.yours = {"time": 1, "terms": 1}
		else:
			g.run.floor_no = 4
			g.run.in_gate = g.run.toll() - 8
		g._open_floor(); g._to_build(); await numbers(g); g.press_play()
		await until_report(g)
		await press(middle(g.panels.next_btn))
		if ending == "out":
			check(g.phase == g.Phase.LETTER, "he reads his last letter on the way out")
			for i in 200:
				if g.phase != g.Phase.LETTER: break
				await press(Vector2(900, 400))
				for k in 20: await process_frame
		check(g.phase == g.Phase.ENDING and g.front._free == (ending == "out"), "the run ends when he turns 70 or leaves the last floor (%s, %s at %d, phase %d)" % [ending, g.sim.end, g.run.age(), g.phase])
		await until(func(): return g.front._items.size() > 0)
		await press(middle(g.front._items[0]))
		await until(func(): return g.front._board.settled())
		check(g.front._mode == "couriers" and g.front._board._cards[0].stamped == (ending == "old" or Records.retired.has(0)), "then it's back to the nine couriers, and he's stamped off if he retired")
		await press(middle(g.front._board._cards[0]))
		for i in 50: await process_frame
		check(g.phase == g.Phase.DRAFT and g.run.attempt == 1 and g.run.yours.is_empty(), "the next run starts clean, at the press")
		await until_ready(g)
		await press(g.press.note_rect(0).get_center())
		await until(func(): return not g.press.visible)
		check(g.phase == g.Phase.BUILD and g.run.yours.size() == 1 and g.run.theirs.is_empty(), "with one note for you and nothing for him")
	# A run from his side.
	g.to_title()
	await until(func(): return g.front._items.size() > 1)
	Records.told = []
	await press(middle(g.front._items[1]))
	check(g.front._mode == "couriers" and g.front._board._cards.all(func(c): return c.open), "Play as him: you can be any of the nine")
	await press(middle(g.front._board._cards[0]))
	await until(func(): return not g.front.visible)
	check(g.run.staged and g.phase == g.Phase.BUILD and g.run.layout.size() > 0 and not g.panels.gen.visible and not g.panels.walk_btn.visible, "Play as him: the Company's already set the floor up")
	g.run.yours.clear()                            # one of its notes leaves him his last few coins
	await press(middle(g.panels.play_btn))
	check(g.phase == g.Phase.WATCH and g.sim.brain is PlayerBrain, "and it's you who goes in")
	g.sim.coins = 1; g.sim.hours = 2; g.sim.may_card = false; g.sim._fee(1)
	await until_report(g)
	await press(middle(g.panels.next_btn))
	check(g.phase == g.Phase.DRAFT and g.press.his_turn(), "then you see what you've been given")
	await until(func(): return g.press._open_hand)
	var kept: String = g.press._his[2].id
	await press(g.press.his_rect(g.press._his[2]).get_center())
	await until(func(): return g.phase == g.Phase.BUILD)
	check(g.run.theirs == {kept: 1} and g.run.yours.size() >= 1 and g.said.contains("The Company printed itself"), "you keep the one you click, and the Company tells you what it took")
	await new_screens(g)
	await found_by_playing(g)
	await with_a_controller(g)
	await looking_away(g)
	await over_a_parcel(g)
	await at_the_fork(g)
	g.practice.stop()
	g.queue_free()
	for i in 3: await process_frame

## The whole game with a controller: the menus, the shop, an attempt, and being him.
func with_a_controller(g: Node) -> void:
	var on := func(c: Control) -> bool: return g.pad.on and g.pad.at.distance_to(Pad.place(c).get_center()) < 2.0
	g.to_title()
	for i in 5: await process_frame
	Records.runs = 2
	await tap(JOY_BUTTON_A)
	check(g.pad.active and on.call(g.front._items[0]) and g.phase == g.Phase.TITLE, "the first button you press on a controller only shows you where you are")
	await push(0, 1); await push(0, 1); await push(0, 1); await push(0, 1)
	check(on.call(g.front._items[4]) and g.front._items[4].is_hovered(), "the stick moves the ring, and what it's on lights up")
	await tap(JOY_BUTTON_A)
	check(g.front._mode == "settings" and on.call(g.front._items[0]), "the bottom button presses it")
	await tap(JOY_BUTTON_DPAD_LEFT); await tap(JOY_BUTTON_DPAD_LEFT)
	check(is_equal_approx(g.sound.volume_music, 0.8), "left and right turn the music down and up")
	await tap(JOY_BUTTON_DPAD_RIGHT); await tap(JOY_BUTTON_DPAD_RIGHT)
	await tap(JOY_BUTTON_B)
	check(g.front._mode == "title" and g.sound.volume_music == 1.0, "and the right one goes back")
	Records.retired = [0]
	await tap(JOY_BUTTON_A)
	check(g.front._mode == "couriers" and on.call(g.front._board._cards[0]), "New run opens the nine couriers, with the ring on one of them")
	await tap(JOY_BUTTON_B)
	check(g.front._mode == "title", "the right button leaves them")
	await tap(JOY_BUTTON_A)
	await push(1, 0)
	check(on.call(g.front._board._cards[1]) and g.front._board._at == 1, "the stick goes along them")
	await tap(JOY_BUTTON_A)
	await until(func(): return not g.front.visible)
	check(g.phase == g.Phase.DRAFT and g.run.wealth == 1 and g.run.ambition == 0, "a run starts from the controller")
	for i in 300:
		if g.press.ready_to_choose(): break
		await tap(JOY_BUTTON_A)
	check(g.press.ready_to_choose() and g.pad.at.distance_to(g.press.note_rect(1).get_center()) < 2.0, "a button hurries the press, and the ring waits on the middle note")
	await push(-1, 0)
	check(g.pad.at.distance_to(g.press.note_rect(0).get_center()) < 2.0, "the stick goes along them")
	await tap(JOY_BUTTON_A)
	await until(func(): return g.phase == g.Phase.BUILD)
	for i in 300:
		if not g.panels.gen.running and not g.panels.gen.waiting: break
		await tap(JOY_BUTTON_A)
	g.run.yours.clear()
	g.run.locks_left = 0      # whatever note that was, it isn't what this is about
	g.run.stock = Defs.FIRST_HAND.map(func(n): return {"n": n, "sold": false})
	g.run.money = 500
	await process_frame; await process_frame
	g.pad.go_to(g.panels.gen.ticket_rect(0).get_center())
	await tap(JOY_BUTTON_A)
	check(g.carried_stock == 0 and g.view.hover.x >= 0, "a number is picked up, and goes straight to a free place")
	await tap(JOY_BUTTON_B)
	check(g.carried_stock == -1 and g.run.layout.is_empty() and g.run.money == 500 and g.pad.at == g.panels.gen.ticket_rect(0).get_center(), "the back button puts it back")
	var seen := {}
	await tap(JOY_BUTTON_A)
	for i in 9:
		seen[g.view.hover.x] = true
		await tap(JOY_BUTTON_RIGHT_SHOULDER)
	check(seen.size() == 9, "a shoulder button goes through all nine rooms")
	await push(1, 0)
	var spot: Vector2i = g.view.hover
	await tap(JOY_BUTTON_A)
	check(g.run.layout.size() == 1 and Vector2i(g.run.layout[0].room, g.run.layout[0].slot) == spot and g.view.ghost == "", "and the bottom button puts it where the ring is")
	check(g.panels.gen.ticket_rect(1).has_point(g.pad.at), "then you're back at the numbers for the next one")
	g.pad.go_to(g.view.slot_point(spot.x, spot.y)); await process_frame; await process_frame
	await tap(JOY_BUTTON_A)
	check(g.carried_from == 0, "it can be picked up off the floor again")
	await tap(JOY_BUTTON_X)
	check(g.run.layout.is_empty() and g.run.money == 500 and g.view.ghost == "", "and sold from your hand")
	g.run.locks_left = 1
	await process_frame; await process_frame
	g.pad.go_to(g.view.door_point(Vector2i(0, 1))); await process_frame; await process_frame
	await tap(JOY_BUTTON_A)
	check(g.run.plan.locked.has(Vector2i(0, 1)) and g.run.locks_left == 0, "a door can be locked")
	g.run.plan.locked.clear()
	var came: Array = g.run.stock.map(func(s): return s.n)
	await tap(JOY_BUTTON_Y)
	check(g.run.stock.map(func(s): return s.n) != came, "one button asks for new numbers")
	check(g.panels.gen.waiting, "and then the machine waits for its button")
	for i in 300:
		if not g.panels.gen.running and not g.panels.gen.waiting: break
		await tap(JOY_BUTTON_A)
	g.pad.go_to(middle(g.panels.play_btn)); await process_frame; await process_frame
	await tap(JOY_BUTTON_A)
	check(g.phase == g.Phase.WATCH, "the ring can press Run simulation")
	for i in 20: await process_frame
	await tap(JOY_BUTTON_RIGHT_SHOULDER); await tap(JOY_BUTTON_RIGHT_SHOULDER)
	check(g.speed == 4, "the shoulders change the speed")
	await tap(JOY_BUTTON_START)
	var t: float = g.sim.t
	for i in 60: await process_frame
	check(g.front.visible and g.front._mode == "pause" and g.sim.t == t and on.call(g.front._items[0]), "Start stops everything")
	await tap(JOY_BUTTON_START)
	await until(func(): return not g.front.visible)
	for i in 10: await process_frame
	check(g.sim.t > t or g.sim.over, "and starts it again")
	# Pulled out halfway, it waits for you.
	Input.joy_connection_changed.emit(0, false)
	check(g.front.visible and not g.pad.active, "if the controller goes, the game stops")
	g.to_title()

	# Being him.
	g.play_as_him()
	await until(func(): return not g.front.visible)
	g.run.theirs = {"hustle": 1, "strike": 1}
	g.run.parcels = []      # the boxes have their own checks, and one of these would have him stop for it
	g.run.plan.boxes = []
	g.view.parcels = []
	for i in 40: await process_frame
	await tap(JOY_BUTTON_A)
	check(on.call(g.panels.play_btn) and g.phase == g.Phase.BUILD, "as him there's one thing to press")
	await tap(JOY_BUTTON_A)
	check(g.walking() and not g.pad.on, "and then there's no ring: the buttons are his")
	g.sim.coins = 900      # whatever the Company's put out, he gets as far as the doors
	await until(func(): return g.sim.x > 90.0)
	await tap(JOY_BUTTON_B)
	check(g.sim.cooldowns.dash > 0.0, "he dashes")
	await until(func(): return g.sim.dash_t <= 0.0)
	await tap(JOY_BUTTON_X)
	check(g.sim.cooldowns.hustle > 0.0, "he hustles")
	await until(func(): return g.sim.hustle_t <= 0.0)
	button(JOY_BUTTON_Y, true)
	check(g._you._asked.has("strike"), "and he strikes")
	button(JOY_BUTTON_Y, false)
	stick(-1, 0)
	var x: float = g.sim.x
	for i in 12: await process_frame
	check(g.sim.x < x, "pushing left holds him back")
	stick(0, 0)
	await until(func(): return g.at_fork())
	t = g.sim.t
	await tap(JOY_BUTTON_A)
	for i in 60: await process_frame
	check(g.at_fork() and g.sim.t == t, "at a fork everything waits, whatever else you press")
	await push(0, -1)
	await until(func(): return g.sim.next_cell >= 0)
	check(g.sim.next_cell == g.sim.plan.ways(0).reduce(func(a, b): return a if g.view.door_point(Vector2i(0, a)).y < g.view.door_point(Vector2i(0, b)).y else b), "up is the higher door")
	check(g.sim.t - t < 0.1, "and he's off at once")
	await until(func(): return g.at_fork() or g.sim.over)
	var cell: int = g.sim.cell
	check(g.at_fork(), "he gets to the next fork (room %d, %d coins, %.1f s, over %s, still %.1f, debt %.1f)" % [cell, g.sim.coins, g.sim.t, g.sim.over, g.sim.still_t, g.sim.debt])
	if not g.at_fork(): return
	check(g.sim.want == -1 and not g.sim.scouting, "and nobody tells him which door the Company would like")
	var lower: int = g.fork.doors()[1]
	await press(g.view.door_point(Vector2i(cell, lower)))
	await until(func(): return g.sim.next_cell >= 0 or g.sim.cell != cell)
	check(g.sim.next_cell == lower and not g.pad.active, "a door can be clicked too, and then the controller's hints go")
	await until(func(): return g.at_fork() or g.sim.next_cell < 0 and g.sim.x > g.sim.mid_x() - 60.0)
	key(KEY_W)
	await until(func(): return g.sim.next_cell >= 0)
	check(g.sim.t > 0.0 and g._leaning == 0, "a door picked just before he gets there counts")

## Every room's thing can be built, you can see what a floor does to him before he walks it, and your hand's on the door you want.
func at_the_fork(g: Node) -> void:
	for dept in Defs.DEPTS.size(): for cell in range(1, 8):
		var n := Node3D.new()
		var things := RoomThings.new()
		things.pale = Kit.print_pale(Look.INK)
		things.dark = things.pale
		things.lamp = City.glow(Look.INK)
		things.build(n, Defs.ROOMS_ON[dept][cell].thing, dept)
		if n.find_children("*", "MeshInstance3D", true, false).size() < 5: check(false, "there's nothing in %s" % Defs.ROOMS_ON[dept][cell].name)
		n.free()
	g.new_run()
	g.panels.payslip.finish()
	await numbers(g)
	g.run.parcels = []
	g.run.plan.boxes = []
	g.view.parcels = []
	g.run.layout = [{"kind": "bill", "room": 1, "slot": 1, "grade": 2, "n": -1, "paid": 10}, {"kind": "bill", "room": 2, "slot": 1, "grade": 2, "n": -1, "paid": 10}]
	g._changed()
	await until(func(): return not g.view.forks.is_empty())
	check(g.view.forks.size() == 4 and g.view.forks[0].want == 1 and g.view.forks[0].likes == 3, "while you build, your hand's on one door and his feet are at the other: %s" % [g.view.forks[0]])
	g.press_play()
	await until(func(): return g.sim.want >= 0 or g.sim.looking())
	check(g.sim.want == 1 and not g.sim.looking(), "he's barely in, and there's a hand on the door you want")
	await until(func(): return g.sim.look_t > 0.3)
	check(g.view._points > 0.0 and g.view._lit[1] > 0.2 and g.view._lit[3] > 0.2, "and the lights are on in both rooms ahead")
	await until(func(): return g.sim.next_cell >= 0)
	check(g.view._pick.got == (g.sim.next_cell == 1) and g.view.name_of(g.sim.next_cell) in ["Canteen", "Post Room"], "then it's a thumb up or a thumb down")
	g.to_title()

## Another tab, another window. It stops, goes quiet, and stays stopped till you say.
func looking_away(g: Node) -> void:
	g.new_run()
	g.panels.payslip.finish()
	await numbers(g)
	g.press_play()
	g.sim.coins = 900      # he's got to still be walking when we look back
	for i in 30: await process_frame
	var t: float = g.sim.t
	g.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	for i in 90: await process_frame
	check(g.front.visible and g.front._mode == "pause" and g.sim.t == t and AudioServer.is_bus_mute(0), "look away and it stops, without a sound")
	g.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
	for i in 90: await process_frame
	check(g.front.visible and g.sim.t == t and not AudioServer.is_bus_mute(0), "come back and it's still waiting for you")
	key(KEY_ESCAPE)
	await until(func(): return not g.front.visible)
	g.front.pause_away = false
	g.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	for i in 5: await process_frame
	check(not g.front.visible and not AudioServer.is_bus_mute(0), "unless you've asked it not to")
	g.front.pause_away = true
	g.to_title()
	g.sound.toggle_mute()
	g.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	for i in 5: await process_frame
	check(g.front._mode == "title" and not g.front.pausing(), "on the title page there's nothing to stop")
	g.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
	check(AudioServer.is_bus_mute(0), "and if you'd turned the sound off it's still off")
	g.sound.toggle_mute()
	g.letter.open(Story.LETTERS[0], 30)
	g.front.visible = false
	t = g.letter._t
	g.letter._process(30.0)
	check(g.letter._t - t < 0.06, "half a minute away isn't half a minute of his letter")
	g.letter.visible = false

## Opens a floor on his third try with a Bowler Hat in every room he could go to first.
func with_boxes(g: Node, id := "hat") -> void:
	g.run = RunState.new(5, 1, 1)
	g.run.attempt = 3
	g._begin()
	g.panels.payslip.finish()
	await numbers(g)
	g.run.parcels = g.run.plan.ways(0).map(func(c): return Parcels.box(id, c, 3))
	g.run.plan.boxes = g.run.plan.ways(0)
	g.view.parcels = g.run.parcels
	for i in 50: await process_frame

## He's found a parcel. Everything stops, and it's him who says, or you if you're him.
func over_a_parcel(g: Node) -> void:
	await with_boxes(g)
	var cost: int = Parcels.price("hat", 3)
	var cell: int = g.run.parcels[0].cell
	check(g.view._boxes.size() == 2, "the boxes are in their rooms while you build")
	click(g.view.parcel_point(cell), false); await process_frame; await process_frame
	check(g.view.looking_at == cell and g.label.visible, "point at one and you can read its label")
	click(Vector2(640, 700), false); await process_frame; await process_frame
	check(g.view.looking_at == -1 and not g.label.visible, "and it goes again")

	# As him, with the keys.
	g.walk_it()
	g.pick_door(-1)
	await until(func(): return g.at_fork() or g.at_box())
	g.pick_door(-1)
	await until(func(): return g.at_box())
	key(KEY_UP)
	check(g.at_box() and g._you.verdict < 0, "the key you were pressing for a door doesn't buy anything")
	var was := [g.sim.x, g.sim.clock, g.sim.coins, g.sim.room_time]
	for i in 240: await process_frame
	check(g.at_box() and g.label.visible and was == [g.sim.x, g.sim.clock, g.sim.coins, g.sim.room_time], "over a parcel everything stops until you've said")
	hold(KEY_SPACE, true); await process_frame; hold(KEY_SPACE, false)
	key(KEY_E); await process_frame
	check(g.at_box() and g._you._asked.is_empty(), "and nothing else does anything")
	key(KEY_ESCAPE)
	for i in 30: await process_frame
	var t: float = g.sim.parcel.t
	key(KEY_UP)
	for i in 30: await process_frame
	check(g.front.visible and not g.label.visible and g.sim.parcel.t == t and g._you.verdict < 0, "the pause menu goes on top, and you can't buy anything through it")
	key(KEY_ESCAPE)
	await until(func(): return not g.front.visible)
	await process_frame
	check(g.at_box() and g.label.visible, "and then he's still standing there")
	key(KEY_UP)
	await until(func(): return not g.sim.deciding())
	check(g.sim.boxed.has("hat") and g.sim.coins == was[2] - cost and g.view.vault == 0, "up buys it, at the price on the label")
	await until(func(): return g.view._courier._got.has("hat"))
	check(g.view._courier._got.hat != null and not g.label.visible, "and he puts it on")
	check(g.run.parcels.all(func(p): return p.state == "waiting"), "walking it yourself doesn't use up the parcel")

	# With the mouse, and with a controller.
	for how in ["mouse", "pad buys", "pad leaves"]:
		await with_boxes(g)
		g.walk_it()
		await until(func(): return g.at_fork())
		g.pick_door(1)
		await until(func(): return g.at_box())
		await until(func(): return g.sim.parcel.t > 0.5)
		var had: int = g.sim.coins
		match how:
			"mouse":
				await press(Vector2(640, 300))
				check(g.at_box(), "a click somewhere else doesn't count")
				await press(g.label.answer_at(1).get_center())
			"pad buys": await tap(JOY_BUTTON_A)
			"pad leaves": await push(0, 1)
		await until(func(): return not g.sim.deciding())
		var buys: bool = how == "pad buys"
		check(g.sim.boxed.has("hat") == buys and g.sim.coins == had - (cost if buys else 0) and g.sim.parcels.any(func(p): return p.state == ("bought" if buys else "left")), "%s" % {"mouse": "a click on Leave it leaves it", "pad buys": "A buys it", "pad leaves": "pushing down leaves it"}[how])
		await until(func(): return g.sim.x > was[0] + 60.0 or g.at_fork())
		check(not g.at_box(), "and he walks on")
	check(g.view._boxes.values().all(func(b): return not b.opened()), "a box he's left stays shut")
	click(Vector2(640, 300), false)

	# He can't afford it, so there's nothing to ask you.
	await with_boxes(g)
	g.walk_it()
	g.sim.coins = cost
	await until(func(): return g.at_fork())
	g.pick_door(1)
	await until(func(): return g.sim.deciding())
	check(not g.at_box() and not g.sim.parcel.can, "with no money to spare he isn't asked")
	await until(func(): return not g.sim.deciding())
	check(g.sim.coins == cost and g.sim.boxed.is_empty(), "and he goes on with what he had")

	# When he chooses for himself, closing the window over a parcel loses nothing.
	Records.path = "user://test_parcels.cfg"
	await with_boxes(g)
	g.press_play(7)
	g._set_speed(4)
	await until(func(): return g.sim.deciding())
	var then := [g.sim.parcel.id, g.sim.parcel.price, g.sim.parcel.can, g.sim.parcel.get("will"), g.sim.coins, g.sim.cell]
	g.run.save()
	g._set_speed(0)
	t = g.sim.parcel.t
	for i in 30: await process_frame
	check(g.sim.parcel.t == t and g.label.visible, "Pause holds the pencil still")
	g.to_title()
	for i in 5: await process_frame
	check(not g.label.visible, "his label doesn't follow you to the title page")
	g.carry_on()
	check(g.phase == g.Phase.WATCH and g.sim.parcels.size() == 2, "left over a parcel, he sets off again with both of them still there")
	g._set_speed(4)
	await until(func(): return g.sim.deciding())
	check(then == [g.sim.parcel.id, g.sim.parcel.price, g.sim.parcel.can, g.sim.parcel.get("will"), g.sim.coins, g.sim.cell], "and comes to the same one with the same mind")
	await until(func(): return not g.sim.deciding())
	check(g.sim.boxed.has("hat") == then[3], "and does what the pencil said")
	RunState.drop_saved()
	Records.path = ""
	g.to_title()

func button(b: int, down: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = b; e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func tap(b: int) -> void:
	button(b, true); await process_frame; await process_frame
	button(b, false); await process_frame; await process_frame

func stick(x: float, y: float) -> void:
	for a in [[JOY_AXIS_LEFT_X, x], [JOY_AXIS_LEFT_Y, y]]:
		var e := InputEventJoypadMotion.new()
		e.axis = a[0]; e.axis_value = a[1]
		Input.parse_input_event(e)
	Input.flush_buffered_events()

func push(x: float, y: float) -> void:
	stick(x, y); await process_frame; await process_frame
	stick(0, 0); await process_frame; await process_frame

## The v1.1 screens: the generator's button, his payslip, the nine couriers, financial stress and the two words at the end.
func new_screens(g: Node) -> void:
	var gen: Control = g.panels.gen
	var slip: RefCounted = g.panels.payslip
	var tap := func(code: int) -> void: hold(code, true); await process_frame; hold(code, false); await process_frame
	Records.clear_memory()
	check(Defs.VERSION.begins_with("v"), "the title page has a version to show")

	# The very first run goes straight to the first courier, and prints him a payslip before the generator comes out.
	g.to_title()
	await until(func(): return g.front._items.size() > 1)
	for i in 2:      # an unfinished run makes it ask first
		if g.front._items[0].big == Story.UI.carry_on: await press(middle(g.front._items[1]))
		elif g.front.visible and g.front._mode == "title": await press(middle(g.front._items[0]))
	await until(func(): return not g.front.visible)
	check(g.phase == g.Phase.BUILD and g.run.wealth == 0 and g.run.ambition == 0, "the first run ever skips the board and starts with the first courier")
	check(not slip.done() and gen.waiting and gen._at > 0.0, "his payslip prints before the generator comes out")
	await tap.call(KEY_SPACE)
	check(slip.done() and gen.waiting and not gen.running, "pressing early only hurries the payslip")
	check(slip._lines[0].small == Story.UI.slip_first and slip.so_far() == g.run.coins(), "it says it's his first, and what it comes to is what he walks in with")
	await until(func(): return gen._at <= 0.0)
	for i in 400: await process_frame
	check(gen.waiting and not gen.running, "the generator never starts by itself")
	check(gen.pad_spots() == [gen.button_rect()] and gen.button_rect().has_point(Vector2(640, 366)), "its button is the one thing to point at")
	await tap.call(KEY_ENTER)
	check(gen.running and not g.run.stock.any(func(s): return s.has("new")), "a key presses it")
	check(gen._end < 9.0, "and it doesn't go on and on")
	await tap.call(KEY_SPACE)
	check(gen.running and gen._rush > 1.0 and gen._t < gen._end, "another press hurries it")
	await tap.call(KEY_SPACE)
	await until(func(): return not gen.running)
	check(gen.pad_spots().is_empty() and g.run.stock.size() == Defs.HAND, "and the one after that finishes it")
	var before: Array = g.run.stock.map(func(s): return s.n)
	await press(gen.key_rect().get_center())
	check(gen.waiting and not gen.running and g.run.money < Defs.BUDGET[0][0], "new numbers wait for the button as well")
	gen.rest()
	check(g.run.stock.map(func(s): return s.n) != before, "and they're new")

	# His pay next time, with everything that changes it.
	g.run.money = 9000
	g.run.stock[0] = {"n": 102, "sold": false}
	await press(gen.ticket_rect(0).get_center()); await press(g.view.slot_point(0, 0))
	g.press_play()
	var counts: Array = Defs.STRESS.map(func(s): return s[1])
	check(g.sim.stress() == counts[0] and g.panels.clock._would == counts[0], "the clock says what going broke now would cost him")
	g.sim.may_card = false
	g.sim.coins = 1; g.sim.hours = Defs.COOLING_DOORS; g.sim._fee(1)
	for e in g.sim.events.duplicate(): g._on_event(e)
	await until(func(): return g.panels.clock._stress > 0 or g.phase == g.Phase.REPORT)
	check(g.panels.clock._stress == counts[0], "it lands on the clock when it happens")
	await until_report(g)
	check(g.run.result.extra.get("stress", 0) == counts[0] and Story.report(g.run, g.sim).sum.contains("financial stress"), "and the report says what it was for")
	var last: FloorSim = g.sim
	var r: Dictionary = g.run.result
	check(r.paid == Defs.wage(0) and r.took > 0 and r.put_in >= 0, "the report knows where his money went")
	for raised in [true, false]:
		g.run.raised = raised
		var why: String = slip._written(g.run)[0].small
		check(why == (Story.UI.slip_up % Defs.wage(0) if raised else Story.UI.slip_frozen), "his payslip calls out the raise, or says he didn't get one")
	g.run.raised = true
	g.run.yours["inflation"] = 1
	g.run.theirs["raise"] = 2
	var lines: Array = slip._written(g.run)
	check(lines.reduce(func(sum, l): return sum + (l.n if l.n != null else 0), 0) == g.run.coins(), "every line on it adds up to what he walks in with")
	check(lines.any(func(l): return l.n != null and l.n < 0), "and what your power-ups take off is a line of its own")
	g.phase = g.Phase.DRAFT
	g._to_build()
	check(not slip.done() and slip._prices, "the second one says your prices went up too")
	slip.finish()
	await until(func(): return slip.done())
	g._to_build()
	check(slip.done(), "coming back to the same try doesn't print it again")

	# The board.
	Records.runs = 1
	g.to_title()
	await until(func(): return g.front._items.size() > 1)
	g.front._who(false)
	var board: Control = g.front._board
	await process_frame
	check(board.pad_spots().size() == 2, "to begin with there's one courier to pick, and the way back")
	await press(middle(board._cards[4]))
	check(g.front.visible and not board._gone, "a locked one can't be picked")
	await tap.call(KEY_RIGHT)
	check(board._at == 0, "and the arrows don't stop on one")
	await tap.call(KEY_ESCAPE)
	check(g.front._mode == "title", "Escape goes back to the title page")
	Records.retired = [0]
	g.front._who(false, 0)
	check(not board._cards[0].stamped and not board._cards[1].open and board.pad_spots().is_empty(), "one who's just retired hasn't been stamped yet")
	await until(func(): return board.settled())
	check(board._cards[0].stamped and board._cards[1].open and board._cards[3].open and not board._cards[4].open, "he's stamped, and the ones beside and below him open")
	check(board.pad_spots().size() == 4, "and can be pointed at")
	board._at = 0
	await tap.call(KEY_RIGHT)
	check(board._at == 1, "the arrows move along them")
	await tap.call(KEY_ENTER)
	await until(func(): return not g.front.visible)
	check(g.run.wealth == 1 and g.run.ambition == 0 and g.run.money == Defs.BUDGET[1][0], "picking one starts a run with him, on his budget")
	check(g.run.coins() > Defs.WAGE and slip._lines.size() > 1 and Story.who(g.run) == "%s, %s" % [Defs.WEALTH[1].name, Defs.AMBITION[0].name], "his family's money is on his payslip, and who he is is under his name")
	g.to_title()
	await until(func(): return g.front._items.size() > 1)
	Records.retired = range(9)
	g.front._who(false, 8)
	check(Records.job_done(), "retiring the strongest finishes the job")
	await until(func(): return board.settled())
	check(board._cards.all(func(c): return c.stamped), "and then they're all stamped")

	# Oppressed, and then Retired.
	g.run.staged = false
	g.front.show_ending(Story.ending(g.run, last), false, Defs.END_AGE)
	check(is_equal_approx(g.front._t, -g.front.OPPRESSED - g.front.RETIRED) and g.front.OPPRESSED < 1.0 and g.front._items.is_empty(), "a win opens on one word, for less than a second")
	await until(func(): return g.front._t >= -g.front.RETIRED)
	check(g.front._t < 0.0 and not g.front._face.visible, "then the other, and nothing else")
	await until(func(): return g.front._t >= 0.0)
	await process_frame
	check(g.front._face.visible, "and then the page")

## What whole runs turned up (round 3): things that only go wrong on a slow machine, or when you leave in the middle.
func found_by_playing(g: Node) -> void:
	g.new_run(1, 1)
	g.run.dept = Building.STUFF.find("stand")
	g._open_floor()
	await process_frame
	var w: Node3D = g.view.watchers
	var highest := 0.0
	for i in 21:      # five pictures a second, at 4x
		w.advance(0.2, w._homes[0].origin, true)
		highest = maxf(highest, w._turn[0])
	check(w._tags.size() > 0 and highest > 0.5 and highest < 2.0, "the spring boxes don't fly off on a slow machine")
	g.run.stock.clear(); g.run.parcels.clear()
	g.run.pending_draw = true
	g._begin()
	check(g.phase == g.Phase.DRAFT and g.run.stock.is_empty() and g.run.parcels.is_empty(), "coming back to the press doesn't bring tomorrow's numbers or boxes with it")
	g.new_run(1, 1)
	g.run.theirs = {"raise": 2}; g.run.yours = {"inflation": 1, "rent_rise": 1}; g.run.kept = 9
	g.run.layout = [at("loan", 0, 0)]
	g._to_build(); g.panels.gen.rest()
	var slip: RefCounted = g.panels.payslip
	slip._run = null; slip.start(g.run); slip.finish()
	slip.advance(0.1, g.sound, true); slip.advance(1.0, g.sound, true)
	check(slip._lines.size() > 3 and slip._up == 0.0, "a long payslip stays down while you read it")
	slip.advance(5.0, g.sound, true); slip.advance(1.0, g.sound, true)
	check(slip._up == 1.0, "then it rolls up, if it's in front of a trap")
	slip.advance(1.0, g.sound, true, slip.AT + Vector2(20, 20))
	check(slip._up == 0.0, "and comes down again when you point at it")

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

func hold(code: int, down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = down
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
	if only.is_empty() or only.has("rules"): rules(); parcels(); forks(); wants(); whole_run(); attempts(); couriers(); any_run()
	if only.is_empty() or only.has("loot"): loot(); new_traps()
	if only.is_empty() or only.has("powers"): power_ups(); on_him()
	if only.is_empty() or only.has("controls"): await controls()
	print("%d checks, %d failed" % [ran, failed])
	quit(1 if failed else 0)
