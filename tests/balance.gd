extends SceneTree
## Plays whole runs with a simple bot and prints how each one went:
##   godot --headless --path . -s tests/balance.gd -- <runs> <seed> [care] [calls] [power-ups]
## care:  how many floors it compares before each attempt (1 is careless, 6 is thoughtful).
##        0 plays like somebody patient: it moves one trap at a time and watches where the ghosts fall.
## calls: mix, hold or bait. The last two always make the same call.
## In the output, h and b are the calls, capital when right. The number is the years it cost him,
## and | means he got through the gate.

var rng := RandomNumberGenerator.new()
var calls: Array = ["hold", "bait"]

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

## What a player might feel an attempt was worth: years first, money second, and a gate lost hurts more higher up.
func worth(run: RunState, sim: FloorSim) -> float:
	var coin := 1.0 / (90.0 + run.money * 0.25)      # money matters less the more of it there is
	var v := float(sim.years_now()) + sim.earned() * coin
	if sim.end == "broke" and sim.called == "hold": v += run.bounty() * coin
	v -= run.postage(sim.called) * coin
	if sim.escaped: v -= sim.coins * 0.015
	if sim.escaped: v -= 1.0 if run.floor_no < 4 else 25.0
	return v

## How ten ghosts make this floor look, for one call.
func looks_like(run: RunState, call: String) -> float:
	if not run.can_call(call): return -1e9
	var sum := 0.0
	var g := run.ghosts(call)
	for i in 6:
		var sim := g.run.practice(g.dice + i, call)
		sim.run_to_end()
		sum += worth(run, sim)
	return sum / 6.0

## Starts from a rough floor and fiddles: add one, move one, take one away, keep it if the ghosts look better.
func patient(run: RunState) -> String:
	random_floor(run)
	var call := "hold"
	var top := -1e9
	for c in calls:
		var v := looks_like(run, c)
		if v > top: top = v; call = c
	for i in 10:
		var was := run.layout.duplicate(true)
		var slot := Vector2i(rng.randi_range(0, 8), 0)
		slot.y = rng.randi_range(0, run.plan.slots[slot.x] - 1)
		if run.layout.size() > 0 and rng.randf() < 0.5: run.sell(rng.randi_range(0, run.layout.size() - 1))
		if rng.randf() < 0.8: run.buy(Defs.TOOL_ORDER[rng.randi_range(0, 4)], slot)
		var better := false
		for c in calls:
			var v := looks_like(run, c)
			if v > top: top = v; call = c; better = true
		if better: continue
		while run.layout.size() > 0: run.sell(0)
		for t in was: run.buy(t.kind, Vector2i(t.room, t.slot))
	return call

func draft(run: RunState) -> void:
	run.take(run.deal_theirs().pick)
	run.deal()
	# It gambles a note while it can spare the money, but never an epic it already likes.
	var tries := 0
	while tries < 3 and run.hand.size() > 1:
		var low := run.hand[0]
		for id in run.hand: if PowerUps.YOURS[id].rarity < PowerUps.YOURS[low].rarity: low = id
		if not run.can_reprint(low) or run.reprint_cost() > run.money * 0.12: break
		run.reprint(low)
		tries += 1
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
	var care := int(args[2]) if args.size() > 2 else 4
	if args.size() > 3 and args[3] != "mix": calls = [args[3]]
	var tally := {"held": 0, "outs": [], "long": 0, "out": 0, "attempts": 0, "floors": 0, "right": 0, "legendary": 0, "sure": 0, "odds": 0.0, "holds": 0, "hold_right": 0, "taken": 0, "had": 0, "secs": 0.0}
	var ends := {"broke": 0, "short": 0, "through": 0}
	for n in runs:
		Records.held = 0
		var run := RunState.new(rng.randi())
		if args.size() > 4: for id in args[4].split(","): run.take(id)
		if n == 0: print("CALLS %s, care %d, starts with %s" % [", ".join(calls), care, run.yours if run.yours.size() > 0 else "nothing"])
		var line := ""
		while not run.won() and not run.lost():
			var best := []
			var call := "hold"
			var top := -1e9
			for i in care:
				random_floor(run)
				for c in calls:
					if not run.can_call(c): continue
					var sc := 0.0
					for j in 2:
						var s := run.practice(rng.randi(), c)
						s.run_to_end()
						sc += worth(run, s)
					if sc > top:
						top = sc
						best = run.layout.duplicate()
						call = c
			if care == 0: call = patient(run)
			else:
				while run.layout.size() > 0: run.sell(0)
				for t in best: run.buy(t.kind, Vector2i(t.room, t.slot))
			var g := run.ghosts(call)
			var fell := {}
			for i in 6:
				var e: String = g.play(i).end
				fell[e] = fell.get(e, 0) + 1
			tally.sure += int(fell.values().max() == 6)
			var sim := run.start_attempt(rng.randi(), call)
			sim.run_to_end()
			run.finish_attempt(sim)
			tally.odds += fell.get("broke" if call == "hold" else "short", 0) / 6.0
			var r := run.result
			line += " %s%d(%d/%d)%s" % [call[0].to_upper() if r.right else call[0], r.years, sim.earned(), sim.start_coins, "|" if sim.escaped else ""]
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
			if sim.escaped and not run.lost(): run.send_to(run.next_depts()[rng.randi_range(0, run.next_depts().size() - 1)])
		tally["out" if run.lost() else "held"] += 1
		if run.lost(): tally.outs.append(run.age())
		tally.floors += mini(run.floor_no + 1, 5)
		for id in run.yours: tally.legendary += int(PowerUps.YOURS[id].rarity == PowerUps.LEGENDARY)
		print("RUN %s floor %d, age %d, %d attempts, money %d, pressed %d:%s" % ["held" if not run.lost() else "OUT ", mini(run.floor_no + 1, 5), run.age(), run.attempt - 1, run.money, run.presses, line])
	print("CALLS hold %d%% of the time, right %d%%; bait right %d%% | %.0f%% of his coins taken" % [100 * tally.holds / tally.attempts, 100 * tally.hold_right / maxi(1, tally.holds), 100 * (tally.right - tally.hold_right) / maxi(1, tally.attempts - tally.holds), 100.0 * tally.taken / tally.had])
	print("RUNS %d held, %d out | %.1f attempts of %.0f s | %.1f floors | %d%% right | broke %d%% short %d%% through %d%% | %d legendaries | %d%% foregone, ghosts said %d%% | %d%% over 75 s | out at %s" % [
		tally.held, tally.out, tally.attempts / float(runs), tally.secs / tally.attempts, tally.floors / float(runs), 100 * tally.right / tally.attempts,
		100 * ends.broke / tally.attempts, 100 * ends.short / tally.attempts, 100 * ends.through / tally.attempts, tally.legendary, 100 * tally.sure / tally.attempts, 100 * tally.odds / tally.attempts, 100 * tally.long / tally.attempts, tally.outs])
	quit()
