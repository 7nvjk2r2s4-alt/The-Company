class_name SubjectBrain
extends RefCounted
## Decides what the subject tries to do. The sim decides whether it works.
## To let a person play as the subject later, write another class with the
## same think() that reads the keyboard, and hand it to FloorSim instead.

var rng := RandomNumberGenerator.new()
var _pause := 0.8
var _last_room := 0
var _judged := {}     # stamps they have already reacted (or failed to react) to

## At a fork: usually the door that looks cheaper, sometimes the other one.
func choose(sim: FloorSim, options: Array) -> int:
	var odds := sim.plan.exit_odds(sim.tools, sim.cell, sim.sense())
	return options[0] if rng.randf() < odds[0] else options[1]

## Someone just like him who hasn't made up his mind yet.
func copy(dice: int) -> SubjectBrain:
	var twin := SubjectBrain.new()
	twin.rng.seed = dice
	twin._pause = _pause
	twin._last_room = _last_room
	twin._judged = _judged.duplicate()
	return twin

func think(sim: FloorSim) -> Dictionary:
	var act := {"dir": 1, "dash": 0, "insure": false, "hustle": false, "strike": -1}

	if sim.room != _last_room:
		_last_room = sim.room
		_pause = rng.randf_range(0.2, 1.8)     # he looks around a new room
	if _pause > 0.0:
		_pause -= FloorSim.STEP
		act.dir = 0

	if sim.can("dash") and not sim.slowed:
		for tool in sim.live:
			if tool.kind != "bill" or tool.state != "windup" or not tool.near: continue
			if tool.t > 0.32: continue
			var key: int = tool.id * 100000 + tool.slams
			if _judged.has(key): continue
			_judged[key] = true
			if absf(sim.x - tool.aim) < Defs.BILL_HALF_WIDTH + 12.0 and rng.randf() < Defs.DASH_SKILL:
				var ahead := sim.stop_x() - sim.x
				act.dash = 1 if ahead > 70.0 else -1

	if sim.can("insurance") and sim.recent_small >= 2.0:
		act.insure = true
	if sim.can("hustle") and not sim.at_gate() and sim.room_time > 0.6:
		if sim.debt >= 6.0 or sim.coins < sim.start_coins * 0.45:
			act.hustle = true
	if sim.can("strike") and sim.room_time > 0.5:
		var best := -1
		var best_rank := 99
		for i in sim.tools.size():
			var tool: Dictionary = sim.tools[i]
			if not tool.near or tool.off > 0.0: continue
			var rank := Defs.FIXED_TOOLS.find(tool.kind)
			if rank >= 0 and rank < best_rank:
				best = i
				best_rank = rank
		act.strike = best
	return act
