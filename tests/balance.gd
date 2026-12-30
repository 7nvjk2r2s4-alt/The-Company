extends SceneTree
## Headless balance check: godot --headless --path . -s tests/balance.gd
## Plays hundreds of attempts and prints how often a floor holds.
## Add `-- 3 4` to check only attempts 3 to 4, so several can run side by side.

func layout_random(rng: RandomNumberGenerator, kinds: Array) -> Array:
	var slots := []
	for r in Defs.ROOMS:
		for s in Defs.SLOTS_PER_ROOM: slots.append([r, s])
	var out := []
	for k in kinds:
		var p: Array = slots.pop_at(rng.randi_range(0, slots.size() - 1))
		out.append({"kind": k, "room": p[0], "slot": p[1]})
	return out

func play(layout: Array, moves: Array, coins: int, sd: int) -> FloorSim:
	var sim := FloorSim.new()
	sim.setup(layout, moves, coins, sd)
	sim.run_to_end()
	return sim

func _init() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var began := Time.get_ticks_msec()
	var args := OS.get_cmdline_user_args()
	var from := int(args[0]) if args.size() > 0 else 1
	var to := int(args[1]) if args.size() > 1 else 8
	rng.seed = 7 + from
	print("attempt | tools | random floor holds | good floor holds | caught at gate | close (within 8) | seconds")
	for attempt in range(from, to + 1):
		var kinds: Array = Defs.TOOL_ORDER.duplicate()
		for i in attempt - 1: kinds.append(Defs.TOOL_ORDER[rng.randi_range(0, 4)])
		if kinds.size() > 10: kinds.resize(10)
		var coins := Defs.start_coins(attempt)
		var rand_hold := 0
		var tried := []
		var n := 40
		for i in n:
			var moves := Defs.moves_for(attempt, rng)
			var sim := play(layout_random(rng, kinds), moves, coins, rng.randi())
			if not sim.escaped: rand_hold += 1
		# "good" = the best of 8 random floors against the moves on show, like a player thinking it over
		var good := 0; var gate := 0; var close := 0; var secs := 0.0; var g := 14
		for i in g:
			var moves := Defs.moves_for(attempt, rng)
			var best: Array = []; var best_score := -1e9
			for j in 8:
				var lay := layout_random(rng, kinds)
				var sc := 0.0
				for k in 1:
					var s := play(lay, moves, coins, rng.randi())
					sc += (0.0 if s.escaped else 1000.0 - s.t) - s.coins
				if sc > best_score: best_score = sc; best = lay
			for k in 4:
				var s := play(best, moves, coins, rng.randi())
				secs += s.t
				if not s.escaped: good += 1
				if not s.escaped and s.at_gate_when_over: gate += 1
				if s.at_gate_when_over and ((s.escaped and s.coins <= 8) or (not s.escaped and Defs.TOLL - s.paid <= 8)): close += 1
		var m := float(g * 4)
		print("%d | %d | %d%% | %d%% | %d%% | %d%% | %.0f" % [attempt, kinds.size(), 100.0 * rand_hold / n, 100 * good / m, 100 * gate / m, 100 * close / m, secs / m])
	print("sims took %.1fs" % ((Time.get_ticks_msec() - began) / 1000.0))
	quit()
