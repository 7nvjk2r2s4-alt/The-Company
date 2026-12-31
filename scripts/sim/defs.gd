class_name Defs
extends RefCounted
## Every number and every piece of game text about the run, tools and moves lives here.
## Power-ups have their own list in power_ups.gd. Change a value, press F5, and see what it does.

# --- The run ---------------------------------------------------------------
const START_AGE := 22
const END_AGE := 70              # if he hasn't reached the top by now, you win
const LATER_EACH_WIN := 2        # and every time you do, the retirement age goes up by this
const LATEST_AGE := 80
const YEAR := 15.0               # a year of his life goes by in this many seconds. The clock only runs while he's in the building
const START_MONEY := 170         # what you can spend before the first attempt

## The floors, from the bottom up. `toll` is what its paywall costs (the code calls it the gate). `step` is
## how much dearer every trap you own makes the next one. `note` is the banknote the floor is printed on, and
## `rung` is how well off you are if that's the floor you live on.
const STAKES := [
	{"note": 1, "rung": "Scraping By", "toll": 75, "step": 22},
	{"note": 5, "rung": "Getting By", "toll": 125, "step": 22},
	{"note": 20, "rung": "Doing All Right", "toll": 165, "step": 27},
	{"note": 50, "rung": "Comfortable", "toll": 215, "step": 33},
	{"note": 100, "rung": "Well Off", "toll": 300, "step": 40},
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
const START_COINS := 70          # attempt 1
const COINS_PER_ATTEMPT := 21    # added for every attempt after that
const COINS_GROWTH := 1.1         # and this much more each time, so late attempts get serious

const PACE_YOUNG := 1.06         # he walks this much faster at 22
const PACE_OLD := 0.9           # and this much slower by 70
## Small things happen to him on the way, and they can turn the day round. MOMENT_ODDS is for each
## of these rooms. The number beside each one is the youngest he can be. What it's worth is a share of what he came in with.
const MOMENT_ODDS := 0.7
const MOMENT_ROOMS := [2, 3]     # never before he's well in, so there's something left to play for
const MOMENTS := {"chat": 0, "sofa": 0, "snack": 0, "pocket": 0, "knack": 30, "nap": 52}
const SOFA := [0.15, 0.4]        # what's down the back of it
const POCKET := 0.3              # what he loses through the hole before he notices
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
const DEBT_PER_SEC := 1.12
const DEBT_BONUS := 0.1          # how much bigger Debt makes every charge
const DEBT_CURVE := 0.75         # below 1, each new point of Debt matters a little less than the last

const PARKING := 8               # Parking Fine: coins at the door
const WET_TIME := 4.0            # Wet Floor: seconds of watching his step...
const WET_SLOW := 0.6            # ...at this speed
const STAMPS := 10               # Loyalty Card: every charge that fills one takes double
const SURVEY := 6.0              # Exit Survey: seconds
const BRANCH_RENT := 2           # what each trap costs you every attempt once you have Branch Offices
const BRANCH_GRIP := 0.25        # how strong a trap is in the room next door, for each Branch Offices
const WAITING := 30.0            # Your Call Is Important: seconds in the building before it starts
const FASTER := 2.0              # and how much faster the clock runs then. Sleepless Nights runs it this fast too
const SHRINK := 15               # Inflation: coins on the paywall every time he fails to get through it
const GLOBAL_GRIP := 0.5         # and anywhere at all, with Going Global

const TOOL_ORDER: Array[String] = ["subscription", "bill", "collector", "paperwork", "loan"]
## `tip` is how it gets on with the others. `best` is what the legendary one is called, and `best_does` is what it does instead.
const TOOLS := {
	"subscription": {"name": "Subscription", "price": 14, "does": "Eats his coins for as long as he's in the room.", "tip": "Best where something keeps him waiting",
		"best": "Lifetime Membership", "best_does": "Twice as fast, and it goes on eating his coins wherever he goes."},
	"bill": {"name": "Surprise Bill", "price": 18, "does": "Slams down for 4 to 24 coins. Once in a while, a lot more.", "tip": "He can Dash clear, unless he's sitting down",
		"best": "Final Demand", "best_does": "Every slam is a Final Demand, for 12 to 72 coins, and he can't dodge it."},
	"collector": {"name": "Debt Collector", "price": 16, "does": "Calls about the money. Takes 2 coins a go, and the cord reaches into the next room.", "tip": "Takes his Side Hustle money",
		"best": "Head Office", "best_does": "Three times the coins, and the cord reaches wherever he goes."},
	"paperwork": {"name": "Paperwork", "price": 10, "does": "He has to sit down and fill it in, which takes him 6 seconds.", "tip": "He can't Dash from a chair",
		"best": "Terms and Conditions", "best_does": "He reads every word. It takes him half a minute."},
	"loan": {"name": "Loan Offer", "price": 12, "does": "The longer he's in the room, the more every trap takes from then on.", "tip": "Put it early. And nobody in Debt can afford a Strike",
		"best": "Mortgage", "best_does": "It adds up five times as fast."},
}

# --- The number generator --------------------------------------------------
## Before every attempt it runs HAND numbers from 000 to 999, and each number is a trap. How high it is says
## how good: GRADE_FROM is where each rarity starts. The last digit says which of the five it is.
const HAND := 4
const GRADE_FROM := [0, 750, 940, 990]
const GRADE_STRENGTH := [1.0, 2.0, 3.0]        # and a legendary one has its own, below
const BEST_STRENGTH := {"subscription": 2.0, "bill": 1.0, "collector": 3.0, "paperwork": 5.0, "loan": 5.0}
const FIRST_HAND := [410, 236, 582, 118]       # what it runs the first time anybody plays
const RERUN_COST := 10           # running it again the same day...
const RERUN_RISE := 1.5          # ...and how much dearer each go gets, until tomorrow
const FIXED_TOOLS: Array[String] = ["paperwork", "bill", "loan", "subscription"]

const MOVE_ORDER: Array[String] = ["dash", "insurance", "hustle", "strike"]
const MOVES := {
	"dash": {"name": "Dash", "does": "Dodges a Surprise Bill.", "but": "He can't do it sitting down to Paperwork."},
	"insurance": {"name": "Insurance", "does": "Pays the first Surprise Bill that hits him in every room.", "but": "It doesn't cover a Final Demand."},
	"hustle": {"name": "Side Hustle", "does": "He stops to earn some coins and pay off some Debt.", "but": "A Debt Collector takes his wages."},
	"strike": {"name": "Strike", "does": "Shuts off one trap for 6 seconds.", "but": "He can't afford one while he's in Debt."},
}

static func retire_at(wins: int) -> int: return mini(END_AGE + LATER_EACH_WIN * wins, LATEST_AGE)
static func coins_for(attempt: int) -> int: return START_COINS + COINS_PER_ATTEMPT * (attempt - 1) + int(COINS_GROWTH * (attempt - 1) * (attempt - 1))

static func kind_of(n: int) -> String: return TOOL_ORDER[n % TOOL_ORDER.size()]
static func grade_of(n: int) -> int:
	for g in range(3, 0, -1): if n >= GRADE_FROM[g]: return g
	return 0
static func strength(kind: String, grade: int) -> float: return BEST_STRENGTH[kind] if grade >= 3 else GRADE_STRENGTH[grade]
static func tool_name(kind: String, grade := 0) -> String: return TOOLS[kind].best if grade >= 3 else TOOLS[kind].name
static func tool_does(kind: String, grade := 0) -> String:
	if grade >= 3: return TOOLS[kind].best_does
	return TOOLS[kind].does + ["", " This one is twice as strong.", " This one is three times as strong."][grade]

## What one more tool costs when you already own some. Because the rise is the same for every
## kind, the order you buy and sell in never makes or loses money.
static func price(kind: String, owned: int, floor_no: int, discount := 0) -> int:
	return TOOLS[kind].price + (STAKES[floor_no].step - 3 * discount) * owned

static func toll_for(floor_no: int, yours: Dictionary) -> int:
	return STAKES[floor_no].toll + 15 * yours.get("toll", 0)

static func room_left(r: int) -> float: return START_X + r * ROOM_W
static func room_right(r: int) -> float: return START_X + (r + 1) * ROOM_W
