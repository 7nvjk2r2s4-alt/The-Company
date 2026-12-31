extends SceneTree
## Headless balance check: godot --headless --path . -s tests/balance.gd -- <runs> <seed> [care] [power-ups]
## A simple bot plays whole runs: it shops, tries a few layouts, and picks power-ups.
## A fourth argument gives you power-ups to start with, comma separated.
## `care` is how many layouts it compares before each attempt (default 5; 1 is careless).

var rng := RandomNumberGenerator.new()

## Fills the floor with whatever the money buys, starting from a random spot each time.
func random_floor(run: RunState) -> void:
	while run.layout.size() > 0: run.sell(0)
	var slots := []
	var odds := run.plan.room_odds([])
	for r in run.plan.slots.size():
		if odds[r] <= 0.0: continue
		for s in run.plan.slots[r]: slots.append(Vector2i(r, s))
	while slots.size() > 0:
		var kinds := Defs.TOOL_ORDER.filter(func(k): return run.price(k) <= run.money)
		if kinds.is_empty(): break
		run.buy(kinds[rng.randi_range(0, kinds.size() - 1)], slots.pop_at(rng.randi_range(0, slots.size() - 1)))

func score(sim: FloorSim) -> float:
	# Coins that reach the gate are what hurts; money earned is a small plus.
	return -(sim.paid - sim.paid_before) + sim.earned() * 0.25 - (60.0 if sim.escaped else 0.0)

func your_choice(cards: Array[String]) -> String:
	var best := cards[0]
	for id in cards: if PowerUps.YOURS[id].rarity > PowerUps.YOURS[best].rarity: best = id
	return best

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var runs := int(args[0]) if args.size() > 0 else 6
	rng.seed = int(args[1]) if args.size() > 1 else 1
	var care := int(args[2]) if args.size() > 2 else 5
	for n in runs:
		var run := RunState.new()
		if args.size() > 3: for id in args[3].split(","): run.take(id)
		var line := ""
		var secs := 0.0
		while not run.won() and not run.lost():
			var best := []
			var top := -1e9
			for i in care:
				random_floor(run)
				var sc := 0.0
				for j in 2: 
					var s := run.start_attempt(rng.randi()); s.run_to_end()
					sc += score(s)
				if sc > top: top = sc; best = run.layout.duplicate()
			while run.layout.size() > 0: run.sell(0)
			for t in best: run.buy(t.kind, Vector2i(t.room, t.slot))
			var left := run.money
			var sim := run.start_attempt(rng.randi())
			sim.run_to_end()
			secs += sim.t
			var floor_was := run.floor_no
			line += " %s%d/%d%s" % ["" if sim.at_gate_when_over else "x", sim.paid - sim.paid_before, sim.earned(), "|" if sim.escaped else ""]
			run.finish_attempt(sim)
			if not sim.escaped and not run.won():
				run.take(PowerUps.their_choice(PowerUps.deal(PowerUps.THEIRS, run.theirs, rng), run.layout, rng))
				run.take(your_choice(PowerUps.deal(PowerUps.YOURS, run.yours, rng)))
				while run.locks_left > 0:
					var doors := []
					for a in 9: for b in run.plan.ways(a): if run.plan.can_lock(Vector2i(a, b)): doors.append(Vector2i(a, b))
					if doors.is_empty(): break
					run.lock_door(doors[rng.randi_range(0, doors.size() - 1)])
		print("RUN %s floor %d, age %d, %d attempts, %.0fs each:%s" % ["held" if not run.lost() else "OUT ", run.floor_no + 1, run.age(), run.attempt - 1, secs / (run.attempt - 1), line])
	quit()
