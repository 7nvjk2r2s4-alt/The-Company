extends SceneTree
## Plays whole runs with a simple bot and prints how each one went:
##   godot --headless --path . -s tests/balance.gd -- <runs> <seed> [care] [power-ups]
## Which of the nine couriers it's playing is W (family wealth, 0 to 2) and A (ambition, 0 to 2) in the environment.
## HIM=1 is who you're up against when you play as him.
## RICH=3 starts it with three times the money, for seeing what a much better player would do.
## care:  how many floors it compares before each attempt (1 is careless, 6 is thoughtful).
## power-ups: names with commas between. Put a number first and it gets them before that attempt.
## In the output each attempt is years(coins in the paywall/what it wants), with b if he went broke on the way
## and | if he got through.

var rng := RandomNumberGenerator.new()
var care := 4
var boss := Manager.new()
var wealth := int(OS.get_environment("W"))
var ambition := int(OS.get_environment("A"))
var fast := OS.get_environment("FAST") != ""      # leaves out what the practice men think, which is most of the work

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

func _init() -> void:
	Records.path = ""
	var args := OS.get_cmdline_user_args()
	var runs := int(args[0]) if args.size() > 0 else 6
	rng.seed = int(args[1]) if args.size() > 1 else 1
	seed(rng.seed)
	if args.size() > 2: care = int(args[2])
	boss = Manager.new(rng.randi(), care)
	if OS.get_environment("HIM") != "": boss = Manager.against_you(rng.randi())
	boss.saw = saw
	var good := [0, 0, 0, 0]      # the traps it was offered, by rarity
	var runs_with_best := 0
	var tally := {"held": 0, "outs": [], "long": 0, "out": 0, "attempts": 0, "floors": 0, "legendary": 0, "sure": 0, "odds": 0.0, "taken": 0, "had": 0, "secs": 0.0, "cards": 0, "wins": 0, "letters": 0, "watched": 0, "moved": 0, "years": 0, "stress": 0, "boxes": 0, "met": 0, "bought": 0, "short": 0, "spent": 0, "invoiced": 0, "minutes": {"held": 0.0, "out": 0.0}, "tries": {"held": 0, "out": 0}, "broke_at": []}
	var ends := {"broke": 0, "short": 0, "old": 0, "through": 0}
	var by := {}                 # floor -> [attempts, seconds, seconds at the gate, longest, over in his first two rooms, settled]
	var minutes := []
	for n in runs:
		Records.held = 0
		Records.retired = []
		Records.runs = n
		best_seen = 0
		var spent := 0.0
		var had := [tally.taken, tally.had]
		var run := RunState.new(rng.randi(), wealth, ambition)
		var had_best := false
		if n > 0:
			run.opening_draw()
			boss.take_best(run)
		var given: Array = Array(args[3].split(",")) if args.size() > 3 else []
		var from := 1
		if given.size() > 0 and given[0].is_valid_int(): from = int(given.pop_front())
		if from == 1: for id in given: run.take(id)
		if OS.get_environment("RICH") != "": run.money = int(run.money * float(OS.get_environment("RICH")))
		if n == 0: print("%s, %s. CARE %d, starts with %d and %s" % [Defs.WEALTH[wealth].name, Defs.AMBITION[ambition].name, care, run.money, run.yours if run.yours.size() > 0 else "nothing"])
		var line := ""
		while not run.won() and not run.lost():
			if from > 1 and run.attempt == from and not run.pending_draw:
				for id in given: run.take(id)
				from = 0
			boss.set_up(run)
			for q in run.stock:
				good[Defs.grade_of(q.n)] += 1
				had_best = had_best or Defs.grade_of(q.n) == 3
			var g := run.ghosts()
			var men := six(g) if not fast else [g.play(0)]
			var fell := {}
			for m in men: fell[m.end] = fell.get(m.end, 0) + 1
			tally.sure += int(fell.values().max() == 6)
			var sim := run.start_attempt(rng.randi())
			var at := {}
			var gate_t := 0.0
			while not sim.over and sim.t < 300.0:
				sim.step()
				if sim.at_gate(): gate_t += sim.STEP
				if not fast: for mark in [15, 35]: if not at.has(mark) and sim.t >= mark: at[mark] = middle(six(run.ghosts_from(sim)))
				for e in sim.events:
					if e.type == "scratch_over": tally.wins += int(e.n > 0)
					if e.type == "parcel_over": tally.met += 1; tally.bought += int(e.bought); tally.short += int(not e.can)
				sim.events.clear()
			if at.has(15):
				var then: float = at.get(35, how_far(sim.end, sim.x, sim.paid, sim.toll))
				tally.watched += 1
				tally.moved += int(absf(then - at[15]) >= 0.1)
			var k := run.floor_no + 1
			if not by.has(k): by[k] = [0, 0.0, 0.0, 0.0, 0, 0]
			by[k][0] += 1; by[k][1] += sim.t; by[k][2] += gate_t; by[k][3] = maxf(by[k][3], sim.t); by[k][4] += int(sim.room < 2 and sim.end == "broke"); by[k][5] += int(fell.values().max() == 6)
			spent += sim.t
			tally.cards += int(sim.carded)
			tally.boxes += sim.parcels.size(); tally.spent += sim.spent; tally.invoiced += sim.invoiced
			run.finish_attempt(sim)
			tally.odds += men.filter(func(m): return m.right).size() / 6.0
			var r := run.result
			line += " %d%s(%d/%d)%s" % [r.years, "b" if sim.end == "broke" else "", r.gate_now, sim.toll, "|" if sim.escaped else ""]
			ends[sim.end] += 1
			if sim.end == "broke" and not sim.closed: tally.broke_at.append(sim.t)
			tally.taken += sim.earned(); tally.had += sim.start_coins
			tally.years += r.years; tally.stress += sim.extra.get("stress", 0)
			tally.secs += sim.t
			tally.long += int(sim.t > 75.0)
			tally.attempts += 1
			if sim.earned() > 900:
				var kinds := {}
				for t in run.layout: kinds[t.kind] = kinds.get(t.kind, 0) + 1
				line += " [%s %s, debt %d]" % [run.yours, kinds, sim.peak_debt]
			if not sim.escaped and not run.won():
				run.take(run.deal_theirs().pick)
				boss.draft(run)
			if r.climbed and not run.lost(): run.send_to(run.next_depts()[rng.randi_range(0, run.next_depts().size() - 1)])
		tally["out" if run.lost() else "held"] += 1
		runs_with_best += int(had_best)
		var own := [0, 0, 0, 0]
		for q in run.layout: own[q.grade] += 1
		line += "  traps %s" % [own]
		if run.lost(): tally.outs.append(run.age())
		tally.letters += run.delivered.size()
		tally.floors += mini(run.floor_no + 1, 5)
		tally.legendary += int(best_seen >= PowerUps.LEGENDARY)
		minutes.append(spent / 60.0)
		tally.minutes["out" if run.lost() else "held"] += spent / 60.0
		tally.tries["out" if run.lost() else "held"] += run.attempt - 1
		print("RUN %s floor %d, age %d, %d attempts, %.1f minutes, %d%% taken, money %d, pressed %d:%s" % ["held" if not run.lost() else "OUT ", mini(run.floor_no + 1, 5), run.age(), run.attempt - 1, spent / 60.0, 100 * (tally.taken - had[0]) / (tally.had - had[1]), run.money, run.presses, line])
	print("RUNS %d held, %d out | %.1f attempts of %.0f s | %.1f floors | %.0f%% of his coins taken | broke %d%% short %d%% old %d%% through %d%% | %d runs saw a legendary | %d%% foregone, ghosts said %d%% | %d%% over 75 s | out at %s" % [
		tally.held, tally.out, tally.attempts / float(runs), tally.secs / tally.attempts, tally.floors / float(runs), 100.0 * tally.taken / tally.had,
		100 * ends.broke / tally.attempts, 100 * ends.short / tally.attempts, 100 * ends.old / tally.attempts, 100 * ends.through / tally.attempts, tally.legendary, 100 * tally.sure / tally.attempts, 100 * tally.odds / tally.attempts, 100 * tally.long / tally.attempts, tally.outs])
	tally.broke_at.sort()
	var at_q := func(f: float) -> float: return tally.broke_at[int((tally.broke_at.size() - 1) * f)] if not tally.broke_at.is_empty() else 0.0
	print("STRESS %.0f%% of his years | %.1f minutes and %.1f tries when he's kept down, %.1f and %.1f when he gets out | broke %d times, after %.0f, %.0f, %.0f s" % [100.0 * tally.stress / maxi(1, tally.years), tally.minutes.held / maxi(1, tally.held), tally.tries.held / maxf(1, tally.held), tally.minutes.out / maxi(1, tally.out), tally.tries.out / maxf(1, tally.out), tally.broke_at.size(), at_q.call(0.25), at_q.call(0.5), at_q.call(0.75)])
	print("ODDS %.1f cards a run, %d won | %.1f letters a run" % [tally.cards / float(runs), tally.wins, tally.letters / float(runs)])
	print("PARCELS %.1f a try, he reaches %.1f a run, buys %.1f, can't afford %.1f | %.0f%% of what you earned came from them, less %.0f%% for invoices" % [tally.boxes / float(tally.attempts), tally.met / float(runs), tally.bought / float(runs), tally.short / float(runs), 100.0 * tally.spent / tally.taken, 100.0 * tally.invoiced / tally.taken])
	print("SHOWN a run: %s" % ", ".join(range(5).map(func(r): return "%.2f %s" % [shown[r] / float(runs), PowerUps.RARITY[r].name])))
	print("TRAPS offered a run: %s, %d of %d runs saw a legendary one" % [good.map(func(q): return "%.1f" % (q / float(runs))), runs_with_best, runs])
	var keys := by.keys()
	keys.sort()
	for k in keys: print("FLOOR %d: %d, %.0f s (%.0f at the gate), longest %.0f, %d over in two rooms, %d settled" % [k, by[k][0], by[k][1] / by[k][0], by[k][2] / by[k][0], by[k][3], by[k][4], by[k][5]])
	minutes.sort()
	print("MINUTES watching a run: middle %.1f, longest %.1f | seconds 15 to 35 moved him in %d of %d" % [minutes[minutes.size() / 2], minutes[-1], tally.moved, tally.watched])
	quit()
