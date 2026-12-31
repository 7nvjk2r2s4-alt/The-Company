class_name PowerUps
extends RefCounted
## Every power-up for both sides. FloorSim reads how many copies each side holds.
## `max` is how many copies can stack. `needs` hides a power-up until they have another one,
## and `without` hides one that another has made pointless. A merger is `of` two others, and can only
## be dealt when you hold both. `with` is what a note merges into.

enum { COMMON, RARE, EPIC, LEGENDARY, MERGER }
const RARITY := [
	{"name": "Common", "odds": 0.754},
	{"name": "Rare", "odds": 0.19},
	{"name": "Epic", "odds": 0.048},
	{"name": "Legendary", "odds": 0.008},
	{"name": "Merger", "odds": 0.0},
]

const YOURS := {
	"sticky": {"rarity": COMMON, "max": 3, "icon": "door", "name": "Sticky Handles", "text": "He leaves 2 coins on every door handle."},
	"compound": {"rarity": COMMON, "max": 2, "icon": "loan", "name": "Compound Interest", "text": "His Debt grows by a quarter at every door."},
	"toll": {"rarity": COMMON, "max": 4, "icon": "gate", "name": "Price Increase", "text": "Every gate wants 15 more coins."},
	"service": {"rarity": COMMON, "max": 3, "icon": "gate", "name": "Service Fee", "text": "After every attempt, you take 5 coins back out of the gate."},
	"rounding": {"rarity": COMMON, "max": 2, "icon": "clock", "name": "Rounding Up", "text": "On a Bait, falling short by 5 coins or less costs him 3 more years."},
	"parking": {"rarity": COMMON, "max": 3, "icon": "coin", "name": "Parking Fine", "text": "It costs him 8 coins to walk in."},
	"wet_floor": {"rarity": COMMON, "max": 3, "icon": "paperwork", "name": "Wet Floor", "text": "He walks slowly for 4 seconds after every door.", "again": "And for another 4 seconds."},
	"cover": {"rarity": COMMON, "max": 2, "icon": "door", "name": "Cover Charge", "text": "Every trap that can reach him takes 1 coin as he walks into a room."},
	"loyalty": {"rarity": COMMON, "max": 2, "icon": "coin", "name": "Loyalty Card", "text": "Every tenth charge takes double.", "again": "Every fifth charge takes double."},
	"survey": {"rarity": COMMON, "max": 2, "icon": "clock", "name": "Exit Survey", "text": "He fills in a survey on his way into the last room. It takes 6 seconds.", "again": "It has a second page. Another 6 seconds."},
	"discount": {"rarity": COMMON, "max": 2, "icon": "coin", "name": "Staff Discount", "text": "Each trap you own puts the price up by 2 coins less.", "again": "And 2 less again."},

	"bundle": {"rarity": RARE, "max": 3, "icon": "bundle", "name": "Bundle Deal", "text": "A trap hits a fifth harder for every other trap that can reach him."},
	"renew": {"rarity": RARE, "max": 2, "icon": "subscription", "name": "Auto-Renew", "text": "Subscriptions keep draining him for 6 seconds after he leaves."},
	"cross_sell": {"rarity": RARE, "max": 2, "icon": "bill", "name": "Cross-Sell", "text": "When a Surprise Bill lands, every other trap in the room takes 3 coins too."},
	"branch": {"rarity": RARE, "max": 3, "icon": "reach", "name": "Branch Offices", "text": "Your traps also reach the rooms next door, at a quarter of their strength. Rent is 2 coins a trap, every attempt.", "again": "Your traps are another quarter stronger next door. The rent goes up by 2 coins a trap."},
	"sunk": {"rarity": RARE, "max": 3, "icon": "clock", "name": "Sunk Cost", "text": "Every Hold you get right puts another year in his packet."},
	"red_tape": {"rarity": RARE, "max": 3, "icon": "paperwork", "name": "Red Tape", "text": "Anything that slows him down slows him down twice as much.", "again": "And twice as much again."},
	"goodwill": {"rarity": RARE, "max": 2, "icon": "coin", "name": "Goodwill Gesture", "text": "On a Bait, your traps leave him his last 8 coins.", "again": "And another 8."},

	"lock": {"rarity": EPIC, "max": 3, "icon": "lock", "name": "Out of Order", "text": "Pick one door on every floor. It stays locked for good."},
	"double_bill": {"rarity": EPIC, "max": 1, "icon": "bill", "name": "Double Billing", "text": "Surprise Bills slam twice in a row."},
	"rock_bottom": {"rarity": EPIC, "max": 1, "icon": "coin", "name": "Rock Bottom", "text": "Once he's down to 20 coins, every charge is doubled."},
	"postage": {"rarity": EPIC, "max": 1, "icon": "gate", "name": "Postage Due", "text": "On a Bait, every coin he pays the gate is paid to you as well."},
	"admin": {"rarity": EPIC, "max": 1, "icon": "coin", "name": "Administration", "text": "Half of every whip-round goes on running the whip-round. You run it."},
	"deferred": {"rarity": EPIC, "max": 1, "icon": "clock", "name": "Deferred Payment", "text": "When a Bait works, half of the years stay in his packet."},

	"terms": {"rarity": LEGENDARY, "max": 1, "icon": "gate", "name": "Terms Have Changed", "text": "The first time a floor's gate is full, it empties and asks for it all again."},
	"everything": {"rarity": LEGENDARY, "max": 1, "icon": "subscription", "name": "Everything's a Subscription", "text": "Every trap you own also drains him like a Subscription."},
	"global": {"rarity": LEGENDARY, "max": 1, "icon": "globe", "name": "Going Global", "text": "Every trap reaches every room.", "small": "At a third of its strength outside its own."},
	"queue": {"rarity": LEGENDARY, "max": 1, "icon": "door", "name": "Back of the Queue", "text": "The first time he gets to the last room, it's the first room again."},
	"time": {"rarity": LEGENDARY, "max": 1, "icon": "clock", "name": "Time Is Money", "text": "He loses a coin every second, wherever he is."},

	"franchise": {"rarity": MERGER, "max": 1, "icon": "reach", "of": ["branch", "bundle"], "name": "Franchise", "text": "Your traps are just as strong in the rooms next door."},
	"important": {"rarity": MERGER, "max": 1, "icon": "clock", "of": ["red_tape", "sunk"], "name": "Your Call Is Important", "text": "On a Hold, every 10 seconds you keep him waiting puts another year in his packet."},
	"consolidation": {"rarity": MERGER, "max": 1, "icon": "loan", "of": ["compound", "cross_sell"], "name": "Debt Consolidation", "text": "When a Surprise Bill lands, it collects his Debt as well. He still owes it."},
	"shrinkflation": {"rarity": MERGER, "max": 1, "icon": "gate", "of": ["toll", "service"], "name": "Shrinkflation", "text": "After every whip-round, the gate gets 15 coins bigger."},
}

## What the very first press never deals, because nobody has seen a Bait, a whip-round or a packet yet.
const NOT_FIRST := ["rounding", "service", "sunk", "goodwill", "postage", "admin", "deferred"]

## His are things people gave him or taught him. `from` is who.
const THEIRS := {
	"raise": {"rarity": COMMON, "max": 6, "icon": "coin", "name": "Birthday Money", "from": "From his sister", "text": "He starts with 10 more coins."},
	"shoes": {"rarity": COMMON, "max": 4, "icon": "shoe", "name": "Comfortable Shoes", "from": "From Bea, who cleans floor 2", "text": "He walks faster."},
	"crowbar": {"rarity": COMMON, "max": 4, "icon": "door", "name": "Borrowed Crowbar", "from": "On loan from a plumber", "text": "He opens doors faster."},
	"credit": {"rarity": COMMON, "max": 3, "icon": "loan", "name": "Evening Class", "from": "Tuesdays, seven till nine", "text": "He reads the contract. Debt builds up slower."},
	"reflexes": {"rarity": COMMON, "max": 1, "icon": "dash", "name": "Quick Feet", "from": "From running for the 14 bus", "text": "He can Dash again sooner."},

	"insurance": {"rarity": RARE, "max": 1, "icon": "insurance", "name": "Insurance", "from": "From a leaflet", "text": "New move: covers small charges for a while."},
	"hustle": {"rarity": RARE, "max": 1, "icon": "hustle", "name": "Side Hustle", "from": "From a man in the lift", "text": "New move: stops to earn coins and clear Debt."},
	"strike": {"rarity": RARE, "max": 1, "icon": "strike", "name": "Strike", "from": "From the night shift", "text": "New move: shuts off one trap for 6 seconds."},
	"limit": {"rarity": RARE, "max": 2, "icon": "shield", "name": "Learned to Say No", "from": "From his mum", "text": "No trap can hit him more than 6 times in one room.", "again": "No trap can hit him more than 3 times in one room."},
	"smarts": {"rarity": RARE, "max": 1, "icon": "eye", "name": "Bargain Hunter", "from": "From years of buying lunch", "text": "He always takes the door that looks cheaper."},
	"cards": {"rarity": RARE, "max": 1, "icon": "coin", "name": "Book of Scratch Cards", "from": "From his sister, for his birthday", "text": "He always has one left when he's down to his last coin."},
	"cash_back": {"rarity": RARE, "max": 2, "icon": "coin", "name": "Kept the Receipts", "from": "From a biscuit tin", "text": "He gets back 1 of every 6 coins you take."},

	"fund": {"rarity": EPIC, "max": 2, "icon": "coin", "name": "Money in a Sock", "from": "From himself, years ago", "text": "He finds 15 coins the first time he goes broke."},
	"walkout": {"rarity": EPIC, "max": 1, "icon": "strike", "name": "Walkout", "needs": "strike", "from": "From the whole night shift", "text": "His Strike shuts off every trap in the room."},
	"autopay": {"rarity": EPIC, "max": 2, "icon": "gate", "name": "Standing Order", "from": "From the bank, by mistake", "text": "After every attempt, 6 more coins go into the gate."},

	"master_key": {"rarity": LEGENDARY, "max": 1, "icon": "key", "name": "Spare Keys", "from": "From Olu, the caretaker", "text": "Every door is already unlocked."},
	"loophole": {"rarity": LEGENDARY, "max": 1, "icon": "gate", "name": "A Friend in Accounts", "from": "She owed him one", "text": "Every coin he puts in a gate counts as two."},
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

## The words for the next copy of a power-up.
static func words(id: String, owned: int) -> String:
	var d := info(id)
	return d.again if owned > 0 and d.has("again") else d.text

static func roll(rng: RandomNumberGenerator) -> int:
	var r := rng.randf()
	for i in range(LEGENDARY, COMMON, -1):
		if r < RARITY[i].odds: return i
		r -= RARITY[i].odds
	return COMMON

## Three different power-ups, none more ordinary than `least` while better ones are left.
## Rarity is rolled first, so a legendary stays rare however many exist.
static func deal(pool: Dictionary, owned: Dictionary, rng: RandomNumberGenerator, skip: Array = [], least := COMMON) -> Array[String]:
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

## What the subject takes: the rarest, then whatever answers the tools you own most of.
static func their_choice(cards: Array[String], layout: Array, rng: RandomNumberGenerator) -> String:
	var count := {}
	for t in layout: count[t.kind] = count.get(t.kind, 0) + 1
	var answers := {"reflexes": "bill", "credit": "loan", "hustle": "loan", "limit": "subscription", "insurance": "subscription", "strike": "bill"}
	var best := ""
	var top := -1.0
	for id in cards:
		var score: float = THEIRS[id].rarity * 10.0 + rng.randf()
		if answers.has(id): score += count.get(answers[id], 0)
		if score > top:
			top = score
			best = id
	return best
