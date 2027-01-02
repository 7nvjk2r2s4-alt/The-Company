class_name Defs
extends RefCounted
## Every number and every piece of game text about the run, tools and moves lives here.
## Power-ups have their own list in power_ups.gd. Change a value, press F5, and see what it does.

const VERSION := "v1.2"          # printed small on the title page

# --- The run ---------------------------------------------------------------
const START_AGE := 22
const END_AGE := 70              # if he hasn't reached the top by now, you win
const YEAR := 15.0               # a year of his life goes by in this many seconds. The clock only runs while he's in the building

# --- His pay ---------------------------------------------------------------
## One rule: he's paid before every try, and every try he gets a 10% raise. The price of a trap goes up 10% with it.
## Everything else that changes his pay is a line on his payslip (see RunState.payslip).
const WAGE := 70                 # his first pay
const RAISE := 0.10

# --- The nine couriers -----------------------------------------------------
## Every pairing of how well off his family is with how ambitious he is. Retiring one marks it off. The one with
## both, a Dreamer with a Trust Fund, is the strongest there is, and retiring him unlocks the next profession.
## `buys` is how good a parcel looks to him next to what it's worth, and `doors` is how often he takes the door that
## looks cheaper. So you can steer a Lazy one, and nobody can steer a Dreamer.
const WEALTH := [
	{"name": "Poverty", "does": "Nothing but his pay.", "start": 1, "every": 1, "buys": 1.0},
	{"name": "Upper Middle Class", "does": "Double the money to start with.", "start": 2, "every": 1, "buys": 1.3},
	{"name": "Trust Fund", "does": "Double the money, every try. Buys any parcel he fancies.", "start": 2, "every": 2, "buys": 2.0},
]
const AMBITION := [
	{"name": "Lazy", "does": "Nearly always takes the easy door.", "speed": 1.0, "doors": 0.9},
	{"name": "Driven", "does": "Usually takes the easy door.", "speed": 1.5, "doors": 0.75},
	{"name": "Dreamer", "does": "Doesn't look where he's going.", "speed": 2.0, "doors": 0.5},
]
## What the Company gives you to spend on each of them before the first try: [wealth][ambition]. You get more for a
## richer one. You don't for a quicker one, because he brings no more money in for anybody to take.
const BUDGET := [[204, 204, 204], [325, 325, 325], [335, 335, 335]]

# --- Financial stress ------------------------------------------------------
## Taking everything he has takes years off him as well, and the quicker you do it the more it takes: [seconds since he came in, years].
## It's what makes doing well quicker: of the runs you win, the third where you took most off him take 28% less watching than
## the third where you took least. At 3, 2 and 1 it was 8%.
const STRESS := [[30.0, 5], [45.0, 3], [60.0, 1]]

## The floors, from the bottom up. `toll` is what its paywall costs (the code calls it the gate). `note` is the
## banknote the floor is printed on, and `rung` is how well off you are if that's the floor you live on.
const STAKES := [
	{"note": 1, "rung": "Scraping By", "toll": 75},
	{"note": 5, "rung": "Getting By", "toll": 95},
	{"note": 20, "rung": "Doing All Right", "toll": 120},
	{"note": 50, "rung": "Comfortable", "toll": 145},
	{"note": 100, "rung": "Well Off", "toll": 190},
]
## Who works there: the doors that are shut for good, and the one rule. The Office is always first
## and the Executive Suite always last. You choose the order of the ones between.
const DEPTS := [
	{"name": "The Office", "shut": [], "rule": "", "rule_name": "", "rule_text": ""},
	{"name": "The Archive", "shut": [Vector2i(4, 5)],
		"rule": "blind", "rule_name": "Tall shelves", "rule_text": "He can't see what's in the next room, so he picks doors blind."},
	{"name": "The Server Room", "shut": [Vector2i(0, 1)],
		"rule": "badge", "rule_name": "Badge readers", "rule_text": "Every door charges him 3 coins."},
	{"name": "The Showroom", "shut": [],
		"rule": "gift", "rule_name": "Free gifts", "rule_text": "Two rooms have a gift worth 10 coins. He'll go out of his way for one."},
	{"name": "The Executive Suite", "shut": [Vector2i(1, 2), Vector2i(3, 6)],
		"rule": "carpet", "rule_name": "Thick carpet", "rule_text": "The carpet slows him down. This is the last paywall. There's nothing above it."},
]
## What each room is, by department and then by room: its name, its name in a sentence, and the one big thing in it
## (see RoomThings). He comes in by the first and the paywall's in the last, and they've got their things already.
## The lift's always in the middle, because it goes straight up. It's out of order.
const ROOMS_ON := [
	[{}, {"name": "Canteen", "the": "the canteen", "thing": "hatch"}, {"name": "Cloakroom", "the": "the cloakroom", "thing": "coats"}, {"name": "Post Room", "the": "the post room", "thing": "pigeonholes"}, {"name": "The Lift", "the": "the lift", "thing": "lift"}, {"name": "The Boss", "the": "the boss's office", "thing": "door"}, {"name": "Boiler Room", "the": "the boiler room", "thing": "boiler"}, {"name": "Accounts", "the": "Accounts", "thing": "safe"}, {}],
	[{}, {"name": "Dead Letters", "the": "Dead Letters", "thing": "pigeonholes"}, {"name": "Reading Room", "the": "the reading room", "thing": "table"}, {"name": "Microfilm", "the": "Microfilm", "thing": "reels"}, {"name": "The Lift", "the": "the lift", "thing": "lift"}, {"name": "Secrets", "the": "Secrets", "thing": "safe"}, {"name": "Incinerator", "the": "the incinerator", "thing": "boiler"}, {"name": "Lost Property", "the": "Lost Property", "thing": "coats"}, {}],
	[{}, {"name": "Cooling", "the": "Cooling", "thing": "fan"}, {"name": "Tapes", "the": "the tape room", "thing": "reels"}, {"name": "Help Desk", "the": "the help desk", "thing": "hatch"}, {"name": "The Lift", "the": "the lift", "thing": "lift"}, {"name": "The Mainframe", "the": "the mainframe room", "thing": "mainframe"}, {"name": "The Engine", "the": "the engine room", "thing": "boiler"}, {"name": "Passwords", "the": "Passwords", "thing": "safe"}, {}],
	[{}, {"name": "The Car", "the": "the car showroom", "thing": "car"}, {"name": "The Piano", "the": "the piano room", "thing": "piano"}, {"name": "Fitting Rooms", "the": "the fitting rooms", "thing": "coats"}, {"name": "The Lift", "the": "the lift", "thing": "lift"}, {"name": "Returns", "the": "Returns", "thing": "pigeonholes"}, {"name": "The Café", "the": "the café", "thing": "hatch"}, {"name": "Takings", "the": "Takings", "thing": "safe"}, {}],
	[{}, {"name": "Boardroom", "the": "the boardroom", "thing": "table"}, {"name": "The Fish", "the": "the fish room", "thing": "tank"}, {"name": "The Bar", "the": "the bar", "thing": "hatch"}, {"name": "The Lift", "the": "the lift", "thing": "lift"}, {"name": "The Chairman", "the": "the chairman's office", "thing": "door"}, {"name": "The Founder", "the": "the founder's corner", "thing": "statue"}, {"name": "The Vault", "the": "the vault", "thing": "safe"}, {}],
]
const BADGE_FEE := 3
const GIFT_ROOMS := [2, 6]
const GIFT_COINS := 10
const GIFT_PULL := 0.9           # how often he picks the door that leads to a gift
const CARPET := 0.9

# --- The scratch card ------------------------------------------------------
const CARD_FROM := 2             # he has to have got this many rooms before he finds one
const CARD_ODDS := 0.5           # how often there's one in his jacket when he goes broke
const CARD_WIN := 0.35           # how often it wins
const CARD_TEASE := 0.6          # how often a losing card matches the first two
const CARD_PRIZE := 0.3          # what it pays, as a share of what he came in with
const CARD_SHOWS := [1.2, 2.2, 4.0]      # when each panel is uncovered
const CARD_TIME := 5.2
const CARD_THINGS := ["bike", "pan", "keys", "scissors", "mug"]

# --- The press -------------------------------------------------------------
const PRESS_COST := 20           # the first note you put back under the press
const PRESS_RISE := 1.45         # and how much dearer each one after it gets, all run
const PRESS_ODDS := [0.5, 0.3, 0.1]      # common to rare, rare to epic, epic to legendary
const MERGER_ODDS := 0.6         # when you hold both halves, how often a draw has the merger in it

# --- A floor ---------------------------------------------------------------
const ROOMS := 5                 # rooms on any route
const ROOM_W := 312.0            # 52 to a metre
const START_X := 64.0            # where the first room begins
const CLOSING := 90.0            # seconds until the building shuts and he has to go home
const CLOSING_SOON := 10.0       # with this long left somebody rings a bell...
const CLOSING_SPEED := 1.35      # ...and he runs for it
const AGAIN := 12.0              # how much longer they stay open if he's sent to the Back of the Queue
const COOLING_DOORS := 2         # the cooling-off period: until he's through this many doors...
const COOLING := 0.5             # ...nothing can take him below this share of what he came in with
const DOOR_TIME := 2.3           # seconds to pry a door open
const DOOR_LUCK := [0.6, 1.7]    # some days a door sticks
const PAY_FIRST := 0.24          # seconds before his first coin goes in the gate
const PAY_FAST := 0.08           # and between coins once he's got going
const PAY_WITHIN := 4.0          # but the whole lot goes in about this fast, however much he's got
const PAY_LAST := [[12, 0.14], [9, 0.2], [6, 0.3], [3, 0.5]]      # with this many left to go, he slows to this

# --- The subject -----------------------------------------------------------
const WALK_SPEED := 76.0
const DESPERATE_AT := 10         # at this many coins they start to sprint
const DESPERATE_SPEED := 1.35
const PACE_YOUNG := 1.06         # he walks this much faster at 22
const PACE_OLD := 0.9           # and this much slower by 70
## Small things happen to him on the way, and they can turn the day round. MOMENT_ODDS is for each
## of these rooms. The number beside each one is the youngest he can be. What it's worth is a share of what he came in with.
const MOMENT_ODDS := 0.7
const MOMENT_ROOMS := [2, 3]     # never before he's well in, so there's something left to play for
const MOMENTS := {"chat": 0, "sofa": 0, "snack": 0, "pocket": 0, "knack": 30, "nap": 52}
const SOFA := [0.1, 0.3]         # what's down the back of it
const POCKET := 0.08             # what he loses through the hole before he notices
const SNACK := 0.1               # what crisps cost these days...
const SNACK_PACE := 1.35         # ...and how much faster he goes on them

const DASH_SPEED := 340.0
const DASH_TIME := 0.34
const DASH_COOLDOWN := 5.0
const DASH_SKILL := 0.85         # chance they react to a stamp in time
const HUSTLE_TIME := 2.4
const HUSTLE_COOLDOWN := 13.0
const HUSTLE_COIN_EVERY := 0.3
const HUSTLE_DEBT_PER_SEC := 5.0
const STRIKE_TIME := 6.0
const STRIKE_COOLDOWN := 12.0

# --- The tools -------------------------------------------------------------
const SUB_EVERY := 0.44          # Subscription: 1 coin this often
const BILL_FROM := 4             # Surprise Bill: coins per slam, and you never know which
const BILL_TO := 24
const BILL_AMOUNT := 14          # the middle of that
const BILL_FINAL := 0.1         # how often it's a Final Demand
const BILL_FINAL_TIMES := 3      # and how many times bigger that is
const BILL_EVERY := 3.2
const BILL_WINDUP := 0.75        # the warning before it lands
const BILL_HALF_WIDTH := 44.0
const COLLECTOR_AMOUNT := 2
const COLLECTOR_EVERY := 1.3
const DESK_TIME := 6.0           # Paperwork: seconds he sits there filling it in. Red Tape doubles it
const DESK_AT := 0.42            # how far across a room he is when he's called over to the desk
const DEBT_PER_SEC := 1.5
const DEBT_BONUS := 0.1          # how much bigger Debt makes every charge
const DEBT_CURVE := 0.75         # below 1, each new point of Debt matters a little less than the last

const CAMERA_AMOUNT := 10        # Speed Camera: coins at an ordinary walk. Twice as fast is twice the fine
const TAX_SHARE := 0.15          # Income Tax: how much of what he's holding
const LATE_EVERY := 2.0          # Late Fee: a coin for every this many seconds since he came in
const SHIFT := 12.0              # Time Clock: seconds he has to have been in the room before he can go
const RECORDS_SHARE := 0.5       # Old Records: how much of everything he's lost so far
const SALE_AMOUNT := 12          # Flash Sale: what he spends...
const SALE_STOP := 1.5           # ...while he stands there getting it out
const CONTRACT_AMOUNT := 12      # Non-Compete: what signing it costs him
const SPUN_SPEED := 300.0        # Revolving Door: how fast it puts him back where he came in
## How far across the room each of the ones that go off once goes off.
const SPRINGS := {"tax": 0.14, "late": 0.20, "contract": 0.10, "records": 0.26, "sale": 0.34, "algorithm": 0.46, "camera": 0.66, "revolve": 0.80}

const PARKING := 8               # Parking Fine: coins at the door
const WET_TIME := 4.0            # Wet Floor: seconds of watching his step...
const WET_SLOW := 0.6            # ...at this speed
const STAMPS := 10               # Loyalty Card: every charge that fills one takes double
const SURVEY := 6.0              # Exit Survey: seconds
const BRANCH_RENT := 6           # what each trap costs you every attempt once you have Branch Offices
const BRANCH_GRIP := 0.2         # how strong a trap is in the room next door, for each Branch Offices
const WAITING := 30.0            # Your Call Is Important: seconds in the building before it starts
const FASTER := 2.0              # and how much faster the clock runs then. Sleepless Nights runs it this fast too
const SHRINK := 15               # Inflation: coins on the paywall every time he fails to get through it
const ROCK_BOTTOM := 40          # Rock Bottom: when he's down to this many coins
const GLOBAL_GRIP := 0.5         # and anywhere at all, with Going Global

## The last figure of a number says which trap it is: 1 to 9 are these, in order, and a 0 is the floor's own.
const TOOL_ORDER: Array[String] = ["subscription", "bill", "collector", "paperwork", "loan", "camera", "tax", "revolve", "late"]
const SPECIALS: Array[String] = ["clock", "records", "algorithm", "sale", "contract"]      # one for each of DEPTS
## `price` is what it costs on his first try. It goes up 10% a try, as his pay does.
## `tip` is how it gets on with the others. `best` is what the legendary one is called, and `best_does` is what it does instead.
## `more` is what a rare and an epic one add to `does`, if it isn't just twice and three times as strong.
const TOOLS := {
	"subscription": {"name": "Subscription", "price": 84, "does": "Eats his coins for as long as he's in the room.", "tip": "Looks cheap. Best where something keeps him waiting",
		"best": "Lifetime Membership", "best_does": "Twice as fast, and it goes on eating his coins wherever he goes."},
	"bill": {"name": "Surprise Bill", "price": 102, "does": "Slams down for 4 to 24 coins. Once in a while, a lot more.", "tip": "Looks dear, so he'll go round it if he can",
		"best": "Final Demand", "best_does": "Every slam is a Final Demand, for 12 to 72 coins, and he can't dodge it."},
	"collector": {"name": "Debt Collector", "price": 90, "does": "Calls about the money. Takes 2 coins a go, and the cord reaches into the next room.", "tip": "Looks dear. Takes his Side Hustle money",
		"best": "Head Office", "best_does": "Three times the coins, and the cord reaches wherever he goes."},
	"paperwork": {"name": "Paperwork", "price": 72, "does": "He has to sit down and fill it in, which takes him 6 seconds.", "tip": "Looks cheap. Nobody can Dash sitting down",
		"best": "Terms and Conditions", "best_does": "He reads every word. It takes him half a minute."},
	"loan": {"name": "Loan Offer", "price": 66, "does": "The longer he's in the room, the more every trap takes from then on.", "tip": "Looks cheap. Put it early",
		"best": "Mortgage", "best_does": "It adds up five times as fast."},
	"camera": {"name": "Speed Camera", "price": 84, "does": "Fines him 10 coins at an ordinary walk. The faster he goes, the bigger the fine.", "tip": "Looks like nothing. Best against a Dreamer",
		"best": "Average Speed Check", "best_does": "The fine is five times as big."},
	"tax": {"name": "Income Tax", "price": 108, "does": "Takes 15% of everything he's got as he walks in.", "tip": "Looks dear. Best while he's still got it",
		"best": "Wealth Tax", "best_does": "Takes 60% of everything he's got.", "more": ["", " This one takes 30%.", " This one takes 45%."]},
	"revolve": {"name": "Revolving Door", "price": 60, "does": "Puts him back where he came in, so he has to cross the room again.", "tip": "Looks cheap. The rest all get another go",
		"best": "Merry-Go-Round", "best_does": "Puts him back five times.", "more": ["", " This one does it twice.", " This one does it three times."]},
	"late": {"name": "Late Fee", "price": 60, "does": "Takes a coin for every 2 seconds since he came into the building.", "tip": "Looks cheap. Put it after whatever slows him down",
		"best": "Final Notice", "best_does": "Takes two coins for every second since he came into the building.", "more": ["", " This one takes two.", " This one takes three."]},

	"clock": {"name": "Time Clock", "price": 66, "does": "He can't leave the room until he's been in it for 12 seconds.", "tip": "Looks cheap. It's still 12 seconds", "floor": "The Office",
		"best": "Double Shift", "best_does": "He can't leave the room until he's been in it for 48 seconds.", "more": ["", " This one makes it 24.", " This one makes it 36."]},
	"records": {"name": "Old Records", "price": 66, "does": "Charges him again for half of everything he's lost since he came in.", "tip": "Looks dear. Put it late, after all the others", "floor": "The Archive",
		"best": "Permanent Record", "best_does": "Charges him again for everything he's lost since he came in, twice.", "more": ["", " This one charges all of it.", " This one charges it one and a half times."]},
	"algorithm": {"name": "The Algorithm", "price": 84, "does": "Finds the biggest single charge he's had so far, and charges him that again.", "tip": "Looks dear. Put it after a Surprise Bill", "floor": "The Server Room",
		"best": "Machine Learning", "best_does": "Finds the biggest single charge he's had so far, and charges him four times that.", "more": ["", " This one charges it twice.", " This one charges it three times."]},
	"sale": {"name": "Flash Sale", "price": 72, "does": "He nearly always picks the door that leads to it, and he spends 12 coins there.", "tip": "Put it in your worst room", "floor": "The Showroom",
		"best": "Everything Must Go", "best_does": "He nearly always picks the door that leads to it, and he spends 48 coins there.", "more": ["", " He spends 24 at this one.", " He spends 36 at this one."]},
	"contract": {"name": "Non-Compete", "price": 72, "does": "None of his power-ups work in the room, and signing it costs him 12 coins.", "tip": "Looks dear. The more he's got, the more it takes", "floor": "The Executive Suite",
		"best": "Golden Handcuffs", "best_does": "None of his power-ups work from then on, and signing it costs him 36 coins.", "more": ["", " This one costs him 24.", " This one costs him 36."]},
}

# --- The number generator --------------------------------------------------
## Before every attempt it runs HAND numbers from 000 to 999, and each number is a trap. How high it is says
## how good: GRADE_FROM is where each rarity starts. The last figure says which trap it is.
const HAND := 4
const GRADE_FROM := [0, 750, 940, 990]
const GRADE_STRENGTH := [1.0, 2.0, 3.0]        # and a legendary one has its own, below
const BEST_STRENGTH := {"subscription": 2.0, "bill": 1.0, "collector": 3.0, "paperwork": 5.0, "loan": 5.0, "camera": 5.0, "tax": 4.0, "revolve": 5.0, "late": 4.0, "clock": 4.0, "records": 4.0, "algorithm": 4.0, "sale": 4.0, "contract": 3.0}
const FIRST_HAND := [411, 232, 579, 114]       # what it runs the first time anybody plays. Three of them are just affordable
const RERUN_COST := 10           # running it again the same day...
const RERUN_RISE := 1.5          # ...and how much dearer each go gets, until tomorrow
## What he'd most like to shut off with a Strike, worst first.
const FIXED_TOOLS: Array[String] = ["clock", "paperwork", "revolve", "tax", "bill", "algorithm", "camera", "records", "late", "sale", "contract", "loan", "subscription"]

const MOVE_ORDER: Array[String] = ["dash", "insurance", "hustle", "strike"]
const MOVES := {
	"dash": {"name": "Dash", "does": "Dodges a Surprise Bill.", "but": "He can't do it sitting down to Paperwork."},
	"insurance": {"name": "Insurance", "does": "Pays the first Surprise Bill that hits him in every room.", "but": "It doesn't cover a Final Demand."},
	"hustle": {"name": "Side Hustle", "does": "He stops to earn some coins and pay off some Debt.", "but": "A Debt Collector takes his wages."},
	"strike": {"name": "Strike", "does": "Shuts off one trap for 6 seconds.", "but": "He can't afford one while he's in Debt."},
}

## Each of the nine as one number, 0 to 8, which is how Records remembers them.
static func courier(wealth: int, ambition: int) -> int: return wealth * 3 + ambition

## His pay after this many raises.
static func wage(raises: int) -> int: return roundi(WAGE * pow(1.0 + RAISE, raises))

static func kind_of(n: int, dept: int) -> String: return SPECIALS[dept] if n % 10 == 0 else TOOL_ORDER[n % 10 - 1]
static func grade_of(n: int) -> int:
	for g in range(3, 0, -1): if n >= GRADE_FROM[g]: return g
	return 0
static func strength(kind: String, grade: int) -> float: return BEST_STRENGTH[kind] if grade >= 3 else GRADE_STRENGTH[grade]
static func tool_name(kind: String, grade := 0) -> String: return TOOLS[kind].best if grade >= 3 else TOOLS[kind].name
static func tool_does(kind: String, grade := 0) -> String:
	if grade >= 3: return TOOLS[kind].best_does
	return TOOLS[kind].does + TOOLS[kind].get("more", ["", " This one is twice as strong.", " This one is three times as strong."])[grade]

## What a trap costs on this try. It goes up 10% a try, to the nearest coin, and it's the same however many you own.
static func price(kind: String, attempt: int, discount := 0) -> int:
	return roundi(TOOLS[kind].price * pow(1.0 + RAISE, attempt - 1) * (1.0 - 0.1 * discount))

static func toll_for(floor_no: int, yours: Dictionary) -> int:
	return STAKES[floor_no].toll + 20 * yours.get("toll", 0)

static func room_left(r: int) -> float: return START_X + r * ROOM_W
static func room_right(r: int) -> float: return START_X + (r + 1) * ROOM_W
