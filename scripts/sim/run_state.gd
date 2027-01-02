class_name RunState
extends RefCounted
## Everything that lasts between attempts: age, floor, gate, money, tools and power-ups.
## The game and the balance check both play through this, so they follow the same rules.

var attempt := 1
var years := 0                   # how much of his life you have taken so far
var part := 0.0                  # and how far he is into the next one. The clock picks up where it left off
var end_age := Defs.END_AGE     # keep him down until this and he retires, and you win
var wealth := 0                  # which of the nine he is: how well off his family is, from Defs.WEALTH...
var ambition := 0                # ...and how ambitious he is, from Defs.AMBITION
var raises := 0                  # how many 10% raises he's had
var raised := false              # this try's pay came with one
var frozen := 0                  # how many more he's going to miss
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
var money := 0
var layout: Array = []           # placed tools: {kind, room, slot, grade, paid, n}
var stock: Array = []            # what the generator came up with today: {n, sold}
var parcels: Array = []          # the boxes in the building today, see parcels.gd
var last_parcels: Array = []     # and what came last time
var reruns := 0                  # times you've paid it to go again today
var at_sign := false             # he's at the top of the stairs and you haven't sent him anywhere yet
var staged := false              # nothing about this run gets written down: you're playing as him
var yours := {}
var theirs := {}
var sore := ""                   # the kind of trap that took most off him last time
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

func _init(run_seed := -1, how_rich := 0, how_keen := 0) -> void:
	if run_seed < 0: rng.seed = randi()      # so the checks can load the dice with one seed()
	else: rng.seed = run_seed
	wealth = how_rich
	ambition = how_keen
	money = Defs.BUDGET[wealth][ambition]
	_open_floor()

func age() -> int: return mini(Defs.START_AGE + years, end_age)
func toll() -> int: return Defs.toll_for(floor_no, yours) + Defs.SHRINK * shrunk
func price(kind: String) -> int: return Defs.price(kind, attempt, yours.get("discount", 0))
func kind_of(n: int) -> String: return Defs.kind_of(n, dept)

# --- Who he is, and what he's paid --------------------------------------------

## His family's money and his ambition as they are now. Two of your power-ups wear them down.
func wealth_now() -> int: return maxi(0, wealth - yours.get("inheritance", 0))
func ambition_now() -> int: return maxi(0, ambition - yours.get("burnout", 0))
func gait() -> float: return Defs.AMBITION[ambition_now()].speed * (1.0 - 0.15 * yours.get("doomscroll", 0))

## Where every coin he walks in with comes from: {id, text, n}. They add up to coins(). On his pay, `up` is how
## much of it is this try's raise, or 0 if he didn't get one.
func payslip() -> Array:
	var pay := Defs.wage(raises)
	var w: Dictionary = Defs.WEALTH[wealth_now()]
	var out := [{"id": "pay", "text": "His pay", "n": pay, "up": pay - Defs.wage(raises - 1) if raised else 0}]
	if w.every > 1: out.append({"id": "wealth", "text": "From his trust fund", "n": pay * (w.every - 1)})
	elif w.start > 1: out.append({"id": "wealth", "text": "From his parents", "n": Defs.WAGE * (w.start - 1)})
	if theirs.has("raise"): out.append({"id": "raise", "text": PowerUps.THEIRS.raise.name, "n": 10 * theirs.raise})
	var sum: int = out.reduce(func(so_far, line): return so_far + line.n, 0)
	if yours.has("inflation"): out.append({"id": "inflation", "text": "Inflation", "n": -roundi(sum * [0.3, 0.5][yours.inflation - 1])})
	if yours.has("rent_rise"): out.append({"id": "rent_rise", "text": "His rent going up", "n": -8 * yours.rent_rise})
	if floor_attempts == 0 and kept > 0: out.append({"id": "kept", "text": "Left over from downstairs", "n": kept})
	return out

func coins() -> int: return payslip().reduce(func(so_far, line): return so_far + line.n, 0)

func rent() -> int: return Defs.BRANCH_RENT * layout.size() * yours.get("branch", 0)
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

## Puts a trap in a room and pays for it. If there's one there already it's sold first.
func buy(kind: String, slot: Vector2i, grade := 0, n := -1) -> bool:
	var there := placed_at(slot)
	var old: Dictionary = layout[there] if there >= 0 else {}
	if there >= 0: layout.remove_at(there)
	var cost := price(kind)
	if money + old.get("paid", 0) < cost:
		if not old.is_empty(): layout.insert(there, old)      # can't afford it, so the old one stays
		return false
	if not old.is_empty(): _paid_back(old)
	money -= cost
	layout.append({"kind": kind, "room": slot.x, "slot": slot.y, "grade": grade, "paid": cost, "n": n})
	return true

## Buys one of today's numbers.
func buy_stock(i: int, slot: Vector2i) -> bool:
	if stock[i].sold: return false
	var n: int = stock[i].n
	stock[i].sold = buy(kind_of(n), slot, Defs.grade_of(n), n)
	return stock[i].sold

## You get back what you paid for it, and if it was one of today's you can change your mind again.
func sell(i: int) -> void: _paid_back(layout.pop_at(i))

func _paid_back(t: Dictionary) -> void:
	money += t.get("paid", 0)
	for s in stock:
		if s.sold and s.n == t.get("n", -1):
			s.sold = false
			break

## Moving a trap is free. If there's one there already they swap places.
func move(i: int, slot: Vector2i) -> void:
	var there := placed_at(slot)
	if there >= 0:
		layout[there].room = layout[i].room
		layout[there].slot = layout[i].slot
	layout[i].room = slot.x
	layout[i].slot = slot.y

# --- The number generator ------------------------------------------------------

## The day's numbers. It does this by itself before every attempt. True if there's anything new to see.
func restock() -> bool:
	if not stock.is_empty(): return false
	_run_numbers()
	_deliver()
	return true

## Today's parcels. Nobody gets one on his very first try, and there's always one on the second.
func _deliver() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([rng.state, attempt, "post"])
	var new_here := Records.runs == 0 and not staged
	parcels = Parcels.deliver(plan, attempt, dice, last_parcels, -1 if not new_here or attempt > 2 else attempt - 1, layout)
	plan.boxes = parcels.map(func(p): return p.cell)

func rerun_cost() -> int: return roundi(Defs.RERUN_COST * pow(Defs.RERUN_RISE, reruns) / 5.0) * 5

func rerun() -> bool:
	if money < rerun_cost(): return false
	money -= rerun_cost()
	reruns += 1
	_run_numbers()
	return true

func _run_numbers() -> void:
	stock.clear()
	var first := Records.runs == 0 and attempt == 1 and reruns == 0 and not staged
	while stock.size() < Defs.HAND:
		var n: int = Defs.FIRST_HAND[stock.size()] if first else rng.randi_range(0, 999)
		if not stock.any(func(s): return s.n == n) and not layout.any(func(t): return t.get("n", -1) == n): stock.append({"n": n, "sold": false})

func lock_door(door: Vector2i) -> bool:
	if locks_left <= 0 or not plan.can_lock(door): return false
	plan.locked.append(door)
	locks_left -= 1
	return true

# --- An attempt -------------------------------------------------------------

func ghosts() -> Ghosts:
	var g := Ghosts.new()
	var twin := RunState.new(1)
	for field in ["attempt", "years", "part", "end_age", "wealth", "ambition", "raises", "raised", "frozen", "floor_no", "dept", "floor_attempts", "kept", "shrunk", "last_card", "pity", "in_gate", "asked_again", "sore"]: twin.set(field, get(field))
	twin.layout = layout.duplicate(true)
	twin.yours = yours.duplicate()
	twin.theirs = theirs.duplicate()
	twin.parcels = parcels.duplicate(true)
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
var _rent_due := 0              # what you couldn't pay when he set off. It comes out of what you take

## What he knows about the floor before he sets out: what Bea's told him, and what he can see with his glasses on.
## None of it's much use to somebody who picks his own doors.
func _warn() -> void:
	plan.shun = sore if theirs.has("bea") and not staged else ""
	plan.glasses = theirs.has("glasses") and not staged

## Starts the attempt for real.
func start_attempt(rng_seed: int) -> FloorSim:
	walking = {"seed": rng_seed}
	save()
	if not staged: Story.heard(self)
	var now := mini(money, rent())
	money -= now
	_rent_due = rent() - now
	var sim := practice(rng_seed)
	if not staged: sim.start_scouting()      # if you're him, nobody tells you
	return sim

## Which door you'd want him to take at every fork on the floor as it stands, and which he'd go for. See Scout.
func scout() -> Scout: return Scout.new(practice(1))

## The same attempt with nothing at stake.
func practice(rng_seed: int) -> FloorSim:
	var sim := FloorSim.new()
	_warn()
	sim.floor_no = floor_no
	sim.dept = dept
	sim.rule = here().rule
	sim.clock = part
	sim.years_left = end_age - age()
	sim.may_card = not last_card
	sim.age = age()
	sim.gait = gait()
	sim.looks_first = Defs.AMBITION[ambition_now()].doors
	sim.unread = Parcels.ALL.keys().filter(func(id): return not Records.told.has("box_" + id))
	sim.buys = Defs.WEALTH[wealth_now()].buys
	sim.parcels = parcels.duplicate(true)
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
	stock.clear()
	reruns = 0
	last_parcels = parcels.map(func(p): return p.id)
	parcels = []
	money = maxi(0, money + sim.earned() - _rent_due)      # an Invoice Book can't take more than you've got
	_rent_due = 0
	years += result.years
	part = sim.clock - result.years
	asked_again = sim.asked_again
	last_card = sim.carded
	attempt += 1
	result.merge({"paid": sim.start_coins, "took": sim.earned() - sim.postage, "put_in": sim._fed, "left": sim.coins, "spent": sim.spent, "parcels": sim.parcels, "fees": _fees(sim)})      # where his money went
	raised = frozen == 0
	if raised: raises += 1
	else: frozen -= 1
	floor_attempts += 1
	pity = pity + 1 if sim.end == "broke" else 0
	most = maxi(most, result.years)
	if sim.end == "short":
		if closest == 0 or sim.short_by() < closest: closest = sim.short_by()
		if not staged and (Records.best_short == 0 or sim.short_by() < Records.best_short): Records.best_short = sim.short_by()
	kept = sim.coins / 2
	var most_taken := 0
	sore = ""
	for tool in sim.tools:
		if tool.taken <= most_taken: continue
		most_taken = tool.taken
		sore = tool.kind
	if not sim.escaped: in_gate = sim.paid
	if not sim.escaped and age() < end_age: _close_gate()
	_warn()
	result.gate_now = toll() if result.climbed else in_gate
	if result.climbed and not staged: _his_post()
	result.merge(Story.report(self, sim))
	if not staged: Story.seen(self, sim)
	if result.climbed: _climb()
	pending_draw = not sim.escaped and not won() and not lost()
	if staged: return
	if won() or lost():
		Records.runs += 1
		if won():
			Records.held += 1
			result.first = not Records.retired.has(Defs.courier(wealth, ambition))      # one more marked off
			if result.first: Records.retired.append(Defs.courier(wealth, ambition))
			for id in yours: if not Records.kept_with.has(id): Records.kept_with.append(id)
		else: Records.out += 1
		result.record = most > Records.most and Records.most > 0
		Records.most = maxi(Records.most, most)
		Records.past.append({"kept": won(), "age": age(), "floor": mini(floor_no + 1, Defs.STAKES.size()), "attempts": attempt - 1, "letters": delivered.size(), "wealth": wealth, "ambition": ambition})
	Records.write()
	save()

## The lines on the report that aren't traps, biggest first: [id, coins]. Story.fee_name has the words.
func _fees(sim: FloorSim) -> Array:
	var all := sim.fees.duplicate()
	if sim.spent > 0: all.parcels = sim.spent
	if sim.invoiced > 0: all.invoice = -sim.invoiced
	var out := all.keys().map(func(id): return [id, all[id]])
	out.sort_custom(func(a, b): return a[1] > b[1])
	return out

## The gate shuts with him still this side of it. Your notes about the gate take effect now.
func _close_gate() -> void:
	if yours.has("shrinkflation"): shrunk += 1
	var fee := mini(in_gate, 8 * yours.get("service", 0))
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
	floor_no += 1                         # your traps go up with him, and stand where they stood
	if lost(): return
	var last := Defs.STAKES.size() - 1
	var left := range(1, last).filter(func(d): return not been.has(d))
	offer = [last] if floor_no >= last else ([left[0]] if left.size() == 1 else [left[0], left[rng.randi_range(1, left.size() - 1)]])
	dept = offer[0]
	at_sign = offer.size() > 1
	been.append(dept)
	_open_floor()

## Who could have him next. Ask this right after he climbs, when he has only just been sent to the
## first of them. Two departments is a choice, one isn't.
func next_depts() -> Array: return offer

## Send him to another department instead, before anything is built there.
func send_to(which: int) -> void:
	at_sign = false
	if floor_attempts > 0 or not offer.has(which) or which == dept: return
	dept = which
	been[-1] = which
	plan = FloorPlan.new(here().shut, here().rule)
	if not parcels.is_empty(): _deliver()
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
	if Records.runs == 0 and attempt == 2 and not staged: not_now = PowerUps.NOT_FIRST
	hand = PowerUps.deal(PowerUps.YOURS, yours, rng, not_now + _no_use(), PowerUps.COMMON, layout.map(func(t): return t.kind))
	table = hand.duplicate()
	var ready := PowerUps.mergers(yours)
	if ready.size() > 0 and rng.randf() < Defs.MERGER_ODDS:      # it takes the place of your most ordinary note
		var low := 0
		for i in hand.size(): if PowerUps.YOURS[hand[i]].rarity < PowerUps.YOURS[hand[low]].rarity: low = i
		hand[low] = ready[rng.randi_range(0, ready.size() - 1)]
	if not staged: for id in hand: if not Records.seen.has(id): Records.seen.append(id)
	save()
	return hand

## What would do nothing to this one: he's got no family money left to tax, or no ambition left to burn out.
func _no_use() -> Array: return (["inheritance"] if wealth_now() == 0 else []) + (["burnout"] if ambition_now() == 0 else [])

## Every run after your first starts at the press, so each one leans a different way from the off.
## Three notes, at least one better than common. Empty on your first run.
func opening_draw() -> Array[String]:
	if Records.runs == 0: return []
	if dealt: return hand
	deal()
	if hand.all(func(id): return PowerUps.YOURS[id].rarity == PowerUps.COMMON):
		var better := PowerUps.at_rarity(PowerUps.YOURS, yours, PowerUps.RARE, hand + _no_use()).filter(func(x): return not PowerUps.YOURS[x].has("needs_trap"))
		hand[rng.randi_range(0, 2)] = better[rng.randi_range(0, better.size() - 1)]
	save()
	return hand

func deal_theirs() -> Dictionary:
	if not his_hand.is_empty(): return his_hand
	var cards := PowerUps.deal(PowerUps.THEIRS, theirs, rng, his_table + (["smarts", "bea", "glasses"] if staged else []), clampi(pity - 1, 0, PowerUps.EPIC))
	his_table = cards.duplicate()
	his_hand = {"cards": cards, "pick": PowerUps.their_choice(cards, layout, rng, sore)}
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
	if rarity >= PowerUps.LEGENDARY: return []
	return PowerUps.at_rarity(PowerUps.YOURS, yours, rarity + 1, hand + _no_use()).filter(func(x): return not PowerUps.YOURS[x].has("needs_trap") or layout.any(func(t): return t.kind == PowerUps.YOURS[x].needs_trap))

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
	if not staged and not Records.seen.has(hand[at]): Records.seen.append(hand[at])
	save()
	return {"ok": true, "id": hand[at], "cost": cost}

func take(id: String) -> void:
	table.erase(id)
	his_table.erase(id)
	if PowerUps.YOURS.has(id):
		if id == "discount":
			for i in layout.size():      # what you've bought already gets it too
				var off := roundi(layout[i].get("paid", 0) * 0.1 / (1.0 - 0.1 * yours.get("discount", 0)))
				layout[i].paid = layout[i].get("paid", 0) - off
				money += off
		yours[id] = yours.get(id, 0) + 1
		if id == "lock": locks_left += 1
		if id == "wage_freeze":      # the one he was about to have is the first to go
			frozen += 2 if raised else 3
			raises -= int(raised)
			raised = false
		if not staged: Records.printed[id] = Records.printed.get(id, 0) + 1
		leave_press()
	elif PowerUps.THEIRS.has(id):
		theirs[id] = theirs.get(id, 0) + 1
		_warn()
		if not staged: Records.given[id] = Records.given.get(id, 0) + 1

## You've chosen, or ruined all three. Call this if you go back to the floor with nothing.
func leave_press() -> void:
	hand.clear()
	dealt = false
	his_hand = {}
	pending_draw = false
	save()

# --- Stopping and carrying on -------------------------------------------------

const RETIRED := ["admin", "autopay", "crowbar", "shoes"]
const LATER := ["sore", "parcels", "last_parcels", "part", "stock", "reruns", "at_sign", "wealth", "ambition", "raises", "raised", "frozen"]            # runs saved before these existed carry on without them
const KEPT := ["attempt", "years", "end_age", "ruined", "closest", "most", "floor_no", "dept", "been", "offer", "floor_attempts", "shrunk", "last_card", "pity", "kept",
	"in_gate", "asked_again", "money", "layout", "yours", "theirs", "locks_left", "presses", "table", "his_table", "post", "delivered", "pending_draw", "hand", "dealt", "his_hand", "walking", "_dice"]

## Writes the run down so it can be picked up later. It's done before and after every attempt and at
## the press; the game should too when you leave for the title. A finished run is thrown away instead.
func save() -> void:
	if Records.path == "" or staged: return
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
	if not file.has_section_key("run", "raises"):      # from before his pay went up by 10% a try, when the paywalls were dearer
		run.raises = run.attempt - 1
		run.raised = run.raises > 0
		run.in_gate = mini(run.in_gate, run.toll() - 1)
	for gone in RETIRED:      # a run saved with a note that no longer exists carries on without it
		run.yours.erase(gone)
		run.theirs.erase(gone)
		run.hand.erase(gone)
		if run.his_hand.get("cards", []).has(gone): run.his_hand = {}      # people bring him three others
	# His post has been rewritten since some runs were saved.
	run.delivered = run.delivered.filter(func(id): return Story.SINCE.has(id))
	if not run.post.is_empty(): run.post = Story.letter(run.post.get("id", "")) if Story.SINCE.has(run.post.get("id")) else Story.next_letter(run.age(), run.delivered, run.rng)
	if not run._makes_sense(): return null
	run.plan = FloorPlan.new(run.here().shut, run.here().rule)
	run.plan.locked.assign(file.get_value("run", "locked"))
	run.plan.boxes = run.parcels.map(func(p): return p.cell)
	run.rng.state = file.get_value("run", "dice")
	for i in run.layout.size():      # from before traps had a rarity and a receipt
		run.layout[i].merge({"grade": 0, "n": -1, "paid": Defs.price(run.layout[i].kind, 1)})
	for i in range(run.layout.size() - 1, -1, -1):      # from when more of them fitted in the first room and the last. You get your money back
		if run.layout[i].slot >= run.plan.slots[run.layout[i].room]: run.sell(i)
	return run

func _makes_sense() -> bool:
	if wealth not in range(3) or ambition not in range(3) or raises < 0 or frozen < 0: return false
	if part < 0.0 or part >= 1.0 or floor_no < 0 or floor_no >= Defs.STAKES.size() or dept < 0 or dept >= Defs.DEPTS.size() or won(): return false
	if not yours.keys().all(func(id): return PowerUps.YOURS.has(id)) or not theirs.keys().all(func(id): return PowerUps.THEIRS.has(id)): return false
	if not hand.all(func(id): return PowerUps.YOURS.has(id)) or not his_hand.get("cards", []).all(func(id): return PowerUps.THEIRS.has(id)): return false
	if not (offer + been).all(func(d): return d is int and d >= 0 and d < Defs.DEPTS.size()): return false
	if not delivered.all(func(id): return Story.SINCE.has(id)) or not (post.is_empty() or Story.SINCE.has(post.get("id"))): return false
	if parcels.size() > Parcels.MOST or not parcels.all(func(p): return p is Dictionary and Parcels.ALL.has(p.get("id")) and p.get("cell") in range(1, 8) and p.get("price") is int and p.get("n") is int and p.get("state") is String): return false
	return layout.all(func(t): return t is Dictionary and Defs.TOOLS.has(t.get("kind")) and t.get("room") in range(9) and t.get("slot") in range(3) and t.get("grade", 0) in range(4)) and stock.all(func(s): return s is Dictionary and s.get("n") is int and s.n >= 0 and s.n <= 999 and s.get("sold") is bool)

static func has_saved() -> bool: return saved() != null
static func drop_saved() -> void: if Records.path != "": Records.scrap(_saved_path())
static func _saved_path() -> String: return Records.path.get_basename() + "_run.cfg"
