class_name Ghosts
extends RefCounted
## Ten practice runs. RunState.ghosts() asks how the attempt you're building would go, and
## RunState.ghosts_from() asks how the one you're watching will end from here. Either makes one on
## the main thread. After that play() touches nothing shared, so a worker thread can call it.
## The dice are fixed for each attempt, so a ghost only falls somewhere new if you changed the floor.

const COUNT := 10
var run: RunState
var called := "hold"
var dice := 0
var plain := false              # the very first attempt, before anyone's heard of the packet
var now: FloorSim               # where he's standing, or null before he sets off

func play(i: int) -> Dictionary:
	var sim := now.fork(dice + i) if now else run.practice(dice + i, called)
	sim.run_to_end()
	return {"end": sim.end, "right": sim.end == ("broke" if called == "hold" else "short"), "cell": sim.cell, "room": sim.room, "x": sim.x, "paid": sim.paid - sim.paid_before, "short": sim.short_by(), "toll": sim.toll, "pays": -1 if plain else sim.wage_now(), "coins": sim.coins}
