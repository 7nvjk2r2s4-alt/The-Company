class_name Ghosts
extends RefCounted
## Ten practice runs of the attempt you are about to start. RunState.ghosts() makes one on the
## main thread. After that play() touches nothing shared, so a worker thread can call it.
## The dice are fixed for each attempt, so a ghost only falls somewhere new if you changed the floor.

const COUNT := 10
var run: RunState
var called := "hold"
var dice := 0

func play(i: int) -> Dictionary:
	var sim := run.start_attempt(dice + i, called)
	sim.run_to_end()
	return {"end": sim.end, "cell": sim.cell, "room": sim.room, "x": sim.x, "paid": sim.paid - sim.paid_before, "coins": sim.coins}
