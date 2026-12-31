class_name RunState
extends RefCounted
## Everything that lasts between attempts: age, floor, gate, money, tools and power-ups.
## The game and the balance check both play through this, so they follow the same rules.

var attempt := 1
var years := 0                   # how much of his life you have taken so far
var part := 0.0                  # and how far he is into the next one. The clock picks up where it left off
var end_age := Defs.END_AGE     # keep him until this and you win; it rises with every win
var ruined := 0                  # notes the press spoiled
var most := 0                    # the most years one attempt has cost him
var closest := 0                 # the fewest coins he fell short by, 0 for never
var floor_no := 0
var dept := 0                    # whose floor it is, from Defs.DEPTS
var offer: Array = []            # the departments you could have sent him to
var been: Array = [0]            # departments that have had him
var floor_attempts := 0          # how many attempts this floor has held
var shrunk := 0                  # times this gate has got bigger
var last_card := false           # he found a scratch card last time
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
var presses := 0                 # notes you have put back under the press this run
var hand: Array[String] = []     # the notes on the table right now
var dealt := false               # they've been dealt for this draw, even if you've ruined them all since
var his_hand := {}               # what people gave him this time, and which he took
var table: Array = []            # what you were dealt last time and didn't take
var his_table: Array = []
var post := {}                   # the sealed letter on this floor
var delivered: Array = []        # letters he has read in this run
var walking := {}                # the attempt he's on: {seed}. Leave and come back, and it happens again
var pending_draw := false        # an attempt has ended and nobody has chosen a power-up yet
var result := {}                 # how the last attempt went; see finish_attempt
var rng := RandomNumberGenerator.new()

func _init(run_seed := -1) -> void:
	if run_seed < 0: rng.randomize()
	else: rng.seed = run_seed
	end_age = Defs.retire_at(Records.held)
	_open_floor()

func age() -> int: return mini(Defs.START_AGE + years, end_age)
func toll() -> int: return Defs.toll_for(floor_no, yours) + Defs.SHRINK * shrunk
func price(kind: String) -> int: return Defs.price(kind, layout.size(), mini(floor_no, Defs.STAKES.size() - 1), yours.get("discount", 0))
func coins() -> int: return Defs.coins_for(attempt) + 10 * theirs.get("raise", 0) + (kept if floor_attempts == 0 else 0)
func rent() -> int: return mini(money, Defs.BRANCH_RENT * layout.size() * yours.get("branch", 0))
func won() -> bool: return age() >= end_age and not lost()
func lost() -> bool: return floor_no >= Defs.STAKES.size()
func here() -> Dictionary: return Defs.STAKES[mini(floor_no, Defs.STAKES.size() - 1)].merged(Defs.DEPTS[dept])
func rule() -> Dictionary: return {"name": here().rule_name, "text": here().rule_text}
func letter() -> Dictionary: return post
func subject() -> String: return Story.NAME if Records.letters.size() > 0 or Records.told.has("name") else Story.NO_NAME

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

# --- An attempt -------------------------------------------------------------

func ghosts() -> Ghosts:
	var g := Ghosts.new()
	var twin := RunState.new(1)
	for field in ["attempt", "years", "part", "end_age", "floor_no", "dept", "floor_attempts", "kept", "shrunk", "last_card", "pity", "in_gate", "asked_again"]: twin.set(field, get(field))
	twin.layout = layout.duplicate(true)
	twin.yours = yours.duplicate()
	twin.theirs = theirs.duplicate()
	twin.plan = FloorPlan.new(here().shut, here().rule)
	twin.plan.locked = plan.locked.duplicate()
	g.run = twin
	g.dice = hash([attempt, floor_no, _dice])
	return g

## How the attempt you're watching will end, from exactly where he is now. See Ghosts.
func ghosts_from(sim: FloorSim) -> Ghosts:
	var g := Ghosts.new()
	g.now = sim.fork(0)
	g.dice = hash([attempt, floor_no, _dice, "walk"])
	return g

var _dice := randi()

## Starts the attempt for real.
func start_attempt(rng_seed: int) -> FloorSim:
	walking = {"seed": rng_seed}
	save()
	Story.heard(self)
	money -= rent()
	return practice(rng_seed)

## The same attempt with nothing at stake.
func practice(rng_seed: int) -> FloorSim:
	var sim := FloorSim.new()
	sim.floor_no = floor_no
	sim.dept = dept
	sim.rule = here().rule
	sim.clock = part
	sim.years_left = end_age - age()
	sim.may_card = not last_card
	sim.age = age()
	sim.setup(layout, coins(), rng_seed, plan, yours, theirs)
	sim.toll = toll()
	sim.paid = in_gate
	sim.paid_before = in_gate
	sim.asked_again = asked_again
	return sim

## Banks what you took and ages him. The coins he paid stay in the gate, and only those.
func finish_attempt(sim: FloorSim) -> void:
	result = {"end": sim.end, "years": sim.years_now(), "extra": sim.extra, "seconds": roundi(sim.t), "short_by": sim.short_by(),
		"earned": sim.earned(), "letter": {}, "for_you": {}, "floor": floor_no, "age_was": age(), "gate_was": sim.paid, "climbed": sim.escaped}
	walking = {}
	money += sim.earned()
	years += result.years
	part = sim.clock - result.years
	asked_again = sim.asked_again
	last_card = sim.carded
	attempt += 1
	floor_attempts += 1
	pity = pity + 1 if sim.end == "broke" else 0
	most = maxi(most, result.years)
	if sim.end == "short":
		if closest == 0 or sim.short_by() < closest: closest = sim.short_by()
		if Records.best_short == 0 or sim.short_by() < Records.best_short: Records.best_short = sim.short_by()
	kept = sim.coins / 2
	if not sim.escaped: in_gate = sim.paid
	if not sim.escaped and age() < end_age: _close_gate()
	result.gate_now = toll() if result.climbed else in_gate
	if result.climbed: _his_post()
	result.merge(Story.report(self, sim))
	Story.seen(self, sim)
	if result.climbed: _climb()
	pending_draw = not sim.escaped and not won() and not lost()
	if won() or lost():
		Records.runs += 1
		if won():
			Records.held += 1
			for id in yours: if not Records.kept_with.has(id): Records.kept_with.append(id)
		else: Records.out += 1
		result.record = most > Records.most and Records.most > 0
		Records.most = maxi(Records.most, most)
		Records.past.append({"kept": won(), "age": age(), "floor": mini(floor_no + 1, Defs.STAKES.size()), "attempts": attempt - 1, "letters": delivered.size()})
	Records.write()
	save()

## The gate shuts with him still this side of it. Your notes about the gate take effect now.
func _close_gate() -> void:
	if yours.has("shrinkflation"): shrunk += 1
	var fee := mini(in_gate, 5 * yours.get("service", 0))
	in_gate -= fee
	money += fee

## What was waiting for him on the other side of the paywall.
func _his_post() -> void:
	if post.is_empty(): return
	result.letter = post
	delivered.append(post.id)
	if not Records.letters.has(post.id): Records.letters.append(post.id)
	result.for_you = Story.for_you()
	if not result.for_you.is_empty(): Records.mine.append(result.for_you.id)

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
	shrunk = 0
	in_gate = 0
	asked_again = false
	plan = FloorPlan.new(here().shut, here().rule)
	locks_left = yours.get("lock", 0)
	post = Story.next_letter(age(), delivered, rng)

# --- The press --------------------------------------------------------------

## Your three notes. Taking one, or leaving with none, ends the draw. Until then they're what they are.
func deal() -> Array[String]:
	if dealt: return hand
	dealt = true
	var not_now := table      # nothing you turned down comes straight back
	if Records.runs == 0 and attempt == 2: not_now = PowerUps.NOT_FIRST
	hand = PowerUps.deal(PowerUps.YOURS, yours, rng, not_now)
	table = hand.duplicate()
	var ready := PowerUps.mergers(yours)
	if ready.size() > 0 and rng.randf() < Defs.MERGER_ODDS:      # it takes the place of your most ordinary note
		var low := 0
		for i in hand.size(): if PowerUps.YOURS[hand[i]].rarity < PowerUps.YOURS[hand[low]].rarity: low = i
		hand[low] = ready[rng.randi_range(0, ready.size() - 1)]
	for id in hand: if not Records.seen.has(id): Records.seen.append(id)
	save()
	return hand

## Every run after your first starts at the press, so each one leans a different way from the off.
## Three notes, at least one better than common. Empty on your first run.
func opening_draw() -> Array[String]:
	if Records.runs == 0: return []
	if dealt: return hand
	deal()
	if hand.all(func(id): return PowerUps.YOURS[id].rarity == PowerUps.COMMON):
		var better := PowerUps.at_rarity(PowerUps.YOURS, yours, PowerUps.RARE, hand)
		hand[rng.randi_range(0, 2)] = better[rng.randi_range(0, better.size() - 1)]
	save()
	return hand

func deal_theirs() -> Dictionary:
	if not his_hand.is_empty(): return his_hand
	var cards := PowerUps.deal(PowerUps.THEIRS, theirs, rng, his_table, clampi(pity - 1, 0, PowerUps.EPIC))
	his_table = cards.duplicate()
	his_hand = {"cards": cards, "pick": PowerUps.their_choice(cards, layout, rng)}
	return his_hand

func reprint_cost() -> int: return roundi(Defs.PRESS_COST * pow(Defs.PRESS_RISE, presses) / 5.0) * 5

## The chance that this note comes out one rarity higher. It falls with every step up.
func reprint_odds(id: String) -> float:
	var rarity: int = PowerUps.YOURS[id].rarity
	return Defs.PRESS_ODDS[rarity] if rarity < PowerUps.LEGENDARY else 0.0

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
		save()
		return {"ok": false, "id": "", "cost": cost}
	hand[at] = better[rng.randi_range(0, better.size() - 1)]
	if not Records.seen.has(hand[at]): Records.seen.append(hand[at])
	save()
	return {"ok": true, "id": hand[at], "cost": cost}

func take(id: String) -> void:
	table.erase(id)
	his_table.erase(id)
	if PowerUps.YOURS.has(id):
		if id == "discount": money += 2 * layout.size() * (layout.size() - 1) / 2      # what you've bought already gets it too
		yours[id] = yours.get(id, 0) + 1
		if id == "lock": locks_left += 1
		Records.printed[id] = Records.printed.get(id, 0) + 1
		leave_press()
	elif PowerUps.THEIRS.has(id):
		theirs[id] = theirs.get(id, 0) + 1
		Records.given[id] = Records.given.get(id, 0) + 1

## You've chosen, or ruined all three. Call this if you go back to the floor with nothing.
func leave_press() -> void:
	hand.clear()
	dealt = false
	his_hand = {}
	pending_draw = false
	save()

# --- Stopping and carrying on -------------------------------------------------

const RETIRED := ["admin", "autopay"]
const LATER := ["part"]            # runs saved before these existed carry on without them
const KEPT := ["attempt", "years", "end_age", "ruined", "closest", "most", "floor_no", "dept", "been", "offer", "floor_attempts", "shrunk", "last_card", "pity", "kept",
	"in_gate", "asked_again", "money", "layout", "yours", "theirs", "locks_left", "presses", "table", "his_table", "post", "delivered", "pending_draw", "hand", "dealt", "his_hand", "walking", "_dice"]

## Writes the run down so it can be picked up later. It's done before and after every attempt and at
## the press; the game should too when you leave for the title. A finished run is thrown away instead.
func save() -> void:
	if Records.path == "": return
	if won() or lost():
		drop_saved()
		return
	var file := ConfigFile.new()
	for field in KEPT + LATER: file.set_value("run", field, get(field))
	file.set_value("run", "locked", plan.locked)
	file.set_value("run", "dice", rng.state)
	Records.put(file, _saved_path())

## The run you left, or null. If `pending_draw` is true it was left at the press. A run that's
## damaged, or written by a version with other cards in it, doesn't count.
static func saved() -> RunState:
	if Records.path == "": return null
	var file := Records.fetch(_saved_path())
	if file == null: return null
	var run := RunState.new(1)
	for field in LATER + KEPT + ["locked", "dice"]:
		if field in LATER and not file.has_section_key("run", field): continue
		if not file.has_section_key("run", field): return null
		var was: Variant = file.get_value("run", field)
		var like: Variant = run.plan.locked if field == "locked" else (0 if field == "dice" else run.get(field))
		if typeof(was) != typeof(like): return null
		if field == "hand": run.hand.assign(was)
		elif field not in ["locked", "dice"]: run.set(field, was)
	for gone in RETIRED:      # a run saved with a note that no longer exists carries on without it
		run.yours.erase(gone)
		run.theirs.erase(gone)
		run.hand.erase(gone)
		if run.his_hand.has("cards"): run.his_hand.cards.erase(gone)
	# His post has been rewritten since some runs were saved.
	run.delivered = run.delivered.filter(func(id): return Story.SINCE.has(id))
	if not run.post.is_empty(): run.post = Story.letter(run.post.get("id", "")) if Story.SINCE.has(run.post.get("id")) else Story.next_letter(run.age(), run.delivered, run.rng)
	if not run._makes_sense(): return null
	run.plan = FloorPlan.new(run.here().shut, run.here().rule)
	run.plan.locked.assign(file.get_value("run", "locked"))
	run.rng.state = file.get_value("run", "dice")
	return run

func _makes_sense() -> bool:
	if part < 0.0 or part >= 1.0 or floor_no < 0 or floor_no >= Defs.STAKES.size() or dept < 0 or dept >= Defs.DEPTS.size() or won(): return false
	if not yours.keys().all(func(id): return PowerUps.YOURS.has(id)) or not theirs.keys().all(func(id): return PowerUps.THEIRS.has(id)): return false
	if not hand.all(func(id): return PowerUps.YOURS.has(id)) or not his_hand.get("cards", []).all(func(id): return PowerUps.THEIRS.has(id)): return false
	if not (offer + been).all(func(d): return d is int and d >= 0 and d < Defs.DEPTS.size()): return false
	if not delivered.all(func(id): return Story.SINCE.has(id)) or not (post.is_empty() or Story.SINCE.has(post.get("id"))): return false
	return layout.all(func(t): return t is Dictionary and Defs.TOOLS.has(t.get("kind")) and t.get("room") in range(9) and t.get("slot") in range(3))

static func has_saved() -> bool: return saved() != null
static func drop_saved() -> void: if Records.path != "": Records.scrap(_saved_path())
static func _saved_path() -> String: return Records.path.get_basename() + "_run.cfg"
