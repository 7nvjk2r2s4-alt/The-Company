class_name Scout
extends RefCounted
## Walks every way that's left to the paywall with average luck, and says which door would cost him more at each fork.
## FloorSim has one going while he crosses a room with two ways out, so the mark's on the door before he stops to look.
## RunState.scout() has one for the floor you're building. Call go() until it's true, then read forks().

const MATTERS := 0.08            # it makes no odds unless the doors are this far apart, as a share of what he came in with

var _from: FloorSim
var _ways: Array = []            # every way from here: {cells, odds, left}. `left` is what he gets to the paywall with
var _i := 0
var _walk: FloorSim

func _init(sim: FloorSim) -> void:
	_from = sim.fork(0)
	_from.average = true
	_from.scouting = false
	_from.coming = ""
	_spread([], sim.cell, 1.0)

func _spread(cells: Array, at: int, odds: float) -> void:
	var out := _from.plan.ways(at)
	if out.is_empty():
		_ways.append({"cells": cells, "odds": odds, "left": 0})
		return
	var each := _from.plan.exit_odds(_from.tools, at, _from.sense())
	for i in out.size(): _spread(cells + [out[i]], out[i], odds * each[i])

## True once every way's been walked. `steps` is how much of it to do now.
func go(steps: int) -> bool:
	while _i < _ways.size():
		if steps <= 0: return false
		if _walk == null:
			_walk = _from.fork(1)
			_walk.dt = FloorSim.STRIDE
			_walk.brain = Guide.new()
			_walk.brain.cells = _ways[_i].cells
		while steps > 0 and not _walk.over and not _walk.at_gate() and _walk.t < 300.0:
			_walk.step()
			steps -= 1
		if _walk.over or _walk.at_gate() or _walk.t >= 300.0:
			_ways[_i].left = _walk.coins
			_walk.events.clear()
			_walk = null
			_i += 1
	return true

## Every fork he could come to: {from, doors, left, likes, want}. `likes` is the door he'd go for and `want` is the one
## you'd want him to, and either is -1 if it makes no odds. `left` is what he'd get to the paywall with, by each.
func forks() -> Array:
	var out := []
	for at in _from.plan.exits.size():
		var doors := _from.plan.ways(at)
		if doors.size() < 2 or not (at == _from.cell or _ways.any(func(w): return w.cells.has(at))): continue
		var left := doors.map(func(to): return _by(at, to))
		var odds := _from.plan.exit_odds(_from.tools, at, _from.sense())
		var apart: float = left[0] - left[1]
		out.append({"from": at, "doors": doors, "left": left, "likes": -1 if is_equal_approx(odds[0], 0.5) else doors[int(odds[1] > odds[0])],
			"want": -1 if absf(apart) < maxf(4.0, _from.start_coins * MATTERS) else doors[int(apart > 0.0)]})
	return out

func _by(at: int, to: int) -> float:
	var sum := 0.0
	var odds := 0.0
	for w in _ways:
		if not w.cells.has(to) or (at != _from.cell and w.cells[maxi(0, w.cells.find(to) - 1)] != at): continue
		sum += w.left * w.odds
		odds += w.odds
	return sum / odds if odds > 0.0 else 0.0

## Somebody who goes where he's told and does everything else the sensible way.
class Guide extends SubjectBrain:
	var cells: Array = []
	func choose(_sim: FloorSim, options: Array) -> int: return options[1] if cells.has(options[1]) else options[0]
	func shop(sim: FloorSim) -> Dictionary:
		var p := sim.parcel
		return {"will": Parcels.worth(sim, p.id, p.n, p.price) * sim.buys * 1.15 >= p.price, "why": ""}
	func parcel(sim: FloorSim) -> int: return int(sim.parcel.will)
	func copy(_dice: int) -> SubjectBrain:
		var twin := Guide.new()
		twin.cells = cells
		return twin
	func _looks_round() -> float: return 0.7
	func _quick() -> bool: return true
