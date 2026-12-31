class_name PowerUps
extends RefCounted
## Every power-up for both sides. FloorSim reads how many copies each side holds.
## `max` is how many copies can stack. `needs` hides a power-up until they have another one,
## and `without` hides one that another has made pointless.

enum { COMMON, RARE, EPIC, LEGENDARY }
const RARITY := [
	{"name": "Common", "odds": 0.63},
	{"name": "Rare", "odds": 0.27},
	{"name": "Epic", "odds": 0.085},
	{"name": "Legendary", "odds": 0.015},
]

const YOURS := {
	"rate_hike": {"rarity": COMMON, "max": 5, "icon": "subscription", "name": "Rate Hike", "text": "Subscriptions drain 25% faster."},
	"late_fees": {"rarity": COMMON, "max": 5, "icon": "bill", "name": "Late Fees", "text": "Surprise Bills take 3 more coins."},
	"compound": {"rarity": COMMON, "max": 4, "icon": "loan", "name": "Compound Interest", "text": "Debt makes charges grow half again as fast."},
	"overtime": {"rarity": COMMON, "max": 3, "icon": "collector", "name": "Overtime", "text": "Debt Collectors follow for one more room."},
	"doors": {"rarity": COMMON, "max": 4, "icon": "door", "name": "Sticky Doors", "text": "Doors take 30% longer to open."},
	"toll": {"rarity": COMMON, "max": 5, "icon": "gate", "name": "Price Increase", "text": "Every gate wants 10 more coins."},
	"bulk": {"rarity": COMMON, "max": 4, "icon": "coin", "name": "Bulk Discount", "text": "Everything in your shop costs 12% less."},
	"skim": {"rarity": COMMON, "max": 4, "icon": "coin", "name": "Processing Fee", "text": "You earn 20% more from every coin you take."},

	"red_tape": {"rarity": RARE, "max": 2, "icon": "paperwork", "name": "Red Tape", "text": "Slowing effects slow them down twice as much."},
	"filing": {"rarity": RARE, "max": 2, "icon": "paperwork", "name": "Filing Fee", "text": "Paperwork also takes 1 coin a second."},
	"bundle": {"rarity": RARE, "max": 3, "icon": "bundle", "name": "Bundle Deal", "text": "A trap hits 20% harder for each other trap in its room."},
	"renew": {"rarity": RARE, "max": 2, "icon": "subscription", "name": "Auto-Renew", "text": "Subscriptions keep draining for 6 seconds after they leave."},
	"cross_sell": {"rarity": RARE, "max": 2, "icon": "bill", "name": "Cross-Sell", "text": "When a Surprise Bill lands, every other trap in the room takes 3 coins too."},
	"branch": {"rarity": RARE, "max": 1, "icon": "reach", "name": "Branch Offices", "without": "global", "text": "Your traps also reach every room next to theirs, more gently."},
	"service": {"rarity": RARE, "max": 3, "icon": "gate", "name": "Service Fee", "text": "After every attempt, you take 4 coins back out of the gate."},

	"lock": {"rarity": EPIC, "max": 3, "icon": "lock", "name": "Out of Order", "text": "Pick one door on every floor. It stays locked for good."},
	"monopoly": {"rarity": EPIC, "max": 2, "icon": "bundle", "name": "Monopoly", "text": "Each extra copy of a trap makes all its copies hit 10% harder."},
	"double_bill": {"rarity": EPIC, "max": 1, "icon": "bill", "name": "Double Billing", "text": "Surprise Bills slam twice in a row."},
	"cover": {"rarity": EPIC, "max": 2, "icon": "door", "name": "Cover Charge", "text": "Walking through any door costs them 5 coins."},
	"rock_bottom": {"rarity": EPIC, "max": 1, "icon": "coin", "name": "Rock Bottom", "text": "Once they're down to 20 coins, every charge is doubled."},

	"terms": {"rarity": LEGENDARY, "max": 1, "icon": "gate", "name": "Terms Have Changed", "text": "The first time they fill a floor's gate, it empties and asks for it all again."},
	"everything": {"rarity": LEGENDARY, "max": 1, "icon": "subscription", "name": "Everything's a Subscription", "text": "Every trap you own also drains them like a Subscription."},
	"global": {"rarity": LEGENDARY, "max": 1, "icon": "globe", "name": "Going Global", "text": "Every trap reaches every room, more gently than its own."},
	"time": {"rarity": LEGENDARY, "max": 1, "icon": "clock", "name": "Time Is Money", "text": "They lose a coin every second, wherever they are."},
}

const THEIRS := {
	"raise": {"rarity": COMMON, "max": 6, "icon": "coin", "name": "Raise", "text": "Starts with 10 more coins."},
	"shoes": {"rarity": COMMON, "max": 4, "icon": "shoe", "name": "Better Shoes", "text": "Moves 12% faster."},
	"crowbar": {"rarity": COMMON, "max": 4, "icon": "door", "name": "Crowbar", "text": "Opens doors 25% faster."},
	"haggle": {"rarity": COMMON, "max": 3, "icon": "bill", "name": "Haggling", "text": "Surprise Bills take 2 fewer coins."},
	"credit": {"rarity": COMMON, "max": 3, "icon": "loan", "name": "Good Credit", "text": "Debt builds up 30% slower."},
	"reflexes": {"rarity": COMMON, "max": 2, "icon": "dash", "name": "Reflexes", "text": "Dash is ready again 25% sooner."},

	"insurance": {"rarity": RARE, "max": 1, "icon": "insurance", "name": "Insurance", "text": "New move: covers small charges for a while."},
	"hustle": {"rarity": RARE, "max": 1, "icon": "hustle", "name": "Side Hustle", "text": "New move: stops to earn coins and clear Debt."},
	"strike": {"rarity": RARE, "max": 1, "icon": "strike", "name": "Strike", "text": "New move: shuts off one trap for 6 seconds."},
	"limit": {"rarity": RARE, "max": 2, "icon": "shield", "name": "Spending Limit", "text": "No trap can hit them more than 6 times in one room.", "again": "No trap can hit them more than 3 times in one room."},
	"smarts": {"rarity": RARE, "max": 1, "icon": "eye", "name": "Bargain Hunter", "text": "Always takes the door that looks cheaper."},
	"reader": {"rarity": RARE, "max": 1, "icon": "paperwork", "name": "Speed Reader", "text": "Slowing effects are half as strong on them."},
	"cash_back": {"rarity": RARE, "max": 2, "icon": "coin", "name": "Cash Back", "text": "Gets back 1 of every 6 coins you take."},
	"adrenaline": {"rarity": RARE, "max": 2, "icon": "dash", "name": "Adrenaline", "text": "Every Surprise Bill they dodge pays them 4 coins."},

	"fund": {"rarity": EPIC, "max": 2, "icon": "coin", "name": "Emergency Fund", "text": "Finds 15 coins the first time they go broke."},
	"walkout": {"rarity": EPIC, "max": 1, "icon": "strike", "name": "Walkout", "needs": "strike", "text": "Strike shuts off every trap in the room."},
	"autopay": {"rarity": EPIC, "max": 2, "icon": "gate", "name": "Autopay", "text": "After every attempt, 6 more coins go into the gate."},

	"master_key": {"rarity": LEGENDARY, "max": 1, "icon": "key", "name": "Master Key", "text": "Every door is already unlocked."},
	"loophole": {"rarity": LEGENDARY, "max": 1, "icon": "gate", "name": "Loophole", "text": "Every coin they put in a gate counts as two."},
}

static func info(id: String) -> Dictionary: return YOURS[id] if YOURS.has(id) else THEIRS[id]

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

## Three different power-ups. Rarity is rolled first, so a legendary stays rare however many exist.
static func deal(pool: Dictionary, owned: Dictionary, rng: RandomNumberGenerator, skip: Array = []) -> Array[String]:
	var out: Array[String] = []
	for i in 3:
		var want := roll(rng)
		# If nothing is left at that rarity, try the ones below it, then the ones above.
		for rarity in range(want, -1, -1) + range(want + 1, 4):
			var choices := []
			for id in pool:
				var d: Dictionary = pool[id]
				if d.rarity != rarity or out.has(id) or skip.has(id): continue
				if owned.get(id, 0) >= d.max: continue
				if d.has("needs") and not owned.has(d.needs): continue
				if d.has("without") and owned.has(d.without): continue
				choices.append(id)
			if choices.size() > 0:
				out.append(choices[rng.randi_range(0, choices.size() - 1)])
				break
	return out

## What the subject takes: the rarest, then whatever answers the tools you own most of.
static func their_choice(cards: Array[String], layout: Array, rng: RandomNumberGenerator) -> String:
	var count := {}
	for t in layout: count[t.kind] = count.get(t.kind, 0) + 1
	var answers := {"haggle": "bill", "adrenaline": "bill", "reflexes": "bill", "credit": "loan", "hustle": "loan",
		"reader": "paperwork", "limit": "subscription", "insurance": "subscription", "strike": "bill"}
	var best := ""
	var top := -1.0
	for id in cards:
		var score: float = THEIRS[id].rarity * 10.0 + rng.randf()
		if answers.has(id): score += count.get(answers[id], 0)
		if score > top:
			top = score
			best = id
	return best
