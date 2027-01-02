class_name Parcels
extends RefCounted
## What turns up in the building in a cardboard box. He has to stop, read the label, and buy it or leave it.
## The shop is called Alas, and it belongs to the Company, so whatever he spends is yours.
## There are never more than two in the building, new ones come before every try, and what's in them is gone when he goes home.
## `price` is what it costs on his first try. It goes up 10% a try, as everything does. `n` is the number on the label,
## and it's exactly what he gets. FloorSim does what each one does, and SubjectBrain decides whether he wants it.

const SHOP := "Alas"
const MOST := 2
const HOW_MANY := [0.1, 0.45, 0.45]        # how often there are none, one or two
const AT := 0.09                 # how far across the room the box stands, which is before any trap can have a go at him
const READS := 1.5               # seconds he stands there making up his mind. Nothing else moves
const FIRST_READ := 3.2          # and how long if nobody's ever seen one of those before, so there's time to read what it does
const CALLS := ["paperwork", "collector"]      # the traps that have to call him over
const WALKS_PAST := 0.9          # and how long it takes him to see he can't afford it
const KNOWS := 2.0               # what a trap costs him in the end, next to what it looks like from the door

const ALL := {
	"wrap": {"name": "Bubble Wrap", "price": 14, "text": "It takes the next %d coins for him."},
	"hat": {"name": "Bowler Hat", "price": 15, "text": "They take him for management. Every charge is half."},
	"heater": {"name": "Space Heater", "price": 21, "n": 20, "text": "It blows the fuse. Every trap is dead for %d seconds."},
	"cutout": {"name": "Cardboard Cut-Out", "price": 8, "text": "It's of him. Every trap in this room goes for it instead."},
	"pig": {"name": "Piggy Bank", "price": 6, "text": "Half his coins go in. Nothing can touch them till the paywall."},
	"knit": {"name": "Knitting Kit", "price": 8, "n": 2, "text": "He knits while he's kept waiting, and makes %d coins a second."},
	"cream": {"name": "Anti-Ageing Cream", "price": 27, "text": "He doesn't get a day older for the rest of this try."},
	"phones": {"name": "Headphones", "price": 7, "text": "He can't hear anybody call. No Paperwork, no Debt Collectors."},
	"invoice": {"name": "Invoice Book", "price": 10, "n": 2, "text": "Every time a trap charges him, the Company pays him %d coins."},
}

static func info(id: String) -> Dictionary: return ALL[id]
static func price(id: String, attempt: int) -> int: return roundi(ALL[id].price * pow(1.0 + Defs.RAISE, attempt - 1))

## The number on the label, or 0 if there isn't one. Bubble Wrap comes by the roll: the dearer the roll, the more there is on it.
static func number(id: String, attempt: int) -> int: return roundi(price(id, attempt) * 2.0) if id == "wrap" else ALL[id].get("n", 0)

## What it says on the label.
static func text(id: String, n: int) -> String: return ALL[id].text % n if ALL[id].text.contains("%d") else ALL[id].text

static func box(id: String, cell: int, attempt: int) -> Dictionary:
	return {"cell": cell, "id": id, "price": price(id, attempt), "n": number(id, attempt), "state": "waiting"}

## This try's boxes: different things, in different rooms he can get to, never the first room or the last, and nothing that came last time.
## `traps` is what you've got standing about. Headphones don't come unless there's something to hear, and the Cut-Out comes to a room with traps in it.
static func deliver(plan: FloorPlan, attempt: int, rng: RandomNumberGenerator, last: Array = [], how_many := -1, traps: Array = []) -> Array:
	var out := []
	if how_many < 0:
		var r := rng.randf()
		how_many = 0 if r < HOW_MANY[0] else (1 if r < HOW_MANY[0] + HOW_MANY[1] else 2)
	var odds := plan.room_odds([])
	var cells := range(1, 8).filter(func(c): return odds[c] > 0.0)
	var ids := ALL.keys().filter(func(id): return not last.has(id))
	if not traps.is_empty() and not traps.any(func(t): return t.kind in CALLS): ids.erase("phones")
	for i in mini(how_many, MOST):
		var id: String = ids.pop_at(rng.randi_range(0, ids.size() - 1))
		var where := cells
		if id == "cutout" and cells.any(func(c): return traps.any(func(t): return t.room == c)): where = cells.filter(func(c): return traps.any(func(t): return t.room == c))
		var cell: int = where[rng.randi_range(0, where.size() - 1)]
		cells.erase(cell)
		out.append(box(id, cell, attempt))
	return out

## Why he had it. Everything else he says about them is in SubjectBrain.shop().
const WHY := {"wrap": "He's got a lot to lose.", "hat": "He's always wanted to be asked in.", "heater": "It's freezing in here.", "cutout": "They've got his good side.",
	"pig": "His sister gave him one just like it.", "knit": "He's here all day anyway.", "cream": "He's seen his portrait.", "phones": "He's heard it all before.", "invoice": "He's kept a note of everything."}
const WHY_NOT := ["He thinks it's too dear.", "He put it back and had another look.", "He can get it cheaper in town.", "He'd only have to carry it."]

# --- What he makes of it -----------------------------------------------------

## How likely he is to walk through each room from where he's standing.
static func ahead(sim: FloorSim) -> Array:
	var odds := []
	for i in sim.plan.exits.size(): odds.append(0.0)
	odds[sim.cell] = 1.0
	for cell in range(sim.cell, odds.size()):
		if odds[cell] <= 0.0: continue
		var each := sim.plan.exit_odds(sim.tools, cell, sim.sense())
		var out := sim.plan.ways(cell)
		for i in out.size(): odds[out[i]] += odds[cell] * each[i]
	return odds

## Roughly what the traps ahead will take off him, counting only the kinds `which` says yes to.
static func threat(sim: FloorSim, odds: Array, which: Callable) -> float:
	var sum := 0.0
	for tool in sim.tools: if which.call(tool): sum += FloorPlan.LOOKS[tool.kind] * minf(4.0, tool.strength) * odds[tool.room]
	return sum * KNOWS

## What it looks like it's worth to him from here, in coins. He's walked this way before, so he's got a fair idea.
static func worth(sim: FloorSim, id: String, n: int, cost: int) -> float:
	var odds := ahead(sim)
	var all := minf(threat(sim, odds, func(_q): return true), sim.coins)
	var left: int = sim.coins - cost
	match id:
		"wrap": return minf(n, all)
		"hat": return all * 0.5
		"heater": return minf(all, threat(sim, odds, func(q): return q.room == sim.cell) + 0.5 * threat(sim, odds, func(q): return sim.plan.ways(sim.cell).has(q.room)))
		"cutout": return minf(all, threat(sim, odds, func(q): return q.room == sim.cell))
		"pig": return maxf(0.0, left / 2.0 - maxf(0.0, left - all))
		"knit":
			var waits: float = 1.6 * (Defs.ROOMS - sim.room)
			for tool in sim.tools: if tool.kind in ["paperwork", "clock"]: waits += odds[tool.room] * 6.0 * tool.strength
			return waits * n * 0.8
		"cream": return cost * (0.85 + (sim.age - Defs.START_AGE) * 0.012)      # the older he gets, the better it looks
		"phones": return minf(all, threat(sim, odds, func(q): return q.kind in CALLS))
		"invoice": return minf(all, threat(sim, odds, func(q): return q.kind in ["subscription", "collector"])) + 2.0 * (Defs.ROOMS - sim.room)
	return 0.0
