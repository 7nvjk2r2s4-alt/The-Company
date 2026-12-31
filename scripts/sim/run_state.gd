class_name RunState
extends RefCounted
## Everything that lasts between attempts: age, floor, gate, money, tools and power-ups.
## The game and the balance check both play through this, so they follow the same rules.

var attempt := 1                 # each one costs them years
var floor_no := 0
var floor_attempts := 0          # how many attempts this floor has held
var in_gate := 0                 # coins sitting in this floor's gate
var asked_again := false
var money := Defs.START_MONEY
var layout: Array = []           # placed tools: {kind, room, slot}
var yours := {}
var theirs := {}
var locks_left := 0              # doors you may still lock on this floor
var plan := FloorPlan.new(Defs.FLOORS[0].shut)

func age() -> int: return Defs.age_for(attempt)
func toll() -> int: return Defs.toll_for(floor_no, yours)
func price(kind: String) -> int: return Defs.price(kind, layout.size(), yours)
func coins() -> int: return Defs.coins_for(attempt) + 10 * theirs.get("raise", 0)
func won() -> bool: return age() >= Defs.END_AGE
func lost() -> bool: return floor_no >= Defs.FLOORS.size()

func placed_at(slot: Vector2i) -> int:
	for i in layout.size():
		if Vector2i(layout[i].room, layout[i].slot) == slot: return i
	return -1

func buy(kind: String, slot: Vector2i) -> bool:
	var there := placed_at(slot)
	var old: Dictionary = layout[there] if there >= 0 else {}
	if there >= 0: sell(there)
	if money < price(kind):
		if not old.is_empty(): buy(old.kind, slot)      # can't afford it, so put the old one back
		return false
	money -= price(kind)
	layout.append({"kind": kind, "room": slot.x, "slot": slot.y})
	return true

## Tools sell back for full price, so moving things around is free.
func sell(i: int) -> void:
	var kind: String = layout[i].kind
	layout.remove_at(i)
	money += price(kind)

func lock_door(door: Vector2i) -> bool:
	if locks_left <= 0 or not plan.can_lock(door): return false
	plan.locked.append(door)
	locks_left -= 1
	return true

func start_attempt(rng_seed: int) -> FloorSim:
	var sim := FloorSim.new()
	sim.setup(layout, coins(), rng_seed, plan, yours, theirs)
	sim.toll = toll()
	sim.paid = in_gate
	sim.paid_before = in_gate
	sim.asked_again = asked_again
	return sim

## Banks what you took. Paid coins stay in the gate. A full gate sends them up a floor.
func finish_attempt(sim: FloorSim) -> void:
	money += sim.earned()
	asked_again = sim.asked_again
	attempt += 1
	floor_attempts += 1
	if sim.escaped:
		_climb()
		return
	in_gate = clampi(sim.paid + 6 * theirs.get("autopay", 0), 0, toll() - 1)
	var fee := mini(in_gate, 4 * yours.get("service", 0))
	in_gate -= fee
	money += fee

func _climb() -> void:
	while layout.size() > 0: sell(0)      # you pack up and get it all back
	floor_no += 1
	floor_attempts = 0
	in_gate = 0
	asked_again = false
	if lost(): return
	plan = FloorPlan.new(Defs.FLOORS[floor_no].shut)
	locks_left = yours.get("lock", 0)

func take(id: String) -> void:
	if PowerUps.YOURS.has(id):
		yours[id] = yours.get(id, 0) + 1
		if id == "lock": locks_left += 1
	else: theirs[id] = theirs.get(id, 0) + 1
