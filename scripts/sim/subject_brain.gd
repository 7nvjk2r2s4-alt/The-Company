class_name SubjectBrain
extends RefCounted
## Decides what the subject tries to do. The sim decides whether it works.
## PlayerBrain has the same think() and choose() with a person behind them.

var rng := RandomNumberGenerator.new()
var _pause := 0.8
var _last_room := 0
var _judged := {}     # stamps they have already reacted (or failed to react) to

## At a fork: usually the door that looks cheaper, sometimes the other one.
func choose(sim: FloorSim, options: Array) -> int:
	var odds := sim.plan.exit_odds(sim.tools, sim.cell, sim.sense())
	return options[0] if rng.randf() < odds[0] else options[1]

## Reading the label on a parcel: whether he'll have it, and why. He's sensible about it, and he's only human.
func shop(sim: FloorSim) -> Dictionary:
	var p := sim.parcel
	var worth := Parcels.worth(sim, p.id, p.n, p.price)
	var left: int = sim.coins - p.price
	if left < sim.short_by() and sim.coins >= sim.short_by() and worth < sim.coins * 0.8: return {"will": false, "why": "He needs it for the paywall."}
	if rng.randf() < 0.08: return {"will": true, "why": "He felt like treating himself."} if worth < p.price else {"will": false, "why": "He's been told not to buy things."}
	var mood := rng.randf_range(0.85, 1.45) * sim.buys
	if worth * mood < p.price: return {"will": false, "why": Parcels.WHY_NOT[rng.randi_range(0, Parcels.WHY_NOT.size() - 1)]}
	return {"will": true, "why": Parcels.WHY[p.id]}

## What he says about it: -1 while he's still reading, 0 to leave it, 1 to buy it.
func parcel(sim: FloorSim) -> int: return -1 if sim.parcel.t < sim.parcel.long else int(sim.parcel.will)

## Someone just like him who hasn't made up his mind yet.
func copy(dice: int) -> SubjectBrain:
	var twin := SubjectBrain.new()
	twin.rng.seed = dice
	twin._pause = _pause
	twin._last_room = _last_room
	twin._judged = _judged.duplicate()
	return twin

func think(sim: FloorSim) -> Dictionary:
	var act := {"dir": 1, "dash": 0, "hustle": false, "strike": -1}

	if sim.room != _last_room:
		_last_room = sim.room
		_pause = _looks_round()                # he looks around a new room
		if sim.parcels.any(func(p): return p.cell == sim.cell and p.state == "waiting"): _pause = 0.0      # unless there's a box in it
	if _pause > 0.0:
		_pause -= sim.dt
		act.dir = 0

	if sim._bills and not sim.slowed and sim.can("dash"):
		for tool in sim.live:
			if tool.kind != "bill" or tool.state != "windup" or not tool.near: continue
			if tool.t > 0.32: continue
			var key: int = tool.id * 100000 + tool.slams
			if _judged.has(key): continue
			_judged[key] = true
			if absf(sim.x - tool.aim) < Defs.BILL_HALF_WIDTH + 12.0 and _quick():
				var ahead := sim.stop_x() - sim.x
				act.dash = 1 if ahead > 70.0 else -1

	if sim.can("hustle") and not sim.at_gate() and sim.room_time > 0.6:
		if sim.owing() >= 0.4 or sim.coins < sim.start_coins * 0.45:
			act.hustle = true
	if sim.can("strike") and sim.room_time > 0.5: act.strike = worst_near(sim)
	return act

func _looks_round() -> float: return rng.randf_range(0.2, 1.2)
func _quick() -> bool: return rng.randf() < Defs.DASH_SKILL

## The trap he'd most like shut off, or -1.
static func worst_near(sim: FloorSim) -> int:
	var best := -1
	var best_rank := 99
	for i in sim.tools.size():
		var tool: Dictionary = sim.tools[i]
		if not tool.near or tool.off > 0.0: continue
		var rank := Defs.FIXED_TOOLS.find(tool.kind)
		if rank >= 0 and rank < best_rank:
			best = i
			best_rank = rank
	return best
