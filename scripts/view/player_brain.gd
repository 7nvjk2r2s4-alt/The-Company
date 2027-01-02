class_name PlayerBrain
extends SubjectBrain
## Somebody playing instead of him. The rules are the same: this only says what he tries to do.
## He walks on by himself. All you say is which door, when to use what he's got, and when to hang back.

var dir := 1                      # 1 onward, -1 while you're keeping him back
var picked := -1                  # the door you've just chosen, until he gets going
var verdict := -1                 # what you've said about the parcel in front of him: 1 he'll have it, 0 he won't
const KEEPS := 0.16               # a key pressed a moment too early still counts
var _asked := {}                  # move -> seconds it's still wanted for

func ask(move: String) -> void: _asked[move] = KEEPS

## -1 until you've said. Main stops the clock while he waits for it.
func choose(_sim: FloorSim, options: Array) -> int:
	if not picked in options: return -1
	var to := picked
	picked = -1
	return to

## The same with a parcel. He stands there till you say.
func parcel(_sim: FloorSim) -> int:
	var said := verdict
	verdict = -1
	return said

func think(sim: FloorSim) -> Dictionary:
	if picked >= 0 and sim.look_t > 0.0: sim.look_t = FloorPlan.LOOK_TIME      # you've said, so he doesn't stand there looking
	var way := 1 if picked >= 0 else dir
	var act := {"dir": way, "dash": 0, "hustle": _asked.has("hustle"), "strike": -1}
	if _asked.has("dash"): act.dash = way
	if _asked.has("strike"): act.strike = worst_near(sim)
	for m in _asked.keys():
		_asked[m] -= FloorSim.STEP
		if _asked[m] <= 0.0 or sim.can(m): _asked.erase(m)
	return act
