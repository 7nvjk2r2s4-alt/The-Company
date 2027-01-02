class_name Manager
extends RefCounted
## Plays the Company's side by itself: what to buy, where to put it, and what to print at the press. The balance
## check plays whole runs with it, and it's who you're up against when you play as him.

var rng := RandomNumberGenerator.new()
var care := 4                     # how many floors it compares before each attempt: 1 is careless, 6 is thoughtful
var moody := false                # careful one day and careless the next
var men := 6                      # how many practice men it sends round each of them. You get ten
var saw := func(_id: String) -> void: pass      # told about every note it's dealt

const LONGEST := 24.0             # against you, the most seconds it'll have you stand by a Time Clock. Watching him wait is a good joke, and waiting isn't
const GATE_WORTH := 14.0          # what a whole paywall's worth of attempts feels worth, in years

func _init(dice := 1, how_careful := 4) -> void:
	rng.seed = dice
	care = how_careful

## Who you're up against when you're him. Some days it has a proper look at the floor and some days it doesn't.
## The middle one of the nine should be yours about two times in three.
static func against_you(dice: int) -> Manager:
	var boss := Manager.new(dice, 1)
	boss.moody = true
	boss.men = 1
	return boss

## A day's work: look at the numbers, buy, move things about, and maybe pay for more numbers.
func set_up(run: RunState) -> void:
	run.restock()
	if moody: care = rng.randi_range(1, 2)
	for go in 4:
		_arrange(run)
		if run.stock.all(func(s): return s.sold) or go < 2:      # a thin hand is worth another go if there's money for what's in it
			if run.money >= run.rerun_cost() + run.price("bill") * 1.3 and run.rerun(): continue
		break
	lock_up(run)

## Whether a Time Clock would have you standing about for longer than anybody wants to play. Red Tape doubles it.
func too_long(strength: float, tape: int) -> bool: return moody and Defs.SHIFT * strength * pow(2.0, tape) > LONGEST

## The best of a few rough goes at the floor.
func _arrange(run: RunState) -> void:
	var best := {}
	var top := -1e9
	var was := _note(run)
	for i in care:
		_put_back(run, was)
		if i > 0 or run.floor_attempts == 0: _shuffle(run)
		_spend(run)
		var v := looks_like(run) if care > 1 else 0.0      # nothing to compare it with
		if v > top:
			top = v
			best = _note(run)
	_put_back(run, best)

func _note(run: RunState) -> Dictionary: return {"layout": run.layout.duplicate(true), "money": run.money, "stock": run.stock.duplicate(true)}
func _put_back(run: RunState, n: Dictionary) -> void:
	run.layout = n.layout.duplicate(true)
	run.money = n.money
	run.stock = n.stock.duplicate(true)

func _slots(run: RunState) -> Array:
	var out := []
	var odds := run.plan.room_odds([])
	for r in run.plan.slots.size(): if odds[r] > 0.0: for s in run.plan.slots[r]: out.append(Vector2i(r, s))
	return out

func _pick(from: Array) -> Variant: return from.pop_at(rng.randi_range(0, from.size() - 1))

## Somewhere to put a trap. He takes the easy door, usually, and he goes out of his way for a parcel.
func _place(run: RunState, free: Array) -> Vector2i:
	if care < 2: return _pick(free)
	var odds := run.plan.room_odds(run.layout, Defs.AMBITION[run.ambition_now()].doors)
	var best: int = rng.randi_range(0, free.size() - 1)
	var other: int = rng.randi_range(0, free.size() - 1)
	if odds[free[other].x] > odds[free[best].x]: best = other
	return free.pop_at(best)

## Everything it owns, somewhere else.
func _shuffle(run: RunState) -> void:
	var free := _slots(run)
	var spare := []                  # rooms he can't get to
	for r in 9: for s in run.plan.slots[r]: if not free.has(Vector2i(r, s)): spare.append(Vector2i(r, s))
	for t in run.layout:
		if free.is_empty(): free = spare
		var to := _place(run, free)
		t.room = to.x
		t.slot = to.y

## Buys what it fancies, best first, keeping a random share of its money back.
func _spend(run: RunState) -> void:
	var keep := int(run.money * [0.0, 0.0, 0.25, 0.5][rng.randi_range(0, 3)])
	var free := _slots(run).filter(func(s): return run.placed_at(s) < 0)
	var order := range(run.stock.size())
	order.sort_custom(func(a, b): return run.stock[a].n > run.stock[b].n)
	for i in order:
		if free.is_empty(): return
		if run.stock[i].sold or run.price(run.kind_of(run.stock[i].n)) > run.money - keep: continue
		if run.kind_of(run.stock[i].n) == "clock" and too_long(Defs.strength("clock", Defs.grade_of(run.stock[i].n)), run.yours.get("red_tape", 0)): continue
		run.buy_stock(i, _place(run, free))

## What a player might feel an attempt was worth, in years. A floor only has so many attempts in it, and money matters less the more of it there is.
func worth(run: RunState, sim: FloorSim) -> float:
	var v := float(sim.years_now()) + sim.earned() / (90.0 + run.money * 0.25)
	v -= float(sim.toll if sim.escaped else sim.paid - sim.paid_before) / sim.toll * GATE_WORTH
	if sim.escaped: v -= sim.coins * 0.01
	if run.floor_no == 4 and (sim.escaped or sim.paid >= sim.toll) and run.age() + sim.years_now() < run.end_age: v -= 10.0
	if run.age() + sim.years_now() >= run.end_age and not sim.escaped: v += 20.0
	return v

## How a few practice runs make this floor look.
func looks_like(run: RunState) -> float:
	var sum := 0.0
	var g := run.ghosts()
	for i in men:
		var sim := g.run.practice(rng.randi())
		sim.dt = FloorSim.STRIDE
		sim.run_to_end()
		sum += worth(run, sim)
	return sum / men

## Its turn at the press. It gambles a note while it can spare the money, then keeps the rarest.
func draft(run: RunState) -> void:
	run.deal()
	for id in run.hand: saw.call(id)
	var tries := 0
	while tries < 3 and run.hand.size() > 1:
		var low := run.hand[0]
		for id in run.hand: if PowerUps.YOURS[id].rarity < PowerUps.YOURS[low].rarity: low = id
		if not run.can_reprint(low) or run.reprint_cost() > run.money * 0.12: break
		var made := run.reprint(low)
		if made.ok: saw.call(made.id)
		tries += 1
	take_best(run)

func take_best(run: RunState) -> void:
	if run.hand.is_empty(): return
	var hand := run.hand.filter(func(id): return id != "red_tape" or not run.layout.any(func(t): return t.kind == "clock" and too_long(Defs.strength("clock", t.grade), run.yours.get("red_tape", 0) + 1)))
	if hand.is_empty(): hand = run.hand
	var best: String = hand[rng.randi_range(0, hand.size() - 1)]
	for id in hand: if PowerUps.YOURS[id].rarity > PowerUps.YOURS[best].rarity: best = id
	run.take(best)
	lock_up(run)

func lock_up(run: RunState) -> void:
	while run.locks_left > 0:
		var doors := []
		for a in 9: for b in run.plan.ways(a): if run.plan.can_lock(Vector2i(a, b)): doors.append(Vector2i(a, b))
		if doors.is_empty(): return
		run.lock_door(_pick(doors))
