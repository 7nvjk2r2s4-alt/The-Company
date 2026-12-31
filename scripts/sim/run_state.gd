class_name RunState
extends RefCounted
## Everything that lasts between attempts: age, floor, gate, money, tools and power-ups.
## The game and the balance check both play through this, so they follow the same rules.

var attempt := 1
var years := 0                   # how much of his life you have taken so far
var end_age := Defs.END_AGE     # keep him until this and you win; it rises with every win
var sent_back := 0               # letters returned unread
var ruined := 0                  # notes the press spoiled
var closest := 0                 # the fewest coins he fell short by, 0 for never
var floor_no := 0
var dept := 0                    # whose floor it is, from Defs.DEPTS
var offer: Array = []            # the departments you could have sent him to
var been: Array = [0]            # departments that have had him
var floor_attempts := 0          # how many attempts this floor has held
var near_misses := 0             # how many of those were Baits that came up short
var pity := 0                    # times in a row he went broke before he saw the gate
var kept := 0                    # half of what he had left when he climbed. He starts this floor with it
var in_gate := 0                 # coins sitting in this floor's gate
var asked_again := false
var money := Defs.START_MONEY
var layout: Array = []           # placed tools: {kind, room, slot}
var yours := {}
var theirs := {}
var locks_left := 0              # doors you may still lock on this floor
var plan: FloorPlan
var streak := 0                  # right calls in a row
var presses := 0                 # notes you have put back under the press this run
var hand: Array[String] = []     # the notes on the table right now
var post := {}                   # the sealed letter on this floor
var delivered: Array = []        # letters he has read in this run
var pending_draw := false        # an attempt has ended and nobody has chosen a power-up yet
var result := {}                 # how the last attempt went; see finish_attempt
var rng := RandomNumberGenerator.new()

func _init(run_seed := -1) -> void:
	if run_seed < 0: rng.randomize()
	else: rng.seed = run_seed
	end_age = Defs.retire_at(Records.held)
	_open_floor()

func age() -> int: return mini(Defs.START_AGE + years, end_age)
func toll() -> int: return Defs.toll_for(floor_no, yours)
func price(kind: String) -> int: return Defs.price(kind, layout.size())
func coins() -> int: return Defs.coins_for(attempt) + 10 * theirs.get("raise", 0) + whip_round() + (kept if floor_attempts == 0 else 0)

## Stop him short of the gate and the people who work there have a collection for him.
## It grows each time in a row, and it's spent once he's reached the gate.
func whip_round() -> int: return Defs.WHIP_ROUND[mini(pity, Defs.WHIP_ROUND.size() - 1)]
func won() -> bool: return age() >= end_age and not lost()
func lost() -> bool: return floor_no >= Defs.STAKES.size()
func here() -> Dictionary: return Defs.STAKES[mini(floor_no, Defs.STAKES.size() - 1)].merged(Defs.DEPTS[dept])
func rule() -> Dictionary: return {"name": here().rule_name, "text": here().rule_text}
func gift_rooms() -> Array: return plan.gifts
func letter() -> Dictionary: return post
func subject() -> String: return Story.NAME if Records.letters.size() > 0 else Story.NO_NAME

# --- Shopping ---------------------------------------------------------------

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

# --- The call ---------------------------------------------------------------

## A Bait has to be posted, and you pay the postage whether or not it works.
func postage(call: String) -> int: return here().postage if call == "bait" else 0
## The Company pays less each time you do the same thing twice.
func bounty() -> int: return here().bounty >> mini(pity, 6)
func rent() -> int: return mini(money, Defs.BRANCH_RENT * layout.size() * yours.get("branch", 0))
func can_call(call: String) -> bool: return money >= postage(call)

## What to print on each button. `pays` and `costs` are coins, `years` is what it costs him at the
## least, and `years_top` is what it costs him if he falls one coin short.
func bet(call: String) -> Dictionary:
	var sim := practice(0, call)
	var out: Dictionary = Story.CALLS[call].duplicate()
	out.pays = bounty() if call == "hold" else 0
	out.costs = postage(call)
	out.can = can_call(call)
	out.years = sim.hold_years() if call == "hold" else sim.years_at(in_gate)
	out.years_top = sim.years_top()
	out.detail = out.detail % ([out.pays, Story.years(out.years)] if call == "hold" else [out.years_top])
	if not out.can: out.detail = Story.UI.no_postage
	if attempt > 3: out.line = ""      # by now you know what the words mean
	return out

func ghosts(call: String) -> Ghosts:
	var g := Ghosts.new()
	var twin := RunState.new(1)
	for field in ["attempt", "years", "floor_no", "dept", "floor_attempts", "kept", "near_misses", "pity", "in_gate", "asked_again"]: twin.set(field, get(field))
	twin.layout = layout.duplicate(true)
	twin.yours = yours.duplicate()
	twin.theirs = theirs.duplicate()
	twin.plan = FloorPlan.new(here().shut, here().rule)
	twin.plan.locked = plan.locked.duplicate()
	g.run = twin
	g.called = call
	g.dice = hash([attempt, floor_no, _dice])
	return g

var _dice := randi()

## Starts the attempt for real, so a Bait is paid for here. Check can_call first.
func start_attempt(rng_seed: int, call := "hold") -> FloorSim:
	money -= postage(call)
	money -= rent()
	return practice(rng_seed, call)

## The same attempt with nothing at stake.
func practice(rng_seed: int, call: String) -> FloorSim:
	var sim := FloorSim.new()
	sim.floor_no = floor_no
	sim.dept = dept
	sim.rule = here().rule
	sim.called = call
	sim.near_misses = near_misses
	sim.early = pity
	sim.age = age()
	sim.setup(layout, coins(), rng_seed, plan, yours, theirs)
	sim.toll = toll()
	sim.paid = in_gate
	sim.paid_before = in_gate
	sim.asked_again = asked_again
	return sim

## Banks what you took and ages him. Paid coins stay in the gate. A full gate sends him up a floor.
func finish_attempt(sim: FloorSim) -> void:
	var right := sim.end == ("broke" if sim.called == "hold" else "short")
	var paid := bounty() if right and sim.called == "hold" else 0
	streak = streak + 1 if right else 0
	result = {"call": sim.called, "end": sim.end, "right": right, "years": sim.years_now(), "short_by": sim.short_by(),
		"bounty": paid, "earned": sim.earned(), "streak": streak, "letter": {}, "for_you": {}, "returned": false, "outside": "", "floor": floor_no, "age_was": age()}
	money += sim.earned() + paid
	years += result.years
	asked_again = sim.asked_again
	attempt += 1
	floor_attempts += 1
	pity = pity + 1 if sim.end == "broke" else 0
	if sim.end == "short":
		near_misses += 1
		if closest == 0 or sim.short_by() < closest: closest = sim.short_by()
		if Records.best_short == 0 or sim.short_by() < Records.best_short: Records.best_short = sim.short_by()
	if sim.escaped:
		if not post.is_empty():
			if sim.called == "bait" or Records.letters.is_empty():      # the very first one always finds him
				result.letter = post
				delivered.append(post.id)
				if not Records.letters.has(post.id): Records.letters.append(post.id)
				result.for_you = Story.for_you()
				if not result.for_you.is_empty(): Records.mine.append(result.for_you.id)
			else:
				result.returned = true
				result.outside = post.outside
				sent_back += 1
		kept = sim.coins / 2
		result.merge(Story.report(self, sim))
		_climb()
	else:
		in_gate = clampi(sim.paid + 6 * theirs.get("autopay", 0), 0, toll() - 1)
		var fee := mini(in_gate, 5 * yours.get("service", 0))
		in_gate -= fee
		money += fee
		result.merge(Story.report(self, sim))
	pending_draw = not sim.escaped and not won()
	if won() or lost():
		Records.runs += 1
		if won(): Records.held += 1
		else: Records.out += 1
		Records.past.append({"kept": won(), "age": age(), "floor": mini(floor_no + 1, Defs.STAKES.size()), "attempts": attempt - 1, "letters": delivered.size()})
	Records.write()
	save()

func _climb() -> void:
	while layout.size() > 0: sell(0)      # you pack up and get it all back
	floor_no += 1
	if lost(): return
	var last := Defs.STAKES.size() - 1
	var left := range(1, last).filter(func(d): return not been.has(d))
	offer = [last] if floor_no >= last else ([left[0]] if left.size() == 1 else [left[0], left[rng.randi_range(1, left.size() - 1)]])
	dept = offer[0]
	been.append(dept)
	_open_floor()

## Who could have him next. Ask this right after he climbs, when he has only just been sent to the
## first of them. Two departments is a choice, one isn't.
func next_depts() -> Array: return offer

## Send him to another department instead, before anything is built there.
func send_to(which: int) -> void:
	if floor_attempts > 0 or not offer.has(which) or which == dept: return
	while layout.size() > 0: sell(0)
	dept = which
	been[-1] = which
	plan = FloorPlan.new(here().shut, here().rule)
	save()

func _open_floor() -> void:
	floor_attempts = 0
	near_misses = 0
	in_gate = 0
	asked_again = false
	plan = FloorPlan.new(here().shut, here().rule)
	locks_left = yours.get("lock", 0)
	post = Story.next_letter(age(), delivered, rng)

# --- The press --------------------------------------------------------------

## Your three notes. Taking one, or spoiling them all, ends the draw.
func deal() -> Array[String]:
	hand = PowerUps.deal(PowerUps.YOURS, yours, rng)
	for id in hand: if not Records.seen.has(id): Records.seen.append(id)
	return hand

## Every run after your first starts at the press, so each one leans a different way from the off.
## Three notes, at least one better than common. Empty on your first run.
func opening_draw() -> Array[String]:
	if Records.runs == 0: return []
	deal()
	if hand.all(func(id): return PowerUps.YOURS[id].rarity == PowerUps.COMMON):
		var better := PowerUps.at_rarity(PowerUps.YOURS, yours, PowerUps.RARE, hand)
		hand[rng.randi_range(0, 2)] = better[rng.randi_range(0, better.size() - 1)]
	return hand

func deal_theirs() -> Dictionary:
	var cards := PowerUps.deal(PowerUps.THEIRS, theirs, rng, [], clampi(pity - 1, 0, PowerUps.EPIC))
	return {"cards": cards, "pick": PowerUps.their_choice(cards, layout, rng)}

func reprint_cost() -> int: return roundi(Defs.PRESS_COST * pow(Defs.PRESS_RISE, presses) / 5.0) * 5

## The chance that this note comes out one rarity higher. It falls with every step up.
func reprint_odds(id: String) -> float:
	var rarity: int = PowerUps.YOURS[id].rarity
	return Defs.PRESS_ODDS[rarity] + Defs.PRESS_STREAK * mini(streak, Defs.PRESS_STREAK_MAX) if rarity < PowerUps.LEGENDARY else 0.0

func can_reprint(id: String) -> bool:
	return hand.has(id) and money >= reprint_cost() and _above(id).size() > 0

func _above(id: String) -> Array:
	var rarity: int = PowerUps.YOURS[id].rarity
	return PowerUps.at_rarity(PowerUps.YOURS, yours, rarity + 1, hand) if rarity < PowerUps.LEGENDARY else []

## Pay to put a note back under the press. It comes out better, or it's ruined.
func reprint(id: String) -> Dictionary:
	if not can_reprint(id): return {"ok": false, "id": id, "cost": 0}
	var cost := reprint_cost()
	var better := _above(id)
	money -= cost
	presses += 1
	var at := hand.find(id)
	if rng.randf() >= reprint_odds(id):
		hand.remove_at(at)
		ruined += 1
		return {"ok": false, "id": "", "cost": cost}
	hand[at] = better[rng.randi_range(0, better.size() - 1)]
	if not Records.seen.has(hand[at]): Records.seen.append(hand[at])
	return {"ok": true, "id": hand[at], "cost": cost}

func take(id: String) -> void:
	if PowerUps.YOURS.has(id):
		yours[id] = yours.get(id, 0) + 1
		if id == "lock": locks_left += 1
		leave_press()
	elif PowerUps.THEIRS.has(id): theirs[id] = theirs.get(id, 0) + 1

## You've chosen, or ruined all three. Call this if you go back to the floor with nothing.
func leave_press() -> void:
	hand.clear()
	pending_draw = false
	save()

# --- Stopping and carrying on -------------------------------------------------

const KEPT := ["attempt", "years", "end_age", "sent_back", "ruined", "closest", "floor_no", "dept", "been", "offer", "floor_attempts", "near_misses", "pity", "kept",
	"in_gate", "asked_again", "money", "layout", "yours", "theirs", "locks_left", "streak", "presses", "post", "delivered", "pending_draw", "_dice"]

## Writes the run down so it can be picked up later. The rules do this after every attempt; the
## game should too when you leave for the title. A finished run is thrown away instead.
func save() -> void:
	if Records.path == "": return
	if won() or lost():
		drop_saved()
		return
	var file := ConfigFile.new()
	for field in KEPT: file.set_value("run", field, get(field))
	file.set_value("run", "locked", plan.locked)
	file.set_value("run", "dice", rng.state)
	file.save(_saved_path())

## The run you left, or null. If `pending_draw` is true it was left at the press.
static func saved() -> RunState:
	var file := ConfigFile.new()
	if Records.path == "" or file.load(_saved_path()) != OK: return null
	var run := RunState.new(1)
	for field in KEPT:
		if not file.has_section_key("run", field): return null      # from an older version
		run.set(field, file.get_value("run", field))
	run.plan = FloorPlan.new(run.here().shut, run.here().rule)
	run.plan.locked.assign(file.get_value("run", "locked"))
	run.rng.state = file.get_value("run", "dice")
	return run

static func has_saved() -> bool: return Records.path != "" and FileAccess.file_exists(_saved_path())
static func drop_saved() -> void: if has_saved(): DirAccess.remove_absolute(ProjectSettings.globalize_path(_saved_path()))
static func _saved_path() -> String: return Records.path.get_basename() + "_run.cfg"
