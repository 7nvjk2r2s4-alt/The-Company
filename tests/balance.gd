extends SceneTree
## Plays whole runs with a simple bot and prints how each one went:
##   godot --headless --path . -s tests/balance.gd -- <runs> <seed> [care] [calls] [power-ups]
## care:  how many floors it compares before each attempt (1 is careless, 6 is thoughtful).
##        0 plays like somebody patient: it moves one trap at a time and watches where the ghosts fall.
## calls: mix, hold or bait (always the same call), or beat (Hold, Hold, Bait for ever, whatever is going on).
## power-ups: names with commas between. Put a number first and it gets them before that attempt.
## In the output, h and b are the calls, capital when right. The number is the years it cost him,
## and | means he got through the gate.

var rng := RandomNumberGenerator.new()
var calls: Array = ["hold", "bait"]
var care := 4
var style := "mix"
var quick := OS.get_environment("QUICK") != ""      # nobody retires: every run goes to the top, and the age he gets out at says how hard it was
const GATE_WORTH := 14.0          # what a whole gate's worth of attempts feels worth, in years
const PACKET_WORTH := 0.5       # and what a year in the packet does

## Spends a random share of the money on random traps in rooms he can reach.
func random_floor(run: RunState) -> void:
	while run.layout.size() > 0: run.sell(0)
	var keep := int(run.money * [0.0, 0.0, 0.25, 0.5, 0.7][rng.randi_range(0, 4)])
	var slots := []
	var odds := run.plan.room_odds([])
	for r in run.plan.slots.size():
		if odds[r] <= 0.0: continue
		for s in run.plan.slots[r]: slots.append(Vector2i(r, s))
	while slots.size() > 0:
		var kinds := Defs.TOOL_ORDER.filter(func(k): return run.price(k) <= run.money - keep)
		if kinds.is_empty(): break
		run.buy(kinds[rng.randi_range(0, kinds.size() - 1)], slots.pop_at(rng.randi_range(0, slots.size() - 1)))

## What a player might feel an attempt was worth, in years. A year in the packet is a year he might
## lose, a floor only has so many attempts in it, and money matters less the more of it there is.
func worth(run: RunState, sim: FloorSim) -> float:
	var coin := 1.0 / (90.0 + run.money * 0.25)
	var v := float(sim.years_now()) + sim.earned() * coin
	var right := sim.end == ("broke" if sim.called == "hold" else "short")
	if right and sim.called == "hold": v += sim.wage_now() * PACKET_WORTH
	if not right: v -= run.packet * PACKET_WORTH
	var chips := sim.earned() / Defs.WHIP_ROUND
	var gate := float(sim.toll if sim.escaped else mini(sim.toll, sim.paid + chips) - sim.paid_before) / sim.toll
	v -= gate * GATE_WORTH
	if sim.escaped: v -= (sim.coins + (run.packet_coins if sim.called == "bait" else 0)) * 0.01
	if run.floor_no == 4 and (sim.escaped or sim.paid + chips >= sim.toll) and run.age() + sim.years_now() < run.end_age: v -= 10.0
	if run.age() + sim.years_now() >= run.end_age and not sim.escaped: v += 20.0
	return v

## How ten ghosts make this floor look, for one call with this many more years in the packet.
func looks_like(run: RunState, call: String, more := 0) -> float:
	var cost := 0
	for i in more:
		if not run.can_stuff(): break
		cost += run.stuff_cost()
		run.stuff()
	var sum := 0.0
	var g := run.ghosts(call)
	for i in (4 if care == 0 else 3):
		var sim := g.run.practice(g.dice + i if care == 0 else rng.randi(), call)
		sim.run_to_end()
		sum += worth(run, sim)
	while run.can_unstuff(): run.unstuff()
	return sum / (4 if care == 0 else 3) - cost / (90.0 + run.money * 0.25)

func more_for(run: RunState, call: String) -> int: return 0 if call == "hold" or run.attempt == 1 else [0, 0, 1, 2, 4, 7][rng.randi_range(0, 5)]

## Starts from the best of four rough floors and fiddles: add one, move one, take one away, keep it if the ghosts look better.
func patient(run: RunState) -> Array:
	var pick := ["hold", 0]
	var top := -1e9
	var start := []
	for i in 4:
		random_floor(run)
		for c in calls:
			var v := looks_like(run, c)
			if v > top: top = v; pick = [c, 0]; start = run.layout.duplicate(true)
	while run.layout.size() > 0: run.sell(0)
	for t in start: run.buy(t.kind, Vector2i(t.room, t.slot))
	for i in 8:
		var was := run.layout.duplicate(true)
		var slot := Vector2i(rng.randi_range(0, 8), 0)
		slot.y = rng.randi_range(0, run.plan.slots[slot.x] - 1)
		if run.layout.size() > 0 and rng.randf() < 0.5: run.sell(rng.randi_range(0, run.layout.size() - 1))
		if rng.randf() < 0.8: run.buy(Defs.TOOL_ORDER[rng.randi_range(0, 4)], slot)
		var better := false
		for c in calls:
			var more := more_for(run, c)
			var v := looks_like(run, c, more)
			if v > top: top = v; pick = [c, more]; better = true
		if better: continue
		while run.layout.size() > 0: run.sell(0)
		for t in was: run.buy(t.kind, Vector2i(t.room, t.slot))
	# Then it leans on the button and watches the men.
	if calls.has("bait") and run.attempt > 1:
		for more in [1, 2, 3, 5, 8, 12]:
			var v := looks_like(run, "bait", more)
			if v > top: top = v; pick = ["bait", more]
	return pick

var shown := [0, 0, 0, 0, 0]
var best_seen := 0
func saw(id: String) -> void:
	var r: int = PowerUps.YOURS[id].rarity
	shown[r] += 1
	if r != PowerUps.MERGER: best_seen = maxi(best_seen, r)

## Six of the practice men, and how far the middle one gets: 0 to 1 is the walk, 1 to 2 is the gate filling.
func six(g: Ghosts) -> Array: return range(6).map(func(i): return g.play(i))
func how_far(end: String, x: float, paid: int, toll: int) -> float: return 2.0 if end == "through" else (1.0 + float(paid) / toll if end == "short" else x / 1590.0)
func middle(men: Array) -> float:
	var far := men.map(func(m): return how_far(m.end, m.x, m.toll - m.short, m.toll))
	far.sort()
	return (far[2] + far[3]) / 2.0

func draft(run: RunState) -> void:
	run.take(run.deal_theirs().pick)
	run.deal()
	for id in run.hand: saw(id)
	# It gambles a note while it can spare the money, but never an epic it already likes.
	var tries := 0
	while tries < 3 and run.hand.size() > 1:
		var low := run.hand[0]
		for id in run.hand: if PowerUps.YOURS[id].rarity < PowerUps.YOURS[low].rarity: low = id
		if not run.can_reprint(low) or run.reprint_cost() > run.money * 0.12: break
		var made := run.reprint(low)
		if made.ok: saw(made.id)
		tries += 1
	take_best(run)

func take_best(run: RunState) -> void:
	if run.hand.is_empty(): return
	var best := run.hand[rng.randi_range(0, run.hand.size() - 1)]
	for id in run.hand: if PowerUps.YOURS[id].rarity > PowerUps.YOURS[best].rarity: best = id
	run.take(best)
	while run.locks_left > 0:
		var doors := []
		for a in 9: for b in run.plan.ways(a): if run.plan.can_lock(Vector2i(a, b)): doors.append(Vector2i(a, b))
		if doors.is_empty(): break
		run.lock_door(doors[rng.randi_range(0, doors.size() - 1)])

func _init() -> void:
	Records.path = ""
	var args := OS.get_cmdline_user_args()
	var runs := int(args[0]) if args.size() > 0 else 6
	rng.seed = int(args[1]) if args.size() > 1 else 1
	seed(rng.seed)
	if args.size() > 2: care = int(args[2])
	if args.size() > 3: style = args[3]
	var tally := {"held": 0, "outs": [], "long": 0, "out": 0, "attempts": 0, "floors": 0, "right": 0, "legendary": 0, "sure": 0, "odds": 0.0, "holds": 0, "hold_right": 0, "taken": 0, "had": 0, "secs": 0.0, "stuffed": 0, "cards": 0, "wins": 0, "filled": 0, "letters": 0, "watched": 0, "moved": 0}
	var ends := {"broke": 0, "short": 0, "through": 0}
	var by := {}                 # floor and call -> [attempts, seconds, seconds at the gate, longest, over in his first two rooms, settled]
	var minutes := []
	for n in runs:
		Records.held = 0
		Records.runs = n
		best_seen = 0
		var spent := 0.0
		var run := RunState.new(rng.randi())
		if quick: run.end_age = 999
		if n > 0:
			run.opening_draw()
			take_best(run)
		var given: Array = Array(args[4].split(",")) if args.size() > 4 else []
		var from := 1
		if given.size() > 0 and given[0].is_valid_int(): from = int(given.pop_front())
		if from == 1: for id in given: run.take(id)
		if n == 0: print("CALLS %s, care %d, starts with %s" % [style, care, run.yours if run.yours.size() > 0 else "nothing"])
		var line := ""
		while not run.won() and not run.lost():
			if from > 1 and run.attempt == from and not run.pending_draw:
				for id in given: run.take(id)
				from = 0
			calls = ["hold", "bait"] if style == "mix" else ([style] if style != "beat" else ["bait" if (run.attempt % 3) == 0 else "hold"])
			calls = calls.filter(func(c): return run.can_call(c))
			if calls.is_empty(): calls = ["hold"]
			var pick := ["hold", 0]
			if care == 0: pick = patient(run)
			else:
				var best := []
				var top := -1e9
				for i in care:
					random_floor(run)
					for c in calls:
						var more := more_for(run, c)
						var sc := looks_like(run, c, more)
						if sc > top:
							top = sc
							best = run.layout.duplicate()
							pick = [c, more]
				while run.layout.size() > 0: run.sell(0)
				for t in best: run.buy(t.kind, Vector2i(t.room, t.slot))
			var call: String = pick[0]
			for i in pick[1]: tally.stuffed += int(run.stuff())
			var held := run.packet
			var g := run.ghosts(call)
			var men := six(g) if not quick else [g.play(0)]
			var fell := {}
			for m in men: fell[m.end] = fell.get(m.end, 0) + 1
			tally.sure += int(fell.values().max() == 6)
			var sim := run.start_attempt(rng.randi(), call)
			var at := {}
			var gate_t := 0.0
			while not sim.over and sim.t < 300.0:
				sim.step()
				if sim.at_gate(): gate_t += sim.STEP
				if not quick: for mark in [15, 35]: if not at.has(mark) and sim.t >= mark: at[mark] = middle(six(run.ghosts_from(sim)))
				for e in sim.events: if e.type == "scratch_over": tally.wins += int(e.n > 0)
				sim.events.clear()
			if at.has(15):
				var then: float = at.get(35, how_far(sim.end, sim.x, sim.paid, sim.toll))
				tally.watched += 1
				tally.moved += int(absf(then - at[15]) >= 0.1)
			var k := "%d %s" % [run.floor_no + 1, call]
			if not by.has(k): by[k] = [0, 0.0, 0.0, 0.0, 0, 0]
			by[k][0] += 1; by[k][1] += sim.t; by[k][2] += gate_t; by[k][3] = maxf(by[k][3], sim.t); by[k][4] += int(sim.room < 2 and sim.end == "broke"); by[k][5] += int(fell.values().max() == 6)
			spent += sim.t
			tally.cards += int(sim.carded)
			run.finish_attempt(sim)
			tally.odds += fell.get("broke" if call == "hold" else "short", 0) / 6.0
			var r := run.result
			tally.filled += int(r.filled)
			line += " %s%d%s(%d/%d)%s" % [call[0].to_upper() if r.right else call[0], r.years, "+%d" % held if call == "bait" else "", r.gate_now, sim.toll, "|" if sim.escaped else (";" if r.filled else "")]
			ends[sim.end] += 1
			tally.right += int(r.right)
			tally.holds += int(call == "hold")
			tally.hold_right += int(call == "hold" and r.right)
			tally.taken += sim.earned(); tally.had += sim.start_coins
			tally.secs += sim.t
			tally.long += int(sim.t > 75.0)
			tally.attempts += 1
			if sim.earned() > 900:
				var kinds := {}
				for t in run.layout: kinds[t.kind] = kinds.get(t.kind, 0) + 1
				line += " [%s %s, debt %d]" % [run.yours, kinds, sim.peak_debt]
			if not sim.escaped and not run.won(): draft(run)
			if r.climbed and not run.lost(): run.send_to(run.next_depts()[rng.randi_range(0, run.next_depts().size() - 1)])
		tally["out" if run.lost() else "held"] += 1
		if run.lost(): tally.outs.append(run.age())
		tally.letters += run.delivered.size()
		tally.floors += mini(run.floor_no + 1, 5)
		tally.legendary += int(best_seen >= PowerUps.LEGENDARY)
		minutes.append(spent / 60.0)
		print("RUN %s floor %d, age %d, %d attempts, money %d, pressed %d:%s" % ["held" if not run.lost() else "OUT ", mini(run.floor_no + 1, 5), run.age(), run.attempt - 1, run.money, run.presses, line])
	print("CALLS hold %d%% of the time, right %d%%; bait right %d%% | %.0f%% of his coins taken" % [100 * tally.holds / tally.attempts, 100 * tally.hold_right / maxi(1, tally.holds), 100 * (tally.right - tally.hold_right) / maxi(1, tally.attempts - tally.holds), 100.0 * tally.taken / tally.had])
	print("RUNS %d held, %d out | %.1f attempts of %.0f s | %.1f floors | %d%% right | broke %d%% short %d%% through %d%% | %d runs saw a legendary | %d%% foregone, ghosts said %d%% | %d%% over 75 s | out at %s" % [
		tally.held, tally.out, tally.attempts / float(runs), tally.secs / tally.attempts, tally.floors / float(runs), 100 * tally.right / tally.attempts,
		100 * ends.broke / tally.attempts, 100 * ends.short / tally.attempts, 100 * ends.through / tally.attempts, tally.legendary, 100 * tally.sure / tally.attempts, 100 * tally.odds / tally.attempts, 100 * tally.long / tally.attempts, tally.outs])
	print("PACKET %.1f years stuffed a run | %.1f cards a run, %d won | staff opened %.1f gates a run | %.1f letters a run" % [tally.stuffed / float(runs), tally.cards / float(runs), tally.wins, tally.filled / float(runs), tally.letters / float(runs)])
	print("SHOWN a run: %s" % ", ".join(range(5).map(func(r): return "%.2f %s" % [shown[r] / float(runs), PowerUps.RARITY[r].name])))
	var keys := by.keys()
	keys.sort()
	for k in keys: print("FLOOR %s: %d, %.0f s (%.0f at the gate), longest %.0f, %d over in two rooms, %d settled" % [k, by[k][0], by[k][1] / by[k][0], by[k][2] / by[k][0], by[k][3], by[k][4], by[k][5]])
	minutes.sort()
	print("MINUTES watching a run: middle %.1f, longest %.1f | seconds 15 to 35 moved him in %d of %d" % [minutes[minutes.size() / 2], minutes[-1], tally.moved, tally.watched])
	quit()
