class_name Story
extends RefCounted
## Every word that isn't a card or a trap: his post, what he says, what the report says,
## the two endings, and the labels on the screen.

const NAME := "Lyle"
const NO_NAME := "The Courier"

# --- His post ---------------------------------------------------------------
## `age` is how old he was when it was written. He may be a good deal older by the time he gets it.
## They turn up in no particular order and years apart, so each one has to make sense by itself: who is
## writing, what has happened, and how long he's been gone.
## `outside` is what's written on the envelope.
const LETTERS := [
	{"id": "parcel", "outside": "For my brother. He's in there with a parcel. Dot", "from": "Dot", "age": 22, "date": "3 March", "lines": ["Lyle, it's your sister. You went out to deliver one parcel on Monday and you're still not back.", "Did they keep you waiting for a signature?", "I've borrowed your bike till you're home."]},
	{"id": "van", "outside": "For your courier. It's about his van. R.", "from": "Raymond", "age": 23, "date": "19 June", "lines": ["It's Raymond, from the depot. You still have the keys to your van.", "It's been parked outside that building for a year and it's blocking mine.", "Get the parcel signed for and come back, will you?"]},
	{"id": "sixty", "outside": "It's about our mum's birthday, so please pass it on. Dot", "from": "Dot", "age": 26, "date": "2 October", "lines": ["Lyle, Mum is sixty next week and we're having everyone round.", "I told her you'd be there to do the potatoes. Nobody does them like you.", "Four years is a long time to wait for a signature. Can't you just leave the parcel and come home?"]},
	{"id": "byhand", "outside": "For your courier. It's about the signature. R.", "from": "Raymond", "age": 28, "date": "11 January", "lines": ["We sold your van, so don't worry about the keys.", "I asked if you could leave the parcel at the front desk. The customer said no.", "It has to be signed for on the top floor, by hand, or it doesn't count as delivered. Sorry, Lyle. Rules are rules."]},
	{"id": "room", "outside": "My new address is inside. Dot", "from": "Dot", "age": 30, "date": "27 April", "lines": ["Lyle, I've moved. I've got a flat over a bakery and the whole place smells of bread.", "There's a spare room and I've put your things in it.", "It's yours, whenever they let you go."]},
	{"id": "uncle", "outside": "Baby photo inside. Please don't bend. Dot", "from": "Dot", "age": 34, "date": "8 June", "lines": ["Lyle, you're an uncle! She's called June and she's very loud.", "I've told her all about you. I said you're at work and you'll be back soon.", "You can teach her to ride your bike."]},
	{"id": "rang", "outside": "For your courier. The customer's been asking. R.", "from": "Raymond", "age": 37, "date": "30 August", "lines": ["Funny thing. The customer rang to ask about you. Not the parcel. You.", "They wanted to know how you're looking these days, and whether you look tired.", "I said I hadn't seen you for fifteen years. They said that was fine, and there's no hurry."]},
	{"id": "picture", "outside": "There's a child's drawing in here. Please don't bend. Dot", "from": "Dot", "age": 40, "date": "14 May", "lines": ["June is six now. She rode your bike the whole length of the canal and only fell in at the end.", "She's drawn you a picture. She always draws you holding the parcel.", "Lyle, she's never met you, and you're in every one."]},
	{"id": "visit", "outside": "I'll try again next year. Dot", "from": "Dot", "age": 44, "date": "6 February", "lines": ["Lyle, I came to the building today to fetch you.", "The man at the door was very polite. He said you were nearly finished and I should try again next year.", "That's what he said last year."]},
	{"id": "award", "outside": "Good news for your courier. R.", "from": "Raymond", "age": 47, "date": "1 December", "lines": ["You've won Courier of the Year, Lyle. Twenty-five years on one delivery. Nobody's ever come close.", "There was a dinner. We put your photo on a chair.", "The customer paid for it all. They sent flowers."]},
	{"id": "mum", "outside": "It's from home. No rush. Dot", "from": "Dot", "age": 51, "date": "22 March", "lines": ["Lyle, Mum forgets things now. She asked where you were and I said you were at work.", "She said, \"Good lad.\" She was ever so proud.", "I didn't tell her you've been at work for twenty-nine years."]},
	{"id": "paint", "outside": "Sorry about the paint on this. It's dry now. Dot", "from": "Dot", "age": 55, "date": "9 September", "lines": ["June's grown up, Lyle. She got a job in the next town and she rides there on your bike.", "I've painted your room yellow. I hope you still like yellow.", "If you don't, you'll have to come home and tell me."]},
	{"id": "sender", "outside": "For your courier. He ought to read this one. R.", "from": "Raymond", "age": 58, "date": "31 July", "lines": ["I retire today. There's cake. I've left your locker just as it was, with your mug in it.", "Before I handed my keys in, I looked up who sent that parcel.", "Lyle, it came from the same building you're delivering it to."]},
	{"id": "nose", "outside": "Newspaper cutting inside. Dot", "from": "Dot", "age": 61, "date": "17 November", "lines": ["Lyle, they're putting a new man on the banknotes. It was in the paper.", "There's a drawing of him. He's got your nose, your ears, everything.", "I cut it out. It's on the fridge."]},
	{"id": "latch", "outside": "If he's left, could somebody please tell me? Dot", "from": "Dot", "age": 65, "date": "3 March", "lines": ["Lyle, June's bought herself a car, so you can have your bike back.", "I've oiled the chain and hung it in the hall. It's the first thing you'll see when you come in.", "I leave the door on the latch. I always have."]},
]

## Who they are to him, for anybody who has only just picked one up.
const WRITERS := {"Dot": "From Dot, his sister.", "Raymond": "From Raymond, at the depot.", "Lyle": "From Lyle, to you."}

## Letters for you, once enough of his have got through. They come with his, and only once each.
const FOR_YOU := [
	{"id": "favour", "after": 3, "from": "Lyle", "lines": ["To whoever puts the traps out.", "Somebody has been letting my letters through. I think it's you.", "Thank you. Nobody else here has ever done me a favour."]},
	{"id": "sandwich", "after": 7, "from": "Lyle", "lines": ["To whoever puts the traps out.", "I asked Bea, who cleans here, what you're like. She says nobody's ever seen you. You don't go home either, do you?", "I've left you half my sandwich by the paywall."]},
	{"id": "money", "after": 12, "from": "Lyle", "lines": ["To whoever puts the traps out.", "I found a room full of pictures of me. There's one for every year I've been here. They're going to put me on the money, aren't they? That's why they need me old.", "The last man had a parcel too. Did you keep him here as well?"]},
]
static func for_you() -> Dictionary:
	for l in FOR_YOU: if Records.letters.size() >= l.after and not Records.mine.has(l.id): return l
	return {}

static func letter(id: String) -> Dictionary:
	for l in LETTERS: if l.id == id: return l
	return {}

## The newest letter he hasn't read. Once he's read them all, old ones come round again.
static func next_letter(age: int, had: Array, rng: RandomNumberGenerator) -> Dictionary:
	var sent := LETTERS.filter(func(l): return l.age <= age and not had.has(l.id))
	var fresh := sent.filter(func(l): return not Records.letters.has(l.id))
	if Records.letters.is_empty(): fresh = fresh.filter(func(l): return " ".join(l.lines).contains(NAME))      # the first one has to tell you his name
	if fresh.size() > 0: return fresh[-1] if age - fresh[-1].age <= 12 or fresh.size() == 1 else fresh[rng.randi_range(maxi(0, fresh.size() - 3), fresh.size() - 1)]
	return sent[-1] if sent.size() > 0 else {}

## The line under the letter: who it's from, and how long it took to get to him.
static func postmark(l: Dictionary, age: int) -> String:
	var who: String = WRITERS.get(l.from, "")
	if not l.has("age"): return who
	return who + (" He's %d, and it came this year." % l.age if age <= l.age else " He was %d when it was written. He's %d now." % [l.age, age])

# --- What he says -----------------------------------------------------------
## Triggers named after a trap are for the first time it gets him in an attempt.
## Trigger -> lines for each part of his life: under 35, under 55, and after.
const SAYS := {
	"start": [
		["Parcel for the top floor.", "I'm only parked for ten minutes.", "In and out.", "Is there a form for this?"],
		["Parcel. Top floor.", "Has anyone moved a van?", "I've brought sandwiches this time.", "Still needs a signature.", "They know me on the door now."],
		["Morning. Parcel for the top floor.", "Don't get up, I know the way.", "Is the lift still broken?", "This used to weigh nothing.", "New carpet? No? My mistake."],
	],
	"scratch": [
		["Hang on. I've got one of these.", "You never know."],
		["There's one in here somewhere.", "Somebody has to win it."],
		["I do one a week. It's a treat.", "Hold this a minute."],
	],
	"scratch_match": [
		["Ooh.", "Hang on."],
		["Hello.", "Don't look."],
		["Now then.", "Where are my glasses?"],
	],
	"scratch_win": [
		["I never win anything!", "Get in!"],
		["Well, I'll be blowed.", "That's lunch. That's a week of lunches."],
		["Would you look at that.", "I'll have to sit down. No, I won't."],
	],
	"scratch_no": [
		["It was a nice picture, though.", "Two out of three!"],
		["Next week, then.", "I nearly had it."],
		["Ah, well.", "It's for charity, isn't it?"],
	],
	"subscription": [
		["Is that every month?", "I only wanted the free week.", "How do I turn it off?"],
		["I cancelled that.", "What even is this one?", "I ring them every year."],
		["Still paying for that, am I?", "I had hair when I signed that.", "I'll miss it when it stops."],
	],
	"bill": [
		["Oh, come on.", "That was my lunch.", "I've not even been here long."],
		["That was the good coat money.", "What for?", "It was less last time."],
		["Which one was that for?", "Take it, then.", "You could just ask."],
	],
	"collector": [
		["Hello? Who's this?", "It's for me? Nobody knows I'm here."],
		["It's them again.", "I'm just walking into a tunnel."],
		["Hello, love. How are the kids?", "You've not aged a day. By the sound of it."],
	],
	"paperwork": [
		["Do I need to read all this?", "Has anyone got a pen?"],
		["Same form, new number.", "I've filled this in before."],
		["In triplicate. Lovely.", "I've brought my own pen."],
	],
	"loan": [
		["Nought percent! That's nothing.", "That's decent of them."],
		["I did read it. I still don't get it.", "It was nought when I signed."],
		["I'm still paying off the first one.", "No, thank you. Oh. Too late."],
	],
	"gift": [
		["Is this free?", "Ooh."],
		["There's always one on this floor.", "I'll take one for June."],
		["I'll have it with my tea.", "I shouldn't. Go on."],
	],
	"chat": [
		["Morning, Bea. How's the hip?", "No, go on, I've got a minute."],
		["Bea! Did he call you back?", "You never said it was your birthday."],
		["Sit down a minute, Bea.", "Is that your grandson? Look at him."],
	],
	"sofa": [
		["Ooh. Down the back of the chair.", "Finders keepers."],
		["I think I dropped this last time.", "That's the bus sorted."],
		["Would you look at that.", "There's always something down there."],
	],
	"snack": [
		["I'll just get some crisps.", "Have they got the cheese ones?"],
		["That's gone up.", "Dinner."],
		["They've stopped doing the cheese ones.", "I'm not supposed to have these."],
	],
	"pocket": [
		["Have I got a hole in this pocket?", "What's that noise?"],
		["I keep meaning to sew that up.", "Not again."],
		["That's these trousers finished.", "Leave it. My back won't have it."],
	],
	"knack": [
		["It sticks. You have to lift it.", "It sticks. You have to lift it."],
		["You have to lift it a bit.", "I know this one."],
		["Lift, then push.", "Thirty years I've known this door."],
	],
	"nap": [
		["I'll just rest my eyes.", "Two minutes."],
		["I'll just rest my eyes.", "Two minutes."],
		["I'll just rest my eyes.", "Two minutes. Wake me if they come."],
	],
	"sign": [
		["Which way's the lift?", "The woman downstairs said there was a lift.", "Is it quicker by the lift?"],
		["It doesn't say which one's got the lift.", "They've put a sign up. No lift on it.", "I was told there'd be a lift by now."],
		["Still no lift, then.", "I'd have liked a go in the lift.", "Stairs. Good for the heart."],
	],
	"queue": [
		["Hang on. Wasn't I just here?", "This is the front door."],
		["This is where I came in.", "I had a ticket. What happened to my ticket?"],
		["Back to the start, is it?", "I'll go round again, then."],
	],
	"closing": [
		["What time do you close?", "Already?"],
		["I was nearly there.", "I've only filled in the first page."],
		["Is that the time?", "I'll do the rest of the form at home."],
	],
	"gate": [
		["How much?", "Do you take coins?"],
		["I've got change somewhere.", "Do you do it in instalments?"],
		["Same as ever, is it?", "Bear with me. It's all small change."],
	],
	"broke": [
		["I had it a minute ago.", "I'll come back.", "Can I leave the parcel here?"],
		["Right. Tomorrow.", "I'll just get my breath.", "Don't touch the parcel."],
		["I'll sit here for a bit.", "That's me done today.", "It's only Tuesday."],
	],
	"short": [
		["%d short. Can I owe you?", "%d more and I'd have had it."],
		["%d short. Would you believe it.", "I'll bring the other %d tomorrow.", "%d. I spent that on crisps."],
		["It's only %d.", "%d. After all that.", "You'll not let me off %d?"],
	],
	"old": [
		["I'll just put this down for a minute."],
		["I'll just put this down for a minute."],
		["I'll just put this down for a minute.", "It's got heavy, this. I'll have a sit down.", "I'll wait here. Somebody'll be along for it."],
	],
	"through": [
		["Cheers.", "Is this the top?"],
		["Thanks. Is there another one?", "Mind the parcel."],
		["There we are.", "One more flight."],
	],
}

## Once a letter has reached him he can't help mentioning it.
const SINCE := {
	"parcel": "I told my sister I'd be back by now.",
	"van": "Raymond says my van's in his way.",
	"sixty": "My mum's sixty. I'm doing the potatoes.",
	"byhand": "They've sold my van. I'll get the bus.",
	"room": "My sister's got a room ready for me.",
	"uncle": "I'm an uncle. She's called June.",
	"rang": "Somebody's been asking if I look tired.",
	"picture": "My niece drew me. She got the parcel right.",
	"visit": "My sister came to fetch me. Nobody said.",
	"award": "I've won Courier of the Year, you know.",
	"mum": "My mum says I'm a good lad.",
	"paint": "My room's yellow now. I do like yellow.",
	"sender": "This parcel came from here. Is that right?",
	"nose": "Does the man on the money look like me?",
	"latch": "My bike's in the hall. She leaves the door open.",
}

## The first thing he says when he comes through the door.
static func opening(run: RunState, pick: int) -> String:
	if run.delivered.size() > 0 and run.floor_attempts == 0: return SINCE[run.delivered[-1]]
	return says("start", run.age(), pick)

static func says(trigger: String, age: int, pick: int, n := 0) -> String:
	var lines: Array = SAYS[trigger][0 if age < 35 else (1 if age < 55 else 2)]
	var line: String = lines[absi(pick) % lines.size()]
	return line % n if line.contains("%d") else line

# --- The report -------------------------------------------------------------
static func coins(n: int) -> String: return "1 coin" if n == 1 else "%d coins" % n
static func years(n: int) -> String: return "1 year" if n == 1 else "%d years" % n

## How long you've still got to keep him.
static func to_go(left: int, last: int) -> String: return "%s to go" % years(left) if left > 0 else "He's %d." % last

## What he did when the paywall still wanted a few, a tenth, up to half, or more.
const SHORT := [
	["He turned his pockets out twice.", "He looked under the mat.", "He checked the coin return."],
	["He asked if they'd do it for a bit less.", "He counted it again, out loud.", "He tried a button."],
	["He put in everything he had.", "He thought it was cheaper than that.", "He'd brought the right money for last time."],
	["He was never going to manage it, but he queued.", "He read the price and paid what he could.", "He put in what he had and said it was a start."],
]

## Where the years came from, if your power-ups put any on the clock.
static func sum(r: Dictionary) -> String:
	var parts: Array = r.extra.keys().filter(func(id): return r.extra[id] > 0).map(func(id): return "%d for %s" % [r.extra[id], PowerUps.YOURS[id].name])
	if parts.is_empty(): return ""
	var more: int = r.extra.values().reduce(func(a, b): return a + b, 0)
	parts.push_front("%d on the clock" % (r.years - more))
	return " %s and %s." % [", ".join(parts.slice(0, -1)), parts[-1]]

static func report(run: RunState, sim: FloorSim) -> Dictionary:
	var r: Dictionary = run.result
	var head := ""
	var line := ""
	match sim.end:
		"broke":
			head = "Kept in"
			line = "He went broke in room %d of %d, after %d seconds." % [sim.room + 1, Defs.ROOMS, r.seconds]
			if sim.closed: line = "They locked up with him still in room %d." % (sim.room + 1)
			line += sum(r)
		"short":
			head = "%d short" % r.short_by
			line = SHORT[0 if r.short_by <= 5 else (1 if r.short_by * 10 <= sim.toll else (2 if r.short_by * 2 <= sim.toll else 3))][run.attempt % 3] + sum(r)
			if sim.asked_again and sim.paid_before > sim.paid: line = "The paywall emptied and asked for it all again. " + line
		"old":
			head = "He's %d" % run.age()
			line = "He'd got as far as %s." % ("the paywall" if sim.at_gate() else "room %d of %d" % [sim.room + 1, Defs.ROOMS])
		"through":
			head = "He got his letter" if not r.letter.is_empty() else "He got through"
			line = "He paid off the paywall."
			if run.kept >= 5 and run.floor_no + 1 < Defs.STAKES.size(): line += " He spent half of what he had left on lunch and took %d upstairs." % run.kept
	return {"headline": head, "line": line, "advice": COOLING if sim.cooled and not Records.told.has("cooling") else advice(sim), "says": says("closing" if sim.closed else sim.end, r.age_was, run.attempt * 7 + r.short_by, r.short_by)}

static func sim_floor(sim: FloorSim) -> String:
	var n: String = Defs.DEPTS[sim.dept].name
	return n.replace("The ", "the ")

## Names the one thing that cost you the most coins, and what would have stopped it.
static func advice(sim: FloorSim) -> String:
	if sim.tools.is_empty(): return "There was nothing on the floor."
	var leaks := {
		"He dashed past %d of your Surprise Bills. He can't do that sitting down to Paperwork." % sim.dodged: sim.dodged * Defs.BILL_AMOUNT,
		"His Insurance paid %s. It only covers Surprise Bills." % coins(sim.insured_coins): sim.insured_coins,
		"His Side Hustle earned %s. A Debt Collector takes his wages." % coins(sim.hustled): sim.hustled + int(sim.debt_cleared),
		"Strikes shut your traps for %d seconds. He can't afford one while he's in Debt." % roundi(sim.strike_seconds): int(sim.strike_seconds * 1.2),
		"He said no to %d charges. Fewer, bigger ones get past him." % sim.limited: sim.limited,
	}
	var skipped := sim.tools.filter(func(q): return not sim.path.has(q.room)).size()
	if skipped > 0: leaks["He never went near %d of your %d traps." % [skipped, sim.tools.size()]] = skipped * 4
	var best := ""
	var worst := 5
	for text in leaks:
		if leaks[text] > worst:
			worst = leaks[text]
			best = text
	return best

# --- The endings ------------------------------------------------------------
## Held to 70: somebody collects the parcel. Out through the front desk: he gets his signature.
static func ending(run: RunState, sim: FloorSim) -> Dictionary:
	var name := run.subject()
	if run.staged: return {"title": "Kept", "lines": ["You're %d, on floor %d." % [run.end_age, run.floor_no + 1], "The Company had it worked out from the start.", "It was only a simulation."]} if run.won() \
		else {"title": "You got out", "lines": ["You're %d, and the woman at the front desk has signed for it." % run.age(), "You beat the Company's own traps.", "It was only a simulation. He's still in there."]}
	if run.won():
		if Records.letters.is_empty(): return {"title": "Delivered", "lines": [
			"He turned %d on floor %d, some time after lunch." % [run.end_age, run.floor_no + 1],
			"He put the parcel down for a minute, because it had got so heavy, and somebody came and collected it.",
			"Nobody here caught his name."]}
		return {"title": "Delivered", "lines": [
			"%s turned %d on floor %d, some time after lunch." % [name, run.end_age, run.floor_no + 1],
			"He put the parcel down for a minute, because it had got so heavy.",
			"Somebody came and collected it."]}
	return {"title": "Signed for", "lines": [
		"%s is %d. The woman at the front desk signed for it and gave him the pen." % [name, run.age()],
		"He asked if she wanted to look inside. She said no, she knew who it was from." ,
		_outside(sim)]}

## The small print under an ending: [what, how much], in the order to print it.
static func counts(run: RunState) -> Array:
	var out := [["Attempts", str(run.attempt - 1)]]
	if run.most > 0: out.append(["Most years in one go", "%d%s" % [run.most, ", a record" if run.result.get("record", false) else ""]])
	if run.closest > 0: out.append(["Closest he came", "%d short" % run.closest])
	out.append(["Letters he got", "%d of %d" % [Records.letters.size(), LETTERS.size()]])
	if run.ruined > 0: out.append(["Ruined at the press", str(run.ruined)])
	return out.slice(0, 5)      # five fit across the page

## Where he goes depends on which of Dot's letters ever got to him.
static func _outside(sim: FloorSim) -> String:
	if Records.letters.has("latch"): return "Outside it was raining. His sister had left the door on the latch, and his bike was in the hall."
	if Records.letters.has("room"): return "Outside it was raining. He went to find a flat over a bakery, with a room in it for him."
	return "Outside it was raining. He had %s, which is plenty for the bus." % coins(sim.coins) if sim.coins > 1 else "Outside it was raining, and somebody had taken the van."

# --- Labels -----------------------------------------------------------------
const UI := {
	"title": "The Company", "new_run": "New run", "sure": "Sure? That ends the other one.", "carry_on": "Carry on with this one", "post": "His post", "post_count": "%d of %d", "settings": "Settings", "quit": "Quit",
	"resume": "Carry on", "to_title": "Leave this run", "title_page": "Title page", "music": "Music", "effects": "Sounds", "fullscreen": "Full screen", "proof": "Proof %d",
	"your_money": "Your money", "gate_wants": "The paywall wants %d more", "wants": "Wants %d more", "age": "%s, %d",
	"simulation": "SIMULATION %d", "rent": "Rent %d", "run_again": "Run it again", "sell_here": "Drop it here to sell", "placed": "In the building", "carrying": "In your hand",
	"as_him": "Play as him", "go_in": "Go in", "walk_it": "Walk it yourself", "walk_it_more": "It doesn't count", "key_walk": "walk", "key_door": "pick a door",
	"its_money": "The Company's money", "its_total": "The Company's", "your_cards": "What you've got", "next_gift": "See what you've been given",
	"your_things": "Take one", "your_things_more": "People gave you these today. You can keep one.",
	"his_cards": "What he's got",
	"postage": "Commission", "fees": "Fees", "total": "Yours",
	"he_took": "He took %s", "his_turn": "%s picks first", "his_turn_more": "People gave him these today. He can keep one.", "your_turn": "Your turn", "pick": "Take one", "again": "Run it through again", "again_odds": "%d in 10 it's better. Otherwise it's ruined.", "none_left": "You ruined all three", "none_next": "Go without", "back": "Back",
	"next_draw": "To the press", "next_floor": "Up to %s", "upstairs": "Upstairs", "next_letter": "Read his letter", "finish": "Finish",
	"lock_door": "Click a door to lock it for good.",
	"let_in": "Let him in", "book": "Specimens", "book_empty": "Not printed yet", "book_his": "Things people gave him", "printed": "Printed %d times", "printed_once": "Printed once", "kept_with": "Kept him with it",
	"best_short": "Closest he's come: %d short",
}

## What the ten practice men under his coins are about to do. `men` is what Ghosts.play gave you for each.
static func ten(men: Array) -> String:
	if men.is_empty(): return ""
	var n := func(end: String) -> int: return men.filter(func(m): return m.end == end).size()
	if n.call("through") * 2 > men.size(): return "He's going to make it"
	if n.call("old") * 2 > men.size(): return "This is his last visit"
	var costs: Array = men.filter(func(m): return m.right).map(func(m): return m.years)
	costs.sort()
	var worth: int = costs[costs.size() / 2]
	return "He'll hardly be any older" if worth == 0 else "About %s older" % years(worth)

## The small print on a note that's half of a merger.
static func merge_line(run: RunState, id: String) -> String:
	var other := PowerUps.other_half(id)
	if other == "" or run.yours.has(PowerUps.merges(id)): return ""
	return ("You have %s. They merge." if run.yours.has(other) else "Merges with %s") % PowerUps.YOURS[other].name

## Things that are news once, and only once ever: the first of these that's true and hasn't been said.
## Each is a plain sentence about the one thing that has changed since the last attempt.
static func _news(run: RunState) -> Array:
	if run.attempt == 1: return []
	if not Records.told.has("numbers"): return ["numbers", "Every attempt you get four new random numbers. The higher the number, the rarer the trap."]
	if not Records.told.has("clock"): return ["clock", "The clock only runs while he's in here. Once you've had all his coins he goes home, and it stops."]
	if run.floor_attempts == 0: return []      # a new floor has its own rule to read
	if not Records.told.has("slow"): return ["slow", "The slower he goes, the older he gets. Paperwork sits him down for a while."]
	if not Records.told.has("stays") and run.in_gate > 0: return ["stays", "What he pays stays in the paywall. One day there'll be enough in it to let him through."]
	if not Records.told.has("post") and Records.letters.size() > 0 and not run.letter().is_empty(): return ["post", "There's a letter waiting for him on the other side of the paywall."]
	return []

## He has set off, so whatever was new has been read.
static func heard(run: RunState) -> void:
	var news := _news(run)
	if not news.is_empty(): Records.told.append(news[0])

## What you're told between attempts when you're him. `took` is what the Company has just printed itself.
static func as_him(run: RunState, took: String) -> String:
	if took != "": return "The Company printed itself %s. %s" % [PowerUps.YOURS[took].name, PowerUps.words(took, run.yours[took] - 1)]
	if run.attempt == 1: return "You're him now. Pay your way through five paywalls before you're %d. The Company has put its traps out." % run.end_age
	return run.here().rule_text if run.floor_attempts == 0 else "%d traps out there today." % run.layout.size()

## How it went when you walked your own floor.
static func walked(sim: FloorSim) -> String:
	match sim.end:
		"through": return "You got through with %s to spare. None of that counted." % coins(sim.coins)
		"short": return "You were %d short at the paywall. None of that counted." % sim.short_by()
		"old": return "You ran out of years in room %d. None of that counted." % (sim.room + 1)
	return "You went broke in room %d of %d. None of that counted." % [sim.room + 1, Defs.ROOMS]

## The one sentence on the screen while you build: what's new, or what you need next, or nothing.
static func hint(run: RunState) -> String:
	if run.locks_left > 0: return UI.lock_door
	if run.attempt == 1 and run.layout.is_empty(): return "He's %d, and a year goes by every %d seconds he's in here. You win when he gets to %d. Drag one of today's traps into a room." % [run.age(), int(Defs.YEAR), run.end_age]
	if run.attempt == 1: return "Whatever your traps take off him is yours to spend."
	var news := _news(run)
	if not news.is_empty(): return news[1]
	if run.floor_attempts == 0: return run.here().rule_text
	return ""

const COOLING := "The first two rooms can't take more than half of what he's got. It's the law."

## The one sentence while he walks, or "". The first time any of these happens, and never again.
static func watch_news(run: RunState, sim: FloorSim) -> String:
	if run.attempt == 1 and Records.runs == 0 and sim.t > 1.5 and sim.t < 9.0: return "When he's out of coins he goes home, and the clock stops."
	if sim.scratching() and not Records.told.has("card"): return "Three the same and he carries on."
	if sim.bell and not sim.at_gate() and not sim.over and not Records.told.has("bell"): return "They're locking up. If he isn't at the paywall in ten seconds, he goes home."
	return ""

## After an attempt: what you've now seen, so it needn't be said again.
static func seen(run: RunState, sim: FloorSim) -> void:
	for thing in [["card", sim.carded], ["bell", sim.bell], ["cooling", sim.cooled]]:
		if thing[1] and not Records.told.has(thing[0]): Records.told.append(thing[0])

## A notice on the wall, one for each floor, from somebody who works there. The set changes with
## every run, and what Engraving wants gets clearer. Nobody ever explains it.
const NOTICES := [
	[["Personnel", "He's to stay until he's 70, and nobody is to be rude about it."],
	 ["Archive", "Quiet please. He's a customer."],
	 ["Accounts", "Whoever keeps bringing him biscuits, he is not a colleague."],
	 ["Showroom", "The gifts are for customers. Bea, this means you."],
	 ["Front desk", "Nobody signs anything until we've heard from Engraving."]],
	[["Facilities", "There is no lift. Please stop telling him there's a lift."],
	 ["Archive", "His post goes in the tray, not in your bag. We know who it was."],
	 ["Engraving", "Lovely work round the eyes this week. Same again please."],
	 ["Showroom", "He's allowed to sit on the display sofa. He's earned it."],
	 ["Front desk", "The pen is chained up again. Engraving isn't ready for him."]],
	[["Engraving", "Too smooth. We'll need a good few more years on this one."],
	 ["Archive", "Last time's plate is in the long drawer, if anyone wants to pay their respects."],
	 ["Engraving", "Could somebody disappoint him on the left side? It's coming out uneven."],
	 ["Showroom", "He asked me what day it was. I told him. Was that wrong?"],
	 ["Front desk", "I'd sign it. I'm just saying. If he gets here, I'd sign it."]],
	[["Personnel", "Collections are banned. What you keep in a biscuit tin is your own affair."],
	 ["Archive", "Whoever's leaving flowers on the long drawers, it's only filing."],
	 ["Engraving", "The five needs a new face. The old one's started to look like he knows."],
	 ["Showroom", "He asked how long the offer's on for. I said for ever. He seemed pleased."],
	 ["Front desk", "I've had the pen mended. Don't tell Engraving."]],
	[["Engraving", "He smiled on Tuesday and we lost a fortnight's work."],
	 ["Archive", "We've looked up the parcel. It was posted from this building."],
	 ["Night shift", "If anyone finds a tin marked BISCUITS, it's biscuits."],
	 ["Engraving", "More hope round the mouth, please. Could his post go where he can see it?"],
	 ["Front desk", "Forty years on this desk and I've signed for one. Best day I ever had here."]],
	[["Facilities", "Somebody's asked who does the floors. They've always been like this."],
	 ["Archive", "There's a new one starting Monday. She's 70 already, so I don't know what the plan is."],
	 ["Accounts", "His sister rang. We said he works here, which is nearly true."],
	 ["Showroom", "He's bought a lamp. He hasn't got anywhere to put it."],
	 ["Front desk", "Whose face is that on the hundred? I look at it every day and I couldn't tell you."]],
]
static func notice(run: RunState) -> Dictionary:
	if run.floor_no == 0 and Records.held > 0 and Records.runs % 2 == 1: return {"from": "Personnel", "text": "The retirement age is now %d. Congratulations to everyone affected." % run.end_age}
	# Told in order, and then the last three go round again.
	var last := NOTICES.size() - 3
	var n: Array = NOTICES[Records.runs if Records.runs < NOTICES.size() else last + (Records.runs - last) % 3][run.dept]
	return {"from": n[0], "text": n[1]}
