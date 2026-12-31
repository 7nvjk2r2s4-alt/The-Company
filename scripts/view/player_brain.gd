class_name PlayerBrain
extends SubjectBrain
## Somebody at the keyboard instead of him. The rules are the same: this only says what he tries to do.
## Main fills these in every frame.

var dir := 0                      # 1 onward, -1 back, 0 stands still
var up_down := 0                  # -1 the door that's higher up the screen, 1 the lower one, 0 hasn't said
var screen_y: Callable            # how far down the screen a door is: (from, to) -> float
const KEEPS := 0.16               # a key pressed a moment too early still counts
var _asked := {}                  # move -> seconds it's still wanted for

func ask(move: String) -> void: _asked[move] = KEEPS

func choose(sim: FloorSim, options: Array) -> int:
	if up_down == 0: return -1
	var first_is_up: bool = screen_y.call(sim.cell, options[0]) < screen_y.call(sim.cell, options[1])
	return options[0] if first_is_up == (up_down < 0) else options[1]

func think(sim: FloorSim) -> Dictionary:
	var act := {"dir": dir, "dash": 0, "hustle": _asked.has("hustle"), "strike": -1}
	if _asked.has("dash"): act.dash = -1 if dir < 0 else 1
	if _asked.has("strike"): act.strike = worst_near(sim)
	for m in _asked.keys():
		_asked[m] -= FloorSim.STEP
		if _asked[m] <= 0.0 or sim.can(m): _asked.erase(m)
	return act
