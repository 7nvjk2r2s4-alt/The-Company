class_name Ghosts
extends RefCounted
## Ten practice runs. RunState.ghosts() asks how the attempt you're building would go, and
## RunState.ghosts_from() asks how the one you're watching will end from here. Either makes one on
## the main thread. After that play() touches nothing shared, so a worker thread can call it.
## The dice are fixed for each attempt, so a ghost only falls somewhere new if you changed the floor.

const COUNT := 10
var run: RunState
var dice := 0
var now: FloorSim               # where he's standing, or null before he sets off

func play(i: int) -> Dictionary:
	var sim := begin(i)
	sim.run_to_end()
	return tell(sim)

func begin(i: int) -> FloorSim:
	var sim := now.fork(dice + i) if now else run.practice(dice + i)
	sim.dt = FloorSim.STRIDE
	sim.scouting = false      # nobody's watching this one
	return sim

static func tell(sim: FloorSim) -> Dictionary:
	return {"end": sim.end, "right": not sim.escaped, "years": sim.years_now(), "cell": sim.cell, "room": sim.room, "x": sim.x, "paid": sim.paid - sim.paid_before, "short": sim.short_by(), "toll": sim.toll, "coins": sim.coins}

## A web page has no spare thread, so there they're played a few milliseconds at a time between pictures.
class Slowly:
	const SLICE := 5000            # microseconds
	var ghosts: Ghosts
	var i := 0
	var _sim: FloorSim

	func _init(g: Ghosts) -> void: ghosts = g

	func done() -> bool: return i >= COUNT

	## Plays on for one slice, and gives back any that finished, in order.
	func go(slice := SLICE) -> Array[Dictionary]:
		var out: Array[Dictionary] = []
		var until := Time.get_ticks_usec() + slice
		while not done() and Time.get_ticks_usec() < until:
			if _sim == null: _sim = ghosts.begin(i)
			if _sim.run_some(20):
				out.append(Ghosts.tell(_sim))
				_sim = null
				i += 1
		return out

static func alone() -> bool: return OS.has_feature("nothreads")
