class_name Story
extends RefCounted
## Every word that isn't a card or a trap: his post, what he says, what the report says,
## the two endings, and the labels on the screen.
##
## He isn't a real person and nobody is holding him anywhere. The Courier is an average of four million
## people, and the Company runs him through a simulation of an economy built so that whoever starts on
## floor 1 stays there. The building is that economy: every floor is a rung, and every paywall is what
## it costs to get to the next one. So nobody waits for him to come home. He goes home every night.
## He works all the time and never gets ahead.

const NAME := "Lyle"
const NO_NAME := "The Courier"

## Which of the nine he is, in two words or so.
static func who(run: RunState) -> String: return UI.who % [Defs.WEALTH[run.wealth_now()].name, Defs.AMBITION[run.ambition_now()].name]

## The name of a room in the middle of a sentence: "the canteen", "Accounts".
static func in_room(dept: int, cell: int) -> String: return Defs.ROOMS_ON[dept][cell].get("the", "reception" if cell == 0 else "the last room")

# --- His post ---------------------------------------------------------------
## `age` is how old he was when it was written. They turn up years apart and in no particular order, so each
## one has to make sense by itself: who is writing, and what has happened. Each is about one of the ways
## that somebody who works hard doesn't get anywhere, from people who are fond of him.
## `outside` is what's written on the envelope.
const LETTERS := [
	{"id": "jar", "outside": "Open it on your first day! Dot", "from": "Dot", "age": 22, "date": "3 March", "lines": ["Lyle, it's your sister. Good luck on your first day at work!", "Mum says if you put a bit by every week, you'll have your own place by the time you're thirty.", "I've left a jar on your windowsill to start you off. There's a coin in it."]},
	{"id": "pay", "outside": "For Lyle. It's about his pay. R.", "from": "Raymond", "age": 23, "date": "19 June", "lines": ["It's Raymond, from the depot. You asked why your pay was short, Lyle.", "You rent the van from us, so that comes off first. Then the uniform, and then the fuel.", "You did more deliveries than anybody this month. That's why the fuel was so high."]},
	{"id": "cake", "outside": "There's a bit of cake in here. Eat it soon. Dot", "from": "Dot", "age": 26, "date": "2 October", "lines": ["Lyle, it was Mum's sixtieth on Sunday. We saved you some cake.", "I told everybody you had to work. You always have to work.", "She isn't cross. She said, \"He's getting on in life.\" Are you?"]},
	{"id": "rise", "outside": "Good news for Lyle. R.", "from": "Raymond", "age": 28, "date": "11 January", "lines": ["Good news, Lyle. You've been here six years, so your pay goes up by 10 a week.", "The rent on your van goes up by 12. That comes from upstairs. It's nothing to do with me.", "Well done, though."]},
	{"id": "flat", "outside": "I've found you a flat! Dot", "from": "Dot", "age": 30, "date": "27 April", "lines": ["Lyle, there's a flat for sale over the bakery, and the whole place smells of bread.", "You've nearly got the deposit, haven't you? You've been saving since you were twenty-two.", "Be quick. The price went up while I was writing this."]},
	{"id": "june", "outside": "Baby photo inside. Please don't bend. Dot", "from": "Dot", "age": 34, "date": "8 June", "lines": ["Lyle, you're an uncle! She's called June and she's very loud.", "Come and meet her when you get a day off. I know you don't get many.", "I've put a jar on her windowsill with a coin in it, like the one I gave you."]},
	{"id": "asked", "outside": "For Lyle. Somebody's been asking about him. R.", "from": "Raymond", "age": 37, "date": "30 August", "lines": ["Funny thing, Lyle. Somebody upstairs rang the depot to ask how much you've got saved.", "They wanted it to the penny. I said it was about 200.", "The next morning, the deposit on your van went up by 200."]},
	{"id": "drew", "outside": "There's a child's drawing in here. Please don't bend. Dot", "from": "Dot", "age": 40, "date": "14 May", "lines": ["June is six now, Lyle, and she's drawn the whole family.", "I'm in the kitchen and Mum's in her chair. You're the dot at the top.", "I asked her why her uncle's so small. She said you're in your van and it's a long way off."]},
	{"id": "again", "outside": "It's only about that flat. Dot", "from": "Dot", "age": 44, "date": "6 February", "lines": ["Lyle, that flat over the bakery is for sale again. The one you nearly bought when you were thirty.", "I went and had a look. It's four times the price it was.", "You did save up. I know you did. It just went up faster than you could."]},
	{"id": "prize", "outside": "Lyle has won something. R.", "from": "Raymond", "age": 47, "date": "1 December", "lines": ["You've won Courier of the Year, Lyle. Twenty-five years, and you've never missed a day.", "The prize is a weekend by the sea. You'd have to take it unpaid.", "They want your photo for the wall, to show the new ones what hard work gets you."]},
	{"id": "home", "outside": "It's about Mum. She's all right. Dot", "from": "Dot", "age": 51, "date": "22 March", "lines": ["Lyle, the care home has put Mum's fees up again, so I've sold the car.", "She forgets things now, but she never forgets you. She tells the nurses you own all the vans.", "I haven't put her right."]},
	{"id": "starts", "outside": "News about June! Dot", "from": "Dot", "age": 56, "date": "9 September", "lines": ["Lyle, June starts work on Monday. She's got a job at your depot, driving a van.", "She's ever so excited. She has to rent the van from them, but only to begin with.", "I told her if she puts a bit by every week, she'll have her own place by the time she's thirty."]},
	{"id": "sheet", "outside": "For Lyle. He ought to read this one. R.", "from": "Raymond", "age": 58, "date": "31 July", "lines": ["I retire today, Lyle. I cleared my desk and found the sheet they use to set the rent on your van.", "I always thought it was to do with fuel. It isn't. There's only one number on it, and it's what you've got in the bank.", "It goes up when you do. I'm sorry. I should have looked years ago."]},
	{"id": "news", "outside": "Did you see the news? Dot", "from": "Dot", "age": 61, "date": "17 November", "lines": ["Lyle, there was a man on the news last night from right across the country. Same job as you, same age, same van.", "He said he'd been nearly there for forty years. He even laughed like you.", "How many of you are there?"]},
	{"id": "full", "outside": "I've counted your jar. Dot", "from": "Dot", "age": 65, "date": "3 March", "lines": ["Lyle, remember the jar I gave you on your first day at work? It's full. I've counted it for you.", "There's enough in it to buy that flat over the bakery, if you were still thirty.", "Come round on Sunday anyway. I'll do the potatoes."]},
]

## Who they are to him, for anybody who has only just picked one up.
const WRITERS := {"Dot": "From Dot, his sister.", "Raymond": "From Raymond, at the depot.", "Lyle": "From Lyle, to you."}

## Letters for you, once he's had enough of his own. They come with his, and only once each.
const FOR_YOU := [
	{"id": "luck", "after": 3, "from": "Lyle", "lines": ["To whoever sets the prices.", "Every time I get a bit put by, something comes up. It's the van, or the rent, or my teeth.", "Once is bad luck. I've started writing it down."]},
	{"id": "book", "after": 7, "from": "Lyle", "lines": ["To whoever sets the prices.", "I've filled a whole book now. It isn't bad luck. Whatever comes up, it always costs exactly what I've got.", "I'm not cross. I'd just like to know what I did."]},
	{"id": "fair", "after": 12, "from": "Lyle", "lines": ["To whoever sets the prices.", "I've had a funny thought. I don't think this is the first time I've done all this.", "If it's up to you, and I think it might be, could I have one go where it's fair?"]},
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

## The line under the letter: who it's from, and how long he's had it.
static func postmark(l: Dictionary, age: int) -> String:
	var who: String = WRITERS.get(l.from, "")
	if not l.has("age"): return who
	return who + (" It came this year, when he was %d." % l.age if age <= l.age else " He's %d now. He's had it since he was %d." % [age, l.age])

# --- What he says -----------------------------------------------------------
## Triggers named after a trap are for the first time it gets him in an attempt.
## Trigger -> lines for each part of his life: under 35, under 55, and after.
const SAYS := {
	"start": [
		["This is my year.", "A bit of overtime and I'm there.", "I've got a good feeling about this one.", "Parcel for the top floor."],
		["Right. Fresh start.", "I'm nearly straight again.", "I've brought sandwiches this time.", "I had a bit put by. Where's it gone?", "They know me on the door now."],
		["One more good year.", "I used to run up these.", "Parcel for the top floor. Same as ever.", "This used to weigh nothing.", "New carpet? No? My mistake."],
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
		["Oh, come on.", "That was my lunch.", "I've only just been paid."],
		["That was the good coat money.", "What for?", "It was less last time."],
		["Which one was that for?", "Take it, then.", "You could just ask."],
	],
	"collector": [
		["Hello? Who's this?", "I get paid on Friday. Can it wait?"],
		["It's them again.", "I'm just driving into a tunnel."],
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
	"camera": [
		["Was that a flash?", "I was only walking."],
		["I always forget that one's there.", "I wasn't even smiling."],
		["I didn't know I could still go that fast.", "I'll have a copy of that."],
	],
	"tax": [
		["I've only just got here.", "Is that before or after I pay?"],
		["They've had theirs, then.", "It goes up when I do."],
		["That's my bit done.", "I paid for this floor. Twice."],
	],
	"revolve": [
		["Hang on. I was just here.", "Is it push or pull?"],
		["It does this every time.", "I got out on the wrong side."],
		["I used to like these.", "I'll go round again, then."],
	],
	"late": [
		["I'm only a minute late!", "Late for what?"],
		["I'd be on time if I wasn't always in here.", "It was the traffic."],
		["I've been early all my life.", "Is it that time already?"],
	],
	"clock": [
		["It says I can't go yet.", "I've finished, though."],
		["I'm only waiting for the bell.", "I know every tick of that thing."],
		["No rush. Not for me.", "I've watched that clock for forty years."],
	],
	"records": [
		["I've already paid that one.", "I thought that was sorted."],
		["They never lose that bit of paper.", "That's last month's."],
		["They've kept everything.", "I remember that one. So do they."],
	],
	"algorithm": [
		["How does it know that?", "That's the same as the last one."],
		["It's worked out what I'll pay.", "It always picks the big one."],
		["It knows me better than my doctor.", "It never forgets, that thing."],
	],
	"sale": [
		["Ooh, there's a sale on!", "I wasn't going to buy anything."],
		["I've got one of these already.", "It was a bargain, though."],
		["June might like it.", "What does it do?"],
	],
	"contract": [
		["Do I need to read it?", "Where do I sign?"],
		["So I can't use any of it?", "It's only standard, they said."],
		["I signed one of these once.", "I taught them most of what I know."],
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
		["It sticks. You have to lift it.", "There's a knack to this one."],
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
		["Hang on. Wasn't I just here?", "I was nearly there!"],
		["Back where I started.", "I had a ticket. What happened to my ticket?"],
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
	# Out of a box. box_ and what's in it, as soon as he's paid. Then the ones he leaves, and the ones he can't have.
	"box_wrap": [
		["Nobody touch it. I mean it.", "I could do this all day."],
		["Just one. One more.", "Fragile. That's me."],
		["I bruise like a peach these days.", "It's the good sort, with the big bubbles."],
	],
	"box_hat": [
		["Morning, all. Carry on.", "Does it suit me?"],
		["Somebody just called me sir.", "I'll be in my office."],
		["Forty years, and all it took was a hat.", "They're holding the door. For me."],
	],
	"box_heater": [
		["Is that plug all right?", "It's only a little one."],
		["Who turned the lights off?", "That wasn't me."],
		["My knees needed that.", "That wasn't me. That was me."],
	],
	"box_cutout": [
		["He's better looking.", "Look after my spot."],
		["You do today, I'll do tomorrow.", "Stand up straight."],
		["Who's that old boy?", "Is that what I look like?"],
	],
	"box_pig": [
		["One for you.", "Don't tell anybody what's in there."],
		["Nobody robs a pig.", "In you go."],
		["We'll be all right, you and me.", "I had one of these."],
	],
	"box_knit": [
		["It's a scarf. It might be a scarf.", "My mum showed me. Once."],
		["Take your time. I'm on the sleeve.", "Take as long as you like."],
		["That's one sock.", "No rush, love. I'm counting."],
	],
	"box_cream": [
		["It's never too early, it says here.", "It smells of cucumber."],
		["I can feel it working.", "Ten years younger, it says."],
		["Do I look any different?", "It's a start."],
	],
	"box_phones": [
		["Pardon?", "What? I've got these on."],
		["Oh, that's lovely. That's quiet.", "Can't hear you. Sorry."],
		["I didn't hear it before, to be fair.", "What's that? No? Good."],
	],
	"box_invoice": [
		["Who do I make this out to?", "Thirty days, please."],
		["I've put my hours on there.", "And that's for the last one."],
		["I should've done this years ago.", "It's all in here. Every one."],
	],
	"box_leave": [
		["I don't need it. I want it.", "Maybe when I'm paid.", "I'd only lose it."],
		["Where would I put it?", "I've got one. Somewhere.", "Not at that price."],
		["What would I do with that?", "I've managed this long.", "Leave it for somebody else."],
	],
	"box_short": [
		["Can I pay you Friday?", "I had that this morning."],
		["How much?", "I'll just look at the picture."],
		["They used to be a coin.", "Another day."],
	],
	"broke": [
		["I had it a minute ago.", "That was the rent.", "I'll try again next month."],
		["Right. Start again.", "I'll just get my breath.", "I was nearly straight."],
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
		["I'll just put this down for a minute.", "It's got heavy, this. I'll have a sit down.", "I'll finish it in the morning."],
	],
	"through": [
		["Cheers.", "Is that me sorted, then?"],
		["Thanks. Is there another one?", "I've never been up here before."],
		["There we are.", "Mum would've liked this."],
	],
}

## Once he's had a letter he can't help mentioning it.
const SINCE := {
	"jar": "My sister's given me a jar for my savings.",
	"pay": "I rent the van off them, you see.",
	"cake": "I missed my mum's sixtieth. I was on shift.",
	"rise": "I got a rise! So did the van.",
	"flat": "I'm nearly there with the deposit.",
	"june": "I'm an uncle. She's called June.",
	"asked": "Somebody's been asking what I've got saved.",
	"drew": "My niece drew me. I'm the dot.",
	"again": "That flat's gone up again. I nearly had it once.",
	"prize": "I've won Courier of the Year, you know.",
	"home": "My mum tells people I own the vans.",
	"starts": "My niece has started at the depot. She's keen.",
	"sheet": "It goes up when I do. Did you know that?",
	"news": "There's a man on the news just like me.",
	"full": "My sister's doing potatoes on Sunday.",
}

## The first thing he says when he comes through the door.
static func opening(run: RunState, pick: int) -> String:
	if run.delivered.size() > 0 and run.floor_attempts == 0: return SINCE.get(run.delivered[-1], says("start", run.age(), pick))
	return says("start", run.age(), pick)

static func says(trigger: String, age: int, pick: int, n := 0) -> String:
	var lines: Array = SAYS[trigger][0 if age < 35 else (1 if age < 55 else 2)]
	var line: String = lines[absi(pick) % lines.size()]
	return line % n if line.contains("%d") else line

# --- The report -------------------------------------------------------------
static func coins(n: int) -> String: return "1 coin" if n == 1 else "%d coins" % n
static func years(n: int) -> String: return "1 year" if n == 1 else "%d years" % n

## How long he's still got to get to the top.
static func to_go(left: int, last: int) -> String: return "%s to go" % years(left) if left > 0 else "He's %d." % last

## What he did when the paywall still wanted a few, a tenth, up to half, or more.
const SHORT := [
	["He turned his pockets out twice.", "He looked under the mat.", "He checked the coin return."],
	["He asked if they'd do it for a bit less.", "He counted it again, out loud.", "He tried a button."],
	["He put in everything he had.", "He'd brought the right money for last time.", "He thought it was cheaper than that."],
	["He was never going to manage it, but he queued.", "He read the price and paid what he could.", "He put in what he had and said it was a start."],
]

## Where the years came from, if your power-ups put any on the clock.
static func sum(r: Dictionary) -> String:
	var parts: Array = r.extra.keys().filter(func(id): return r.extra[id] > 0).map(func(id): return "%d for %s" % [r.extra[id], "financial stress" if id == "stress" else PowerUps.YOURS[id].name])
	if parts.is_empty(): return ""
	var more: int = r.extra.values().reduce(func(a, b): return a + b, 0)
	parts.push_front("%d on the clock" % (r.years - more))
	return "%s and %s" % [", ".join(parts.slice(0, -1)), parts[-1]]

static func report(run: RunState, sim: FloorSim) -> Dictionary:
	var r: Dictionary = run.result
	var head := ""
	var line := ""
	match sim.end:
		"broke":
			head = "He's broke"
			line = "His money ran out in %s, after %d seconds." % [in_room(sim.dept, sim.cell), r.seconds]
			if sim.closed: line = "They closed with him still in %s." % in_room(sim.dept, sim.cell)
		"short":
			head = "%d short" % r.short_by
			line = SHORT[0 if r.short_by <= 5 else (1 if r.short_by * 10 <= sim.toll else (2 if r.short_by * 2 <= sim.toll else 3))][run.attempt % 3]
			if sim.asked_again and sim.paid_before > sim.paid: line = "The paywall emptied and asked for it all again. " + line
		"old":
			head = "He's %d" % run.age()
			line = "He'd got as far as %s." % ("the paywall" if sim.at_gate() else in_room(sim.dept, sim.cell))
		"through":
			head = "He moved up"
			line = "He paid the paywall, so now he's %s." % Defs.STAKES[mini(run.floor_no + 1, Defs.STAKES.size() - 1)].rung.to_lower()
			if run.kept >= 5 and run.floor_no + 1 < Defs.STAKES.size(): line += " He spent half of what he had left on moving, and took %d with him." % run.kept
	return {"headline": head, "line": line, "sum": sum(r), "advice": "" if run.staged else (COOLING if sim.cooled and not Records.told.has("cooling") else advice(sim)), "says": says("closing" if sim.closed else sim.end, r.age_was, run.attempt * 7 + r.short_by, r.short_by)}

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
		"His Bubble Wrap took %s for him. If he's poor by the box, he can't buy it." % coins(sim.popped): sim.popped,
		"His Invoice Book cost you %s. He sends one for every charge, big or small." % coins(sim.invoiced): sim.invoiced,
	}
	var fooled := sim.tools.filter(func(q): return q.room == sim.decoy).size()
	if fooled > 0: leaks["%s went for the Cut-Out. Moving them out of there is free." % ("%d of your traps" % fooled if fooled > 1 else "One of your traps")] = fooled * 9
	var skipped := sim.tools.filter(func(q): return not sim.path.has(q.room))
	if skipped.size() > 0:
		skipped.sort_custom(func(a, b): return FloorPlan.LOOKS[a.kind] * a.strength > FloorPlan.LOOKS[b.kind] * b.strength)
		leaks["He never went near %s. That's where your %s is." % [in_room(sim.dept, skipped[0].room), Defs.tool_name(skipped[0].kind, skipped[0].grade)]] = 5 + skipped.size() * 3
	for turn in sim.turns: if not turn.got or sim.cost.get(turn.cell, 0) >= 8: leaks[at_the_fork(sim, turn)] = turn.stakes
	var best := ""
	var worst := 5
	for text in leaks:
		if leaks[text] > worst:
			worst = leaks[text]
			best = text
	return best

## A fork that mattered, and what took him that way.
static func at_the_fork(sim: FloorSim, turn: Dictionary) -> String:
	var here := in_room(sim.dept, turn.cell)
	var there := in_room(sim.dept, turn.not)
	if turn.got:
		var so := " It cost him %s." % coins(sim.cost.get(turn.cell, 0))
		match turn.why:
			"bea": return "Bea told him to keep out of %s, so he went to %s.%s" % [there, here, so]
			"cheap": return "%s looked cheap, so he went in.%s" % [here[0].to_upper() + here.substr(1), so]
			"box": return "He went to %s for the parcel.%s" % [here, so]
			"gift": return "He went to %s for the free gift.%s" % [here, so]
			"sale": return "He went to %s for the sale.%s" % [here, so]
		return "He could have had %s, and he took %s.%s" % [there, here, so]
	match turn.why:
		"bea": return "He missed %s. Bea had told him what's in there." % there
		"box": return "He missed %s, because there was a parcel in %s." % [there, here]
		"gift": return "He missed %s, because there was a free gift in %s." % [there, here]
		"sale": return "He missed %s, because there was a sale on in %s." % [there, here]
		"cheap":
			var dear := ""      # what put him off: the one that looks worst from the door
			var looks := 7.9
			for tool in sim.tools:
				if tool.room == turn.not and FloorPlan.LOOKS[tool.kind] * (1.0 + 0.5 * tool.grade) > looks:
					looks = FloorPlan.LOOKS[tool.kind] * (1.0 + 0.5 * tool.grade)
					dear = Defs.tool_name(tool.kind, tool.grade)
			if dear != "": return "He went round your %s. It looks dear from the door." % dear
			return "He missed %s, because %s looked cheaper." % [there, here]
	return "You wanted him in %s. He just fancied %s." % [there, here]

# --- The endings ------------------------------------------------------------
## Held down to 70: he puts the parcel down. Past the last paywall: the model was wrong, and somebody signs it off anyway.
static func ending(run: RunState, sim: FloorSim) -> Dictionary:
	var name := run.subject()
	if run.staged: return {"title": "The model held", "lines": ["You're %d, on floor %d, and still at work." % [run.end_age, run.floor_no + 1], "You didn't do anything wrong. The prices went up whenever you did.", "It was only a simulation."]} if run.won() \
		else {"title": "You made it", "lines": ["You're %d, and you've paid the last paywall." % run.age(), "You beat the Company's own prices.", "It was only a simulation. The other four million are still on floor 1."]}
	if run.won():
		return {"title": "The model held", "lines": [
			"%s turned %d on floor %d, still at work, some time after lunch." % [name if not Records.letters.is_empty() else "He", run.end_age, run.floor_no + 1],
			"He put the parcel down for a minute, because it had got so heavy.",
			"He never got a name. He's only an average." if Records.letters.is_empty() else ("The Company is very pleased with your prices." if Records.held < 2 else "Your prices go live in %d cities on Monday." % (11 * (Records.held - 1)))]}
	return {"title": "He made it", "lines": [
		"%s is %d. He paid the last paywall, and nothing else came up." % [name, run.age()],
		"He sat by the window for a while and waited for the catch.",
		_after(sim)]}

## The small print under an ending: [what, how much], in the order to print it.
static func counts(run: RunState) -> Array:
	var out := [["Attempts", str(run.attempt - 1)]]
	if run.most > 0: out.append(["Most years in one go", "%d%s" % [run.most, ", a record" if run.result.get("record", false) else ""]])
	if run.closest > 0: out.append(["Closest he came", "%d short" % run.closest])
	out.append(["Letters he got", "%d of %d" % [Records.letters.size(), LETTERS.size()]])
	if run.ruined > 0: out.append(["Ruined at the press", str(run.ruined)])
	return out.slice(0, 5)      # five fit across the page

## What he does first depends on which of Dot's letters ever got to him.
static func _after(sim: FloorSim) -> String:
	if Records.letters.has("full"): return "Then he rang his sister and said he'd bring the potatoes."
	if Records.letters.has("flat") or Records.letters.has("again"): return "Then he went to see about the flat over the bakery."
	return "Then he bought everybody lunch. It came to %s." % coins(sim.coins) if sim.coins > 1 else "Then he asked if anybody needed a hand with anything."

# --- Labels -----------------------------------------------------------------
const UI := {
	"title": "The Company", "new_run": "New run", "sure": "Sure? That ends the other one.", "carry_on": "Carry on with this one", "post": "His post", "post_count": "%d of %d", "settings": "Settings", "quit": "Quit",
	"resume": "Carry on", "to_title": "Leave this run", "title_page": "Title page", "music": "Music", "effects": "Sounds", "fullscreen": "Full screen", "pause_away": "Pause when you switch away", "yes": "Yes", "no": "No",
	"pad_choose": "Choose", "pad_on": "Go on", "pad_dial": "Louder or quieter", "pad_turn": "Turn the page", "pad_pick": "Pick it up", "pad_put": "Put it here", "pad_put_back": "Put it back", "pad_sell": "Sell it", "pad_numbers": "New numbers", "pad_hop": "Next", "pad_room": "Next room", "pad_speed": "Speed", "pad_pause": "Pause",
	 "proof": "Simulation %d",
	"your_money": "Your money", "gate_wants": "The paywall wants %d more", "wants": "Wants %d more", "age": "%s, %d",
	"simulation": "SIMULATION %d", "rent": "Rent %d", "run_again": "New numbers", "on_him": "On him", "slip": "Payslip", "slip_try": "Try %d", "slip_first": "His first", "slip_up": "Up 10%% from %d", "slip_frozen": "No raise this time", "slip_taxed": "Inheritance Tax took the rest",
	"slip_total": "He walks in with", "slip_prices": "Your traps went up 10% too.", "stress": "Financial stress", "stress_years": ["year", "years"], "stress_if": "if he goes broke now", "who": "%s, %s", "went": "He was paid %d", "went_more": "and came by %d more", "went_less": "and lost %d", "went_you": "You took", "went_it": "It took", "went_gate": "Paywall", "went_left": "Left over",
	"board": "The couriers", "board_him": "Which one are you?", "board_count": "%d of 9 retired", "board_all": "All nine are open when you're him", "board_wealth": "Family wealth", "board_ambition": "Ambition",
	"board_paid": "First pay", "board_walks": "Walks", "board_normal": "normally", "board_faster": "%d%% faster", "board_doors": "Easy door", "board_door_how": ["9 in 10", "3 in 4", "1 in 2"], "board_yours": "You start with", "board_its": "It starts with", "board_stamp": "RETIRED",
	"board_next": "Retire the Dreamer with the Trust Fund to unlock the next profession.", "board_done": "You've unlocked the next profession. It's coming in a later version.",
	"board_play": "The richer he is, the more the Company gets to spend on him.", "board_mark": "Mark him off", "oppressed": "Oppressed", "retired": "Retired",
	"gen_button": ["New", "numbers"], "room_first": "Reception", "room_last": "The last room", "men": "Ten practice runs. This is where they ended up.", "gen_first": "Keep him down here till he's 70. Press for today's traps.", "gen_space": "Press it, or press Space.", "sell_here": "Drop it here to sell", "placed": "In the building", "carrying": "In your hand",
	"as_him": "Play as him", "go_in": "Go in", "walk_it": "Walk it yourself", "walk_it_more": "It doesn't count", "key_back": "hold back", "key_door": "pick a door",
	"stopped": "Time has stopped", "stopped_keys": "Which door? Press up or down, or click one.", "stopped_pad": "Which door? Up or down.",
	"its_money": "The Company's money", "its_total": "The Company's", "your_cards": "What you've got", "next_gift": "See what you've been given",
	"your_things": "Take one", "your_things_more": "People gave you these today. You can keep one.",
	"his_cards": "What he's got",
	"postage": "Commission", "fees": "Fees", "total": "Yours",
	"he_took": "He took %s", "his_turn": "%s picks first", "his_turn_more": "People gave him these today. He can keep one.", "your_turn": "Your turn", "pick": "Take one", "again": "Run it through again", "again_odds": "%d in 10 it's better. Otherwise it's ruined.", "none_left": "You ruined all three", "none_next": "Go without", "back": "Back",
	"next_draw": "To the press", "next_floor": "Up to %s", "upstairs": "Upstairs", "next_letter": "Read his letter", "finish": "Finish",
	"lock_door": "Click a door to lock it for good.",
	"box_price": "%d coins", "box_has": "Leaves him %d", "box_only": "He's got %d", "box_buy": "Buy it", "box_leave": "Leave it", "box_short": "%d short", "box_keys": "Buy it or leave it?", "box_got": "Out of a box",
	"let_in": "Run simulation", "book": "Notes you've printed", "book_empty": "Not printed yet", "book_his": "Things people gave him", "printed": "Printed %d times", "printed_once": "Printed once", "kept_with": "Kept him down",
	"best_short": "Closest he's come: %d short",
}

## What the ten practice men under his coins are about to do. `men` is what Ghosts.play gave you for each.
static func ten(men: Array) -> String:
	if men.is_empty(): return ""
	var n := func(end: String) -> int: return men.filter(func(m): return m.end == end).size()
	if n.call("through") * 2 > men.size(): return "He's going to make it"
	if n.call("old") * 2 > men.size(): return "This is his last go"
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
	if not Records.told.has("marks") and not run.layout.is_empty(): return ["marks", "His feet are at the door he'd pick. Your hand's on the one you'd like. Get them to the same door."]
	if not Records.told.has("parcels") and not run.parcels.is_empty(): return ["parcels", "There's a parcel in the building, and he'll go out of his way for it. It would do him good, but what he pays for it is yours."]
	if not Records.told.has("doors") and run.ambition_now() < 2: return ["doors", "He goes for the door that looks cheaper. A Speed Camera looks like nothing. A Surprise Bill looks like a Surprise Bill."]
	if not Records.told.has("numbers"): return ["numbers", "Every attempt you get four new random numbers. The higher the number, the rarer the trap."]
	if not Records.told.has("clock"): return ["clock", "The clock only runs while he's in here. Once you've had all his coins he goes home, and it stops."]
	if run.floor_attempts == 0: return []      # a new floor has its own rule to read
	if Records.told.has("parcels") and not Records.told.has("bait") and not run.parcels.is_empty() and not run.plan.blind: return ["bait", "He'll go to the box. You know where the box is."]
	if not Records.told.has("slow"): return ["slow", "The slower he goes, the older he gets. Paperwork sits him down for a while."]
	if not Records.told.has("stays") and run.in_gate > 0: return ["stays", "What he pays stays in the paywall. One day there'll be enough in it to let him through."]
	if not Records.told.has("post") and Records.letters.size() > 0 and not run.letter().is_empty(): return ["post", "There's a letter waiting for him on the next floor up."]
	return []

## He has set off, so whatever was new has been read.
static func heard(run: RunState) -> void:
	var news := _news(run)
	if not news.is_empty(): Records.told.append(news[0])

## Where you were, on the page you get when you stop.
static func paused(run: RunState) -> String: return "Floor %d. %s %d." % [run.floor_no + 1, "You're" if run.staged else "He's", run.age()]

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
	if run.attempt == 1 and run.layout.is_empty(): return "He's %d, and a year goes by every %d seconds he's in here. Keep him from reaching the top before he's %d. Drag one of today's traps into a room." % [run.age(), int(Defs.YEAR), run.end_age]
	if run.attempt == 1: return "Whatever your traps take off him is yours to spend."
	var news := _news(run)
	if not news.is_empty(): return news[1]
	if run.floor_attempts == 0: return run.here().rule_text
	return bea(run)

## What she's told him, so you know which way he'll be going.
static func bea(run: RunState) -> String:
	if run.plan.shun == "" or not run.layout.any(func(t): return t.kind == run.plan.shun): return ""
	return "Bea's told him to keep out of any room with %s." % _a(Defs.TOOLS[run.plan.shun].name)

static func _a(what: String) -> String: return what if what.begins_with("The ") or what in ["Paperwork", "Income Tax", "Old Records"] else ("an " if what[0] in "AEIOU" else "a ") + what

## The same thing, for somebody holding a controller.
const WITH_A_PAD := {"Drag one of today's traps into a room.": "Pick up one of today's traps and put it in a room.", "Click a door": "Pick a door"}

## What the report calls the coins that weren't a trap's doing. Your own power-ups go by their own names.
const FEES := {"badge": "Badge readers", "snack": "His crisps", "pocket": "The hole in his pocket", "parcels": "His parcels", "invoice": "His invoices"}
static func fee_name(id: String) -> String: return FEES[id] if FEES.has(id) else PowerUps.info(id).name

const COOLING := "The first two rooms can't take more than half of what he's got. It's the law."

## The one sentence while he walks, or "". The first time any of these happens, and never again.
static func watch_news(run: RunState, sim: FloorSim) -> String:
	if not Records.told.has("hand") and sim.want >= 0 and sim.doors_met - int(sim.next_cell >= 0) == 0: return "That hand's yours. It's pointing at the door that costs him more."
	if run.attempt == 1 and Records.runs == 0 and sim.t > 1.5 and sim.t < 12.0: return "When he's out of coins he goes home, and the clock stops."
	var from := 12.5 if run.attempt == 1 and Records.runs == 0 else 1.5
	if not Records.told.has("stress") and (Records.told.has("hand") or run.attempt > 2) and sim.t > from and sim.t < from + 8.0 and sim.stress() > 0 and not sim.over: return "If he goes broke early on, he loses years to financial stress as well."
	if sim.scratching() and not Records.told.has("card"): return "Three the same and he carries on."
	if sim.bell and not sim.at_gate() and not sim.over and not Records.told.has("bell"): return "They're locking up. If he isn't at the paywall in ten seconds, he goes home."
	return ""

## After an attempt: what you've now seen, so it needn't be said again.
static func seen(run: RunState, sim: FloorSim) -> void:
	for thing in [["hand", sim.doors_met > 0], ["stress", sim.t > 12.0 and (Records.told.has("hand") or run.attempt > 3)], ["card", sim.carded], ["bell", sim.bell], ["cooling", sim.cooled]]:
		if thing[1] and not Records.told.has(thing[0]): Records.told.append(thing[0])
	for p in sim.parcels: if p.state != "waiting" and not Records.told.has("box_" + p.id): Records.told.append("box_" + p.id)

## A notice on the wall, one for each floor, from somebody who works on the simulation. The set changes with
## every run. The first says what he is, and after that it dawns on them what it's for.
const NOTICES := [
	[["Modelling", "The Courier isn't a real person. He's the average of four million of them."],
	 ["Archive", "A good result is one where he ends up where he started. File those under Stable."],
	 ["Pricing", "If he can afford it, it's priced wrong."],
	 ["Sales", "He only has to think he's one payment away. Keep the signs cheerful."],
	 ["The Board", "Nobody who started on floor 1 has ever got this far. Let's keep it that way."]],
	[["Modelling", "We've given him a sister. He works harder when there's somebody to buy presents for."],
	 ["Archive", "He keeps saving up. Could somebody find out where he learned that, and take it out?"],
	 ["Pricing", "Wages go up by 3 on Monday. Rent goes up by 4 on Tuesday. Same as always."],
	 ["Sales", "He bought a lamp on credit today. He was so pleased with it."],
	 ["The Board", "What does he do if he gets up here? Nobody's ever written that part."]],
	[["Modelling", "Your prices from last time go live in eleven cities on Monday. Lovely work."],
	 ["Archive", "The drawer marked REAL ONES is locked for a reason. Please stop trying it."],
	 ["Pricing", "It works just as well on real people. Better, if anything."],
	 ["Sales", "A man came in today with the same van and the same questions. I gave him the leaflet."],
	 ["The Board", "Somebody asked if this is fair. It's a model. It isn't anything."]],
	[["Modelling", "My own rent went up on Monday, by exactly what we set it to."],
	 ["Archive", "I put my own numbers in at lunch, to see how I'd do. I got as far as floor 2."],
	 ["Pricing", "Could we run it once with the fees off? Just to see. I'm only asking."],
	 ["Sales", "My son's a courier. I don't like doing this one any more."],
	 ["The Board", "Staff are reminded that they are not in the model."]],
	[["Modelling", "He's started writing things down. What went up, and when, and what he had at the time."],
	 ["Archive", "We ran one where he never bought a single thing he didn't need. Floor 1."],
	 ["Pricing", "He asked a cash machine who sets the fees. Nobody's ever asked it that before."],
	 ["Sales", "He stood in front of the loan sign all morning and then walked away. Is that allowed?"],
	 ["The Board", "Whoever keeps taking a few coins off the last paywall, please stop."]],
	[["Modelling", "There's a new one starting on Monday. She's a nurse, and she doesn't stop for anything."],
	 ["Archive", "If he ever makes it, we're supposed to delete that one and run it again."],
	 ["Pricing", "The real numbers are in. Nobody who started on floor 1 moved up this year. Not one."],
	 ["Sales", "We've sold out of lamps."],
	 ["The Board", "If he ever does get up here, I'd like to shake his hand. Please don't minute that."]],
]
static func notice(run: RunState) -> Dictionary:
	if run.floor_no == 0 and Records.held > 0 and Records.runs % 2 == 1: return {"from": "Policy", "text": "Another courier has retired. Congratulations to everybody who worked on his prices."}
	# Told in order, and then the last three go round again.
	var last := NOTICES.size() - 3
	var n: Array = NOTICES[Records.runs if Records.runs < NOTICES.size() else last + (Records.runs - last) % 3][run.dept]
	return {"from": n[0], "text": n[1]}
