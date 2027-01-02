class_name PowerUps
extends RefCounted
## Every power-up for both sides. FloorSim reads how many copies each side holds.
## `max` is how many copies can stack, and `n` is what goes in the text for each of them. `needs` hides a power-up until they have another one,
## `needs_trap` hides one that would do nothing with the traps you have, and `without` hides one that another has made pointless. A merger is `of` two others, and can only
## be dealt when you hold both. `on_him` marks the ones that change him and not your traps. `with` is what a note merges into.

enum { COMMON, RARE, EPIC, LEGENDARY, MERGER }
const RARITY := [
	{"name": "Common", "odds": 0.754},
	{"name": "Rare", "odds": 0.19},
	{"name": "Epic", "odds": 0.048},
	{"name": "Legendary", "odds": 0.008},
	{"name": "Merger", "odds": 0.0},
]

const YOURS := {
	"sticky": {"rarity": COMMON, "max": 3, "name": "Sticky Handles", "text": "He leaves %d coins on every door handle.", "n": [2, 4, 6]},
	"compound": {"rarity": COMMON, "max": 2, "name": "Compound Interest", "needs_trap": "loan", "text": "What a Loan Offer adds grows by %s at every door.", "n": ["a quarter", "half"]},
	"toll": {"rarity": COMMON, "max": 4, "name": "Price Increase", "text": "Every paywall wants %d more coins.", "n": [20, 40, 60, 80]},
	"service": {"rarity": COMMON, "max": 3, "name": "Service Fee", "text": "After every attempt, you take %d coins back out of the paywall.", "n": [8, 16, 24]},
	"rounding": {"rarity": COMMON, "max": 2, "name": "Rounding Up", "text": "When he goes home, the year he's in the middle of counts as %s.", "n": ["a whole one", "two"]},
	"parking": {"rarity": COMMON, "max": 3, "name": "Parking Fine", "text": "There's a ticket on his van. It costs him %d coins on his way in.", "n": [8, 16, 24]},
	"wet_floor": {"rarity": COMMON, "max": 3, "name": "Wet Floor", "text": "He walks slowly for %d seconds after every door.", "n": [4, 8, 12]},
	"cover": {"rarity": COMMON, "max": 2, "name": "Cover Charge", "text": "Every trap that can reach him takes %s as he walks into a room.", "n": ["2 coins", "4 coins"]},
	"loyalty": {"rarity": COMMON, "max": 2, "name": "Loyalty Card", "text": "Every %s charge takes double.", "n": ["tenth", "fifth"]},
	"survey": {"rarity": COMMON, "max": 2, "name": "Exit Survey", "text": "He fills in a survey on his way into the last room. It takes %d seconds.", "n": [6, 12]},
	"discount": {"rarity": COMMON, "max": 2, "name": "Staff Discount", "text": "Every trap costs you %s less.", "n": ["10%", "20%"]},
	"rent_rise": {"rarity": COMMON, "max": 3, "on_him": true, "name": "Rent Increase", "text": "His rent goes up, so he walks in with %d coins less, every try.", "n": [8, 16, 24]},
	"doomscroll": {"rarity": COMMON, "max": 3, "on_him": true, "name": "Doomscrolling", "text": "He can't put his phone down. He walks %s slower.", "n": ["15%", "30%", "45%"]},

	"bundle": {"rarity": RARE, "max": 3, "name": "Bundle Deal", "text": "A trap hits %s harder for every other trap that can reach him.", "n": ["a fifth", "two fifths", "three fifths"]},
	"renew": {"rarity": RARE, "needs_trap": "subscription", "max": 2, "name": "Auto-Renew", "text": "Subscriptions keep draining him for %d seconds after he leaves.", "n": [6, 12]},
	"cross_sell": {"rarity": RARE, "needs_trap": "bill", "max": 2, "name": "Cross-Sell", "text": "When a Surprise Bill lands, every other trap in the room takes %d coins too.", "n": [3, 6]},
	"branch": {"rarity": RARE, "max": 3, "name": "Branch Offices", "text": "Your traps also reach the rooms next door, at %s of their strength. Rent is %d coins a trap, every attempt.", "n": [["a fifth", 6], ["two fifths", 12], ["three fifths", 18]]},
	"sunk": {"rarity": RARE, "max": 3, "name": "Sunk Cost", "text": "If he pays the paywall and still doesn't get through, it costs him %s.", "n": ["another year", "another 2 years", "another 3 years"]},
	"red_tape": {"rarity": RARE, "max": 3, "name": "Red Tape", "text": "Anything that slows him down slows him down %s as much. Paperwork takes %s as long.", "n": [["twice", "twice"], ["four times", "four times"], ["eight times", "eight times"]]},
	"goodwill": {"rarity": RARE, "max": 2, "name": "Goodwill Gesture", "text": "Your traps leave him his last %d coins, so he walks all the way to the paywall.", "n": [8, 16]},
	"inflation": {"rarity": RARE, "max": 2, "on_him": true, "name": "Inflation", "text": "It takes %s of his income, every try.", "n": ["30%", "half"]},
	"wage_freeze": {"rarity": RARE, "max": 3, "on_him": true, "name": "Wage Freeze", "text": "He misses his next 3 raises."},

	"lock": {"rarity": EPIC, "max": 3, "name": "Out of Order", "text": "Pick %s on every floor, and lock it for good.", "n": ["a door", "another door", "one more door"]},
	"double_bill": {"rarity": EPIC, "needs_trap": "bill", "max": 1, "name": "Double Billing", "text": "Surprise Bills slam twice in a row."},
	"rock_bottom": {"rarity": EPIC, "max": 1, "name": "Rock Bottom", "text": "Once he's down to 40 coins, every charge is doubled."},
	"postage": {"rarity": EPIC, "max": 1, "name": "Commission", "text": "For every coin he pays the paywall, you get one too."},
	"deferred": {"rarity": EPIC, "needs_trap": "loan", "max": 1, "name": "Sleepless Nights", "text": "Once he's in Debt he can't sleep, and ages twice as fast."},

	"inheritance": {"rarity": EPIC, "max": 2, "on_him": true, "name": "Inheritance Tax", "text": "His family wealth drops a step, for good."},
	"burnout": {"rarity": EPIC, "max": 2, "on_him": true, "name": "Burnout", "text": "His ambition drops a step, for good."},

	"terms": {"rarity": LEGENDARY, "max": 1, "name": "Terms Have Changed", "text": "The first time a floor's paywall is full, it empties and asks for it all again."},
	"everything": {"rarity": LEGENDARY, "max": 1, "name": "Everything's a Subscription", "text": "Every trap you own also drains him like a Subscription."},
	"global": {"rarity": LEGENDARY, "max": 1, "name": "Going Global", "text": "Every trap reaches every room.", "small": "At half strength outside its own."},
	"queue": {"rarity": LEGENDARY, "max": 1, "name": "Back of the Queue", "text": "The first time he gets to the last room, it's the first room again."},
	"time": {"rarity": LEGENDARY, "max": 1, "name": "Time Is Money", "text": "He loses a coin every second, wherever he is."},

	"franchise": {"rarity": MERGER, "max": 1, "of": ["branch", "bundle"], "name": "Franchise", "text": "Your traps are just as strong in the rooms next door."},
	"important": {"rarity": MERGER, "max": 1, "of": ["red_tape", "sunk"], "name": "Your Call Is Important", "text": "Once he's been here 30 seconds, he ages twice as fast."},
	"consolidation": {"rarity": MERGER, "max": 1, "of": ["compound", "cross_sell"], "name": "Debt Consolidation", "text": "Whatever a Loan Offer adds to a charge, it adds twice to a Surprise Bill."},
	"shrinkflation": {"rarity": MERGER, "max": 1, "of": ["toll", "service"], "name": "Dynamic Pricing", "text": "Every time he doesn't get through, the paywall goes up by 15 coins."},
}

## What the very first press never deals, because he may not have been as far as the paywall yet.
const NOT_FIRST := ["rounding", "service", "sunk", "goodwill", "postage"]

## His are things people gave him or taught him. `from` is who.
const THEIRS := {
	"raise": {"rarity": COMMON, "max": 6, "name": "Birthday Money", "from": "From his sister", "text": "He starts with %d more coins.", "n": [10, 20, 30, 40, 50, 60]},
	"shoes": {"rarity": COMMON, "max": 2, "name": "Comfortable Shoes", "from": "From the market, nearly his size", "text": "He walks %s faster. A Speed Camera fines him %s more.", "n": [["a third", "a third"], ["two thirds", "two thirds"]]},
	"bea": {"rarity": COMMON, "max": 1, "name": "A Word from Bea", "from": "She cleans floor 2", "text": "He keeps out of rooms with the trap that took most off him last time."},
	"credit": {"rarity": COMMON, "max": 2, "name": "Evening Class", "from": "Tuesdays, seven till nine", "text": "He reads the contract now. Subscriptions take %s as much, and Loan Offers add up %s as fast.", "n": [["half", "half"], ["a quarter", "a quarter"]]},
	"reflexes": {"rarity": COMMON, "max": 1, "name": "Quick Feet", "from": "From running for the 14 bus", "text": "He can Dash twice as often, so he dodges more Surprise Bills."},

	"insurance": {"rarity": RARE, "max": 1, "name": "Insurance", "from": "From a leaflet", "text": "It pays the first Surprise Bill that hits him in every room."},
	"hustle": {"rarity": RARE, "max": 1, "name": "Side Hustle", "from": "From a man in the lift", "text": "New move: he stops to earn some coins and pay off some Debt."},
	"strike": {"rarity": RARE, "max": 1, "name": "Strike", "from": "From the night shift", "text": "New move: he shuts off one trap for 6 seconds."},
	"limit": {"rarity": RARE, "max": 2, "name": "Learned to Say No", "from": "From his mum", "text": "No trap can charge him more than %d times in one room.", "n": [6, 3]},
	"smarts": {"rarity": RARE, "max": 1, "name": "Bargain Hunter", "from": "From years of buying lunch", "text": "He always takes the door that looks cheaper."},
	"cards": {"rarity": RARE, "max": 1, "name": "Book of Scratch Cards", "from": "From his sister, for his birthday", "text": "He always has one left when he's down to his last coin."},
	"cash_back": {"rarity": RARE, "max": 2, "name": "Kept the Receipts", "from": "From a biscuit tin", "text": "He gets back %d of every 6 coins you take.", "n": [1, 2]},

	"fund": {"rarity": EPIC, "max": 2, "name": "Money in a Sock", "from": "From himself, years ago", "text": "He finds 15 coins the first %s he goes broke.", "n": ["time", "two times"]},
	"walkout": {"rarity": EPIC, "max": 1, "name": "Walkout", "needs": "strike", "from": "From the whole night shift", "text": "When he goes on Strike, so does every trap in the room."},

	"master_key": {"rarity": LEGENDARY, "max": 1, "name": "Spare Keys", "from": "From Olu, the caretaker", "text": "Every door is already unlocked.", "why": "He's never had the key to anything."},
	"loophole": {"rarity": LEGENDARY, "max": 1, "name": "A Friend in Accounts", "from": "She owed him one", "text": "Every coin he puts in a paywall counts as two.", "why": "Nobody's ever put in a word for him before."},
}

static func info(id: String) -> Dictionary: return YOURS[id] if YOURS.has(id) else THEIRS[id]

## What a note merges into, or "".
static func merges(id: String) -> String:
	for m in YOURS: if YOURS[m].has("of") and YOURS[m].of.has(id): return m
	return ""

## The note it merges with, or "".
static func other_half(id: String) -> String:
	var m := merges(id)
	return "" if m == "" else (YOURS[m].of[1] if YOURS[m].of[0] == id else YOURS[m].of[0])

## Mergers you hold both halves of and haven't had yet.
static func mergers(owned: Dictionary) -> Array:
	return YOURS.keys().filter(func(id): return YOURS[id].has("of") and not owned.has(id) and YOURS[id].of.all(func(half): return owned.has(half)))

## The words for the next copy of a power-up. They always give the new total, never the difference.
static func words(id: String, owned: int) -> String:
	var d := info(id)
	return d.text % d.n[mini(owned, d.max - 1)] if d.has("n") else d.text

static func roll(rng: RandomNumberGenerator) -> int:
	var r := rng.randf()
	for i in range(LEGENDARY, COMMON, -1):
		if r < RARITY[i].odds: return i
		r -= RARITY[i].odds
	return COMMON

## Three different power-ups, none more ordinary than `least` while better ones are left.
## Rarity is rolled first, so a legendary stays rare however many exist.
## `traps` is the kinds you own, or null to leave that out of it.
static func deal(pool: Dictionary, owned: Dictionary, rng: RandomNumberGenerator, skip: Array = [], least := COMMON, traps: Variant = null) -> Array[String]:
	if traps != null: skip = skip + pool.keys().filter(func(id): return pool[id].has("needs_trap") and not traps.has(pool[id].needs_trap))
	var out: Array[String] = []
	for i in 3:
		var want := maxi(roll(rng), least)
		# If nothing is left at that rarity, try the ones below it, then the ones above.
		for rarity in range(want, 4) + range(want - 1, -1, -1) if least > COMMON else range(want, -1, -1) + range(want + 1, 4):
			var choices := at_rarity(pool, owned, rarity, out + skip)
			if choices.size() > 0:
				out.append(choices[rng.randi_range(0, choices.size() - 1)])
				break
	return out

## Everything of one rarity that could still be dealt.
static func at_rarity(pool: Dictionary, owned: Dictionary, rarity: int, skip: Array) -> Array:
	return pool.keys().filter(func(id):
		var d: Dictionary = pool[id]
		if d.rarity != rarity or skip.has(id) or owned.get(id, 0) >= d.max: return false
		if d.has("needs") and not owned.has(d.needs): return false
		return not (d.has("without") and owned.has(d.without)))

## Which of your traps each of these gets him past, and how.
const ANSWERS := {"reflexes": "bill", "credit": "subscription", "hustle": "loan", "limit": "subscription", "insurance": "bill"}
const HOW := {"reflexes": "He can dodge more of your %s.", "credit": "He pays less for your %s.", "hustle": "He can pay off some of what your %s cost him.",
	"limit": "He can cancel your %s.", "insurance": "It pays for your %s."}

## Why he took it, in words: the same reasons, in the same order, that their_choice() has.
static func why(cards: Array, pick: String, layout: Array) -> String:
	var others := cards.filter(func(id): return id != pick)
	if others.is_empty(): return ""
	if THEIRS[pick].has("why"): return THEIRS[pick].why
	if others.all(func(id): return THEIRS[id].rarity < THEIRS[pick].rarity): return "It's the rarest of the three."
	var kind: String = ANSWERS.get(pick, "")
	var yours := layout.filter(func(t): return t.kind == kind).size()
	if yours > 0: return HOW[pick] % (Defs.TOOLS[kind].name + ("s" if yours > 1 else ""))
	return "He liked the look of it."

## What the subject takes: the rarest, then whatever answers the tools you own most of.
static func their_choice(cards: Array[String], layout: Array, rng: RandomNumberGenerator, sore := "") -> String:
	var count := {}
	for t in layout: count[t.kind] = count.get(t.kind, 0) + 1
	var best := ""
	var top := -1.0
	for id in cards:
		var score: float = THEIRS[id].rarity * 10.0 + rng.randf()
		if ANSWERS.has(id): score += count.get(ANSWERS[id], 0) + 3.0 * float(ANSWERS[id] == sore)
		if id == "bea" and sore != "": score += 1.5
		if score > top:
			top = score
			best = id
	return best
