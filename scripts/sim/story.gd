class_name Story
extends RefCounted
## Every word that isn't a card or a trap: his post, what he says, what the report says,
## the two endings, and the labels on the screen.

const NAME := "Lyle"
const NO_NAME := "The Courier"

const CALLS := {
	"hold": {"name": "Hold", "line": "Stop him before the gate.", "small": "And up to %d in his packet, for a Bait."},
	"bait": {"name": "Bait", "line": "Let him get there a few coins short.", "small": ""},
}

# --- His post ---------------------------------------------------------------
## `age` is how old he was when it was posted. He may be a good deal older by the time he gets it.
## `outside` is what's written on the envelope, which is all you see of a letter you send back.
const LETTERS := [
	{"id": "bike", "outside": "If he's not in, please hang on to it. Dot", "from": "Dot", "age": 22, "date": "3 March", "lines": ["Lyle, I've borrowed your bike.", "I know you said not to, but it was raining and you weren't using it."]},
	{"id": "keys", "outside": "Urgent-ish. R.", "from": "Raymond at the depot", "age": 23, "date": "19 June", "lines": ["Van keys. You've still got them.", "Raymond's van is behind yours, and I'm Raymond."]},
	{"id": "potatoes", "outside": "He's tall. He'll be carrying something. Dot", "from": "Dot", "age": 26, "date": "2 October", "lines": ["Mum's sixty on the ninth and I've told her you're doing the potatoes.", "Bring the big pan, Lyle.", "I've put a bell on your bike. You'll hate it."]},
	{"id": "initials", "outside": "Second time I've sent this. R.", "from": "Raymond at the depot", "age": 28, "date": "11 January", "lines": ["Van: sold, so stop worrying about the keys.", "Parcel: has to be a full signature. They won't take initials."]},
	{"id": "bakery", "outside": "New address on the back! Dot", "from": "Dot", "age": 30, "date": "27 April", "lines": ["I got the flat over the bakery, Lyle.", "It smells of bread from four in the morning and I'm never leaving.", "Your boxes are in the back room, so I suppose it's your room."]},
	{"id": "june", "outside": "Photograph inside. Please don't bend. Dot", "from": "Dot", "age": 34, "date": "8 June", "lines": ["It's a girl. She's very loud and she's called June.", "I've put you down to teach her to ride a bike, so you've got about five years."]},
	{"id": "flat", "outside": "Third time I've sent this one. R.", "from": "Raymond at the depot", "age": 37, "date": "30 August", "lines": ["Customer rang to ask if the parcel was getting heavier.", "I said I'd ask you. They seemed pleased.", "Keep it flat."]},
	{"id": "canal", "outside": "There's a drawing in here, so mind the corners. Dot", "from": "Dot", "age": 40, "date": "14 May", "lines": ["June went the whole length of the canal today and only fell in at the end.", "She says to tell you it's a good bike."]},
	{"id": "scissors", "outside": "It's only about the scissors. Dot", "from": "Dot", "age": 44, "date": "6 February", "lines": ["Lyle, have you got the good scissors?", "I've looked everywhere and I've decided it's you.", "I bought new ones but they only cut paper."]},
	{"id": "speech", "outside": "Good news inside. R.", "from": "Raymond at the depot", "age": 47, "date": "1 December", "lines": ["You're up for Courier of the Year.", "It's you and a lad who only does Tuesdays, so start on a speech."]},
	{"id": "goodlad", "outside": "No rush. Dot", "from": "Dot", "age": 51, "date": "22 March", "lines": ["Mum asked after you on Sunday. I said you were at work, and she said good lad.", "I did the potatoes your way and they stuck to the pan."]},
	{"id": "yellow", "outside": "There's a bit of paint on this. It's dry now. Dot", "from": "Dot", "age": 55, "date": "9 September", "lines": ["June's got a job two towns over and she goes there on your bike.", "I've painted your room yellow, Lyle.", "If you don't like it you can come and say so."]},
	{"id": "locker", "outside": "Last one from me. R.", "from": "Raymond at the depot", "age": 58, "date": "31 July", "lines": ["Last day today. They've got me a cake.", "I've left your locker how it was, mug and all.", "I never did ask what was in the parcel."]},
	{"id": "soup", "outside": "Recipe enclosed. Dot", "from": "Dot", "age": 61, "date": "17 November", "lines": ["I've retired. They gave me a clock, so now I've got two.", "I do a soup on Thursdays if you're about."]},
	{"id": "hall", "outside": "If he's moved, could somebody tell me? Dot", "from": "Dot", "age": 65, "date": "3 March", "lines": ["Lyle, you can have your bike back.", "I've oiled the chain and hung it in the hall, so you'll see it when you come in."]},
]

## Letters for you, once enough of his have got through. They come with his, and only once each.
const FOR_YOU := [
	{"id": "thanks", "after": 3, "from": "Lyle", "lines": ["To whoever does the floors.", "Thank you for letting my post through. I know you don't have to.", "Is there anything you need from outside?"]},
	{"id": "sunday", "after": 7, "from": "Lyle", "lines": ["To whoever does the floors.", "I asked Bea what you're like. She's never seen you go home either.", "I've left you half a sandwich by the gate."]},
	{"id": "plate", "after": 12, "from": "Lyle", "lines": ["To whoever does the floors.", "I had a look under the paper. I know I'm not meant to.", "It's me. It's very good. Did you do that?"]},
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

## The line under the letter. The gap is the whole point, so it only ever states it.
static func postmark(l: Dictionary, age: int) -> String:
	return "Posted this year." if age <= l.age else "Posted when he was %d. He's %d." % [l.age, age]

# --- What he says -----------------------------------------------------------
## Triggers named after a trap are for the first time it gets him in an attempt.
## Trigger -> lines for each part of his life: under 35, under 55, and after.
const SAYS := {
	"start": [
		["Parcel for the top floor.", "I'm only parked for ten minutes.", "In and out.", "Is there a form for this?"],
		["Parcel. Top floor.", "Has anyone moved a van?", "I've brought sandwiches this time.", "Still needs a signature.", "They know me on the door now."],
		["Morning. Parcel for the top floor.", "Don't get up, I know the way.", "Is the lift still broken?", "This used to weigh nothing.", "New carpet? No? My mistake."],
	],
	"bait": [
		["Is that for me?", "That's my wages!"],
		["Is that my wages?", "That's got my name on it."],
		["They've found my wages.", "That's mine, is it?"],
	],
	"borrow": [
		["My sister's lent me twenty.", "I'm good for it. I get paid today."],
		["Raymond's lent me a bit till later.", "I've told them I'll pay it back tonight."],
		["I've been in the clock tin.", "June wouldn't let me say no."],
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
	"whip": [
		["Everyone's been very kind.", "They had a whip-round. For me!"],
		["The night shift chipped in.", "I've told them I'll pay it back."],
		["You shouldn't have.", "Bea's put in twice."],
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
		["Do I know you?", "Can you not hover?"],
		["You again.", "He was at my cousin's wedding."],
		["Hello, love.", "You've not aged a day."],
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
	"through": [
		["Cheers.", "Is this the top?"],
		["Thanks. Is there another one?", "Mind the parcel."],
		["There we are.", "One more flight."],
	],
}

## Once a letter has reached him he can't help mentioning it.
const SINCE := {
	"bike": "My sister's got my bike.",
	"keys": "If anyone sees Raymond, I've got his keys.",
	"potatoes": "I'm meant to be doing the potatoes.",
	"initials": "It can't be initials. It has to be the whole name.",
	"bakery": "I've got a room over a bakery, you know.",
	"june": "I'm an uncle. June, her name is.",
	"flat": "I'm keeping it flat.",
	"canal": "The whole length of the canal, she went.",
	"scissors": "I have got the scissors. Don't tell her.",
	"speech": "I'd like to thank Raymond.",
	"goodlad": "I was at work.",
	"yellow": "Yellow, though.",
	"locker": "There's a mug of mine at the depot.",
	"soup": "What day is it? Is it Thursday?",
	"hall": "It's in the hall. I'd see it when I came in.",
}

## The first thing he says when he comes through the door.
static func opening(run: RunState, pick: int) -> String:
	if run.calling == "bait" and run.packet >= 3 and pick % 2 == 0: return says("borrow", run.age(), pick / 2)
	if run.pity > 0 and run.in_gate > 0 and pick % 3 == 0: return says("whip", run.age(), pick / 3)
	if run.delivered.size() > 0 and run.floor_attempts == 0: return SINCE[run.delivered[-1]]
	return says("start", run.age(), pick)

static func says(trigger: String, age: int, pick: int, n := 0) -> String:
	if trigger == "trap": trigger = "bill"      # goes when the view names the trap
	var lines: Array = SAYS[trigger][0 if age < 35 else (1 if age < 55 else 2)]
	var line: String = lines[absi(pick) % lines.size()]
	return line % n if line.contains("%d") else line

# --- The report -------------------------------------------------------------
static func coins(n: int) -> String: return "1 coin" if n == 1 else "%d coins" % n
static func years(n: int) -> String: return "1 year" if n == 1 else "%d years" % n

## Who puts coins in his gate on each floor.
const KIND := ["Bea", "Two people from the reading room", "The night shift", "Everyone on the tills", "Ms Osei on the front desk"]

## What he did when the gate still wanted a few, a tenth, up to half, or more.
const SHORT := [
	["He turned his pockets out twice.", "He looked under the mat.", "He checked the coin return."],
	["He asked if they'd do it for a bit less.", "He counted it again, out loud.", "He tried a button."],
	["He put in everything he had.", "He thought it was cheaper than that.", "He'd brought the right money for last time."],
	["He was never going to manage it, but he queued.", "He read the price and paid what he could.", "He put in what he had and said it was a start."],
]

## What the people who work there did about it.
static func staff_line(run: RunState, sim: FloorSim) -> String:
	var staff: Dictionary = run.result.staff
	if staff.is_empty() or staff.n <= 0: return ""
	var who: String = KIND[sim.dept]
	if run.result.filled:
		if staff.n * 10 <= sim.toll: return "It was %d short. %s had it." % [staff.n, who]
		return "%s put in the last %d. He goes up in the morning." % [who, staff.n]
	return "%s put %s in the gate for him." % [who, coins(staff.n)]

## What a right Hold paid him.
static func into_packet(n: int) -> String: return "Nobody gets paid for that." if n == 0 else ("1 year goes in his packet." if n == 1 else "%d years go in his packet." % n)

static func report(run: RunState, sim: FloorSim) -> Dictionary:
	var r: Dictionary = run.result
	var put := sim.paid - sim.paid_before
	var head := ""
	var line := ""
	var back: String = " His packet goes back to Accounts." if r.packet_was > 0 and not r.right else ""
	match [sim.called, sim.end]:
		["hold", "broke"]:
			head = "Held"
			line = "He went broke in room %d of %d. " % [sim.room + 1, Defs.ROOMS]
			line += into_packet(r.hours)
		["hold", "short"]:
			head = "He got to the gate"
			line = "You said he wouldn't. " + ("He put in %s." % coins(put) if put > 0 else "He did, with nothing left.") + back
		["hold", "through"]:
			head = "He got through"
			line = "You called Hold, and he walked out of %s." % sim_floor(sim)
			line += " His letter goes back unopened." if r.returned else back
		["bait", "short"]:
			head = "%d short" % r.short_by
			line = SHORT[0 if r.short_by <= 5 else (1 if r.short_by * 10 <= sim.toll else (2 if r.short_by * 2 <= sim.toll else 3))][run.attempt % 3]
			if r.packet_was > 0: line += " His packet goes back unopened."
		["bait", "broke"]:
			head = "Too much"
			line = "You took it all by room %d, so he never got there." % (sim.room + 1) + back
		["bait", "through"]:
			head = "He got his letter" if not r.letter.is_empty() else "He got through"
			line = "He filled the gate and took his packet with him." if r.packet_was > 0 else "He filled the gate."
	if sim.closed: line = "They locked up with him still in room %d." % (sim.room + 1) + (" " + into_packet(r.hours) if r.right else back)
	if run.kept >= 5 and sim.escaped and run.floor_no + 1 < Defs.STAKES.size(): line += " He spent half of what he had on lunch and took %d upstairs." % run.kept
	if sim.asked_again and sim.end == "short" and sim.paid_before > sim.paid: line = "The gate emptied and asked for it all again. " + line
	var kind := staff_line(run, sim)
	if not r.staff.is_empty(): r.staff.line = kind
	return {"headline": head, "line": line, "advice": COOLING if sim.cooled and not Records.told.has("cooling") else (kind if kind != "" else advice(sim)), "says": says("closing" if sim.closed else sim.end, r.age_was, run.attempt * 7 + r.short_by, r.short_by)}

static func sim_floor(sim: FloorSim) -> String:
	var n: String = Defs.DEPTS[sim.dept].name
	return n.replace("The ", "the ")

## Names the one thing that cost you the most coins, and what would have stopped it.
static func advice(sim: FloorSim) -> String:
	if sim.tools.is_empty(): return "There was nothing on the floor."
	var leaks := {
		"He dashed past %d of your Surprise Bills. Paperwork in the same room stops that." % sim.dodged: sim.dodged * Defs.BILL_AMOUNT,
		"Insurance covered %s. A Surprise Bill breaks it." % coins(sim.insured_coins): sim.insured_coins,
		"His Side Hustle earned %s. A Subscription in that room stops it." % coins(sim.hustled): sim.hustled + int(sim.debt_cleared),
		"Strikes shut your traps for %d seconds. A Debt Collector breaks them." % roundi(sim.strike_seconds): int(sim.strike_seconds * 1.2),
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
	if run.won():
		if Records.letters.is_empty(): return {"title": "Delivered", "lines": [
			"He turned %d on floor %d, some time after lunch." % [run.end_age, run.floor_no + 1],
			"He put the parcel down for a minute, because it had got so heavy, and somebody came and collected it.",
			"Nobody here caught his name."]}
		return {"title": "Delivered", "lines": [
			"%s turned %d on floor %d, some time after lunch." % [name, run.end_age, run.floor_no + 1],
			"He put the parcel down for a minute, because it had got so heavy.",
			"Somebody came and collected it."]}
	if run.result.get("filled", false): return {"title": "Signed for", "lines": [
		"The gate was %d short at closing time, so they had a whip-round. Bea did the last bit in coppers." % run.result.staff.n,
		"%s is %d. The woman at the front desk signed for it and gave him the pen." % [name, run.age()],
		_outside(sim)]}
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
	if run.sent_back > 0: out.append(["Sent back unread", str(run.sent_back)])
	if run.ruined > 0: out.append(["Ruined at the press", str(run.ruined)])
	return out.slice(0, 5)      # five fit across the page

## A finished run in one line, for the list on the title screen.
static func past_line(i: int) -> String:
	var p: Dictionary = Records.past[i]
	return "Proof %d. %s at %d, on floor %d." % [i + 1, "Delivered" if p.kept else "Signed for", p.age, p.floor]

## Where he goes depends on which of Dot's letters ever got to him.
static func _outside(sim: FloorSim) -> String:
	if Records.letters.has("soup"): return "Outside it was raining, and it was a Thursday."
	if Records.letters.has("hall"): return "Outside it was raining. There was a bike in the hall."
	return "Outside it was raining. He had %s, which is plenty for the bus." % coins(sim.coins) if sim.coins > 1 else "Outside it was raining, and somebody had taken the van."

# --- Labels -----------------------------------------------------------------
const UI := {
	"title": "The Company", "new_run": "New run", "sure": "Sure? That ends the other one.", "carry_on": "Carry on with this one", "past": "Proofs", "post": "His post", "post_count": "%d of %d", "settings": "Settings", "quit": "Quit",
	"resume": "Carry on", "to_title": "Leave this run", "music": "Music", "effects": "Sounds", "fullscreen": "Full screen", "speed": "Speed",
	"proof": "Proof %d", "post_empty": "Nothing's reached him yet.", "post_sealed": "Not delivered",
	"floor": "Floor %d", "your_money": "Your money", "gate_wants": "The gate wants %d more", "age": "%s, %d",
	"shop": "Shop", "shop_note": "Each one you own puts the price up", "your_cards": "Your policies", "his_cards": "What he's got", "beaten_by": "Beaten by",
	"taken": "Taken", "bounty": "Called it", "postage": "Postage", "fees": "Fees", "total": "Yours",
	"ghosts": "Ten practice runs. X is where he drops.", "sealed": "There's a letter for him on this floor.", "pinned": "His post is on the gate.",
	"years_at_gate": "%d years",
	"he_took": "He took %s", "pick": "Take one", "again": "Run it through again", "again_odds": "%d in 10 it's better. Otherwise it's ruined.", "ruined": "Ruined", "none_left": "You ruined all three", "none_next": "Go without", "back": "Back", "no_postage": "Sell a trap to pay the postage.",
	"next_draw": "To the press", "next_floor": "Up to %s", "upstairs": "Upstairs", "send_to": "Who gets him next?", "next_letter": "Read his letter", "finish": "Finish",
	"lock_door": "Click a door to lock it for good.",
	"packet": "His packet", "add_year": "+1 year", "up_to": "up to", "staff": "Whip-round", "book": "Specimens", "book_empty": "Not printed yet", "book_his": "Things people gave him", "printed": "Printed %d times", "printed_once": "Printed once", "kept_with": "Kept him with it",
	"best_short": "Closest he's come: %d short", "runs": "Runs", "held": "Kept to 70", "out": "Signed for",
}

## What the ten practice men under his coins are about to do. `men` is what Ghosts.play gave you for each.
static func ten(call: String, men: Array) -> String:
	if men.is_empty(): return ""
	var all: Array = men
	var n := func(end: String) -> int: return all.filter(func(m): return m.end == end).size()
	if call == "hold":
		if n.call("broke") * 2 < men.size(): return "He'll reach the gate"
		if men[0].pays < 0: return "%d in 10 stop before the gate" % (n.call("broke") * 10 / men.size())
		var pays: Array = men.filter(func(m): return m.end == "broke").map(func(m): return m.pays)
		pays.sort()
		var worth: int = pays[pays.size() / 2]
		return "Nothing for his packet" if worth == 0 else "About %s for his packet" % years(worth)
	if n.call("broke") * 2 > men.size(): return "He won't get there"
	if n.call("through") * 2 > men.size(): return "He's going to make it"
	var gaps: Array = men.filter(func(m): return m.end == "short").map(func(m): return m.short)
	gaps.sort()
	return "About %d short" % gaps[gaps.size() / 2] if gaps.size() > 0 else "It could go either way"

## Who signs for each half when two notes merge.
const SIGNED := {"branch": "G. Pell", "bundle": "T. Adeyemi", "red_tape": "W. Crisp", "sunk": "F. Mortimer", "compound": "J. Lund", "cross_sell": "P. Sidhu", "toll": "A. Brack", "service": "N. Vane"}

## The small print on a note that's half of a merger.
static func merge_line(run: RunState, id: String) -> String:
	var other := PowerUps.other_half(id)
	if other == "" or run.yours.has(PowerUps.merges(id)): return ""
	return ("You have %s. They merge." if run.yours.has(other) else "Merges with %s") % PowerUps.YOURS[other].name

## Things that are news once, and only once ever: the first of these that's true and hasn't been said.
## Each is a plain sentence about the one thing that has changed since the last attempt.
static func _news(run: RunState) -> Array:
	if not run.can_call("bait"): return []
	if not Records.told.has("bait"): return ["bait", "New today: Bait. " + ("His packet hangs on the gate, and the nearer he gets to it, the more years it costs him." if run.packet > 0 else "The nearer he gets to paying the gate, the more years it costs him.")]
	if run.floor_attempts == 0: return []      # a new floor has its own rule to read
	if not Records.told.has("wages") and run.result.get("call") == "hold" and run.result.right: return ["wages", "He's paid by the room. The more rooms he gets through before he drops, the more goes in his packet."]
	if not Records.told.has("staff") and run.in_gate > 0 and run.attempt > 2: return ["staff", "For every five coins you take, somebody who works here puts one in the gate. When it's full, he goes up."]
	if not Records.told.has("stuff") and run.can_stuff() and run.attempt > 3: return ["stuff", "You can put a year in his packet yourself. It's worth it if the Bait works."]
	if not Records.told.has("borrow") and run.packet >= 5: return ["borrow", "The more there is in his packet, the more he borrows to come and get it."]
	return []

## He has set off, so whatever was new has been read.
static func heard(run: RunState) -> void:
	var news := _news(run)
	if not news.is_empty(): Records.told.append(news[0])

## The one sentence on the screen while you build: what's new, or what you need next, or nothing.
static func hint(run: RunState) -> String:
	if run.locks_left > 0: return UI.lock_door
	if run.attempt == 1 and run.layout.is_empty(): return "He's %d. You win if he's still in the building at %d. Drag a trap into a room." % [run.age(), run.end_age]
	if run.attempt == 1: return "Whatever your traps take off him is yours to spend."
	var news := _news(run)
	if not news.is_empty(): return news[1]
	if run.floor_attempts == 0: return run.here().rule_text
	if run.toll() * Defs.NEARLY <= run.in_gate + run.staff_tonight() + 6 * run.theirs.get("autopay", 0) and not (run.yours.has("terms") and not run.asked_again):
		var who: String = KIND[run.dept].to_lower() if run.dept in [1, 2, 3] else KIND[run.dept]
		return "The gate only wants %d more. If he goes broke tonight, %s will put in the rest and he'll go up." % [run.toll() - run.in_gate, who]
	return ""

const COOLING := "The first two rooms can't take more than half of what he's got. It's the law."

## The one sentence while he walks, or "". The first time any of these happens, and never again.
static func watch_news(run: RunState, sim: FloorSim) -> String:
	if run.attempt == 1 and Records.runs == 0 and sim.t > 1.5 and sim.t < 9.0: return "When he's out of coins, he goes home."
	if sim.scratching() and not Records.told.has("card"): return "Three the same and he carries on."
	if sim.bell and not sim.at_gate() and not sim.over and not Records.told.has("bell"): return "They're locking up. If he isn't at the gate in ten seconds, he goes home."
	return ""

## After an attempt: what he and you have now seen.
static func seen(sim: FloorSim) -> void:
	for thing in [["card", sim.carded], ["bell", sim.bell], ["cooling", sim.cooled]]:
		if thing[1] and not Records.told.has(thing[0]): Records.told.append(thing[0])

## A notice on the wall, one for each floor, from somebody who works there. The set changes with
## every run, and what Engraving wants gets clearer. Nobody ever explains it.
const NOTICES := [
	[["Personnel", "He's to stay until he's 70, and nobody is to be rude about it."],
	 ["Archive", "Quiet please. He's a customer."],
	 ["Accounts", "Whoever keeps having whip-rounds, he is not a colleague."],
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
	[["Personnel", "Whip-rounds are banned. What you keep in a biscuit tin is your own affair."],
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
