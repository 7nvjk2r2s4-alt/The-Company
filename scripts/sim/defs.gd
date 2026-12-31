class_name Defs
extends RefCounted
## Every number and every piece of game text about the run, tools and moves lives here.
## Power-ups have their own list in power_ups.gd. Change a value, press F5, and see what it does.

# --- The run ---------------------------------------------------------------
const START_AGE := 22
const END_AGE := 70              # keep him this long and you win
const LATER_EACH_WIN := 2        # and every time you do, the retirement age goes up by this
const LATEST_AGE := 80
const START_MONEY := 460         # what you can spend before the first attempt

## What each floor up is worth. `toll` is what its gate costs. `year` is what any failed attempt
## costs him there, and `hope` is how many more a Bait can add when he comes up just short.
## `wages` is the coins a right Hold puts in his packet, beside the years in WAGES. `step` is how much
## dearer every trap you own makes the next one. `note` is the banknote the floor is printed on.
const STAKES := [
	{"note": 1, "toll": 75, "year": 1, "hope": 5, "wages": 20, "step": 8},
	{"note": 5, "toll": 140, "year": 2, "hope": 6, "wages": 30, "step": 9},
	{"note": 20, "toll": 185, "year": 2, "hope": 7, "wages": 40, "step": 11},
	{"note": 50, "toll": 250, "year": 3, "hope": 8, "wages": 55, "step": 13},
	{"note": 100, "toll": 370, "year": 4, "hope": 11, "wages": 80, "step": 15},
]
## Years in his packet for a Hold that drops him after this many doors. He's paid by the room, and
## the last ones pay best. MORE_WAGES is for every door after that, if he's sent round again.
const WAGES := [0, 0, 1, 4, 8]
const MORE_WAGES := 2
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
		"rule": "carpet", "rule_name": "Thick carpet", "rule_text": "The carpet slows him down. This gate is the front desk, and there's nothing after it but outside."},
]
const BADGE_FEE := 3
const GIFT_ROOMS := [2, 6]
const GIFT_COINS := 10
const GIFT_PULL := 0.9           # how often he picks the door that leads to a gift
const CARPET := 0.9

# --- The call --------------------------------------------------------------
const WASTED_YEARS := 1          # a Bait he never got close enough to see
const CLIMB_YEARS := 2           # getting through a gate
const HOPE_CURVE := 2.0          # above 1, the last few coins cost him the most years
const HURRY := 1.12              # how much faster he walks when his packet is on the gate
const BORROW := 0.03             # and what he borrows on the strength of it, for every year that's in it, as a share of the toll
const STUFF_COST := 30           # putting a year in the packet yourself
const STUFF_RISE := 1.25         # and how much dearer each one after it gets, all run
const WHIP_ROUND := 5            # one coin in this many that you take, the people who work there put in his gate
const NEARLY := 0.9              # and once it's this full they find the rest between them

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
const CLOSING := 62.0            # seconds until the building shuts and he has to go home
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
const COINS_PER_ATTEMPT := 12    # added for every attempt after that
const COINS_GROWTH := 0.8         # and this much more each time, so late attempts get serious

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
const INSURE_TIME := 5.0
const INSURE_COOLDOWN := 11.0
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
const PAPER_SLOW := 0.5          # walking and prying speed inside Paperwork. Red Tape doubles the time it adds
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
const WAITING := 10.0            # Your Call Is Important: seconds of waiting he's paid a year for
const SHRINK := 15               # Shrinkflation: coins on the gate after every whip-round
const GLOBAL_GRIP := 0.34         # and anywhere at all, with Going Global

const TOOL_ORDER: Array[String] = ["subscription", "bill", "collector", "paperwork", "loan"]
const TOOLS := {
	"subscription": {"name": "Subscription", "price": 14, "does": "Drains him for as long as he's in the room.", "tip": "Stops a Side Hustle"},
	"bill": {"name": "Surprise Bill", "price": 18, "does": "Slams down for 4 to 24 coins. Once in a while, a lot more.", "tip": "Breaks Insurance"},
	"collector": {"name": "Debt Collector", "price": 16, "does": "Takes 2 coins a go and follows him into the next room.", "tip": "Breaks a Strike"},
	"paperwork": {"name": "Paperwork", "price": 10, "does": "Slows him down while he's in the room.", "tip": "Stops a Dash"},
	"loan": {"name": "Loan Offer", "price": 12, "does": "Puts him in Debt. Every later charge gets bigger.", "tip": "Put it early"},
}
const FIXED_TOOLS: Array[String] = ["paperwork", "bill", "loan", "subscription"]

const MOVE_ORDER: Array[String] = ["dash", "insurance", "hustle", "strike"]
const MOVES := {
	"dash": {"name": "Dash", "does": "Dodges a Surprise Bill.", "beaten_by": "paperwork"},
	"insurance": {"name": "Insurance", "does": "Covers small charges for a while.", "beaten_by": "bill"},
	"hustle": {"name": "Side Hustle", "does": "He stops to earn coins and clear Debt.", "beaten_by": "subscription"},
	"strike": {"name": "Strike", "does": "Shuts off one trap for 6 seconds.", "beaten_by": "collector"},
}

## Years in his packet for getting through this many doors and no further.
static func pay_for(doors: int) -> int: return WAGES[mini(doors, WAGES.size() - 1)] + MORE_WAGES * maxi(0, doors - WAGES.size() + 1)
static func retire_at(wins: int) -> int: return mini(END_AGE + LATER_EACH_WIN * wins, LATEST_AGE)
static func coins_for(attempt: int) -> int: return START_COINS + COINS_PER_ATTEMPT * (attempt - 1) + int(COINS_GROWTH * (attempt - 1) * (attempt - 1))

## What one more tool costs when you already own some. Because the rise is the same for every
## kind, the order you buy and sell in never makes or loses money.
static func price(kind: String, owned: int, floor_no: int, discount := 0) -> int:
	return TOOLS[kind].price + (STAKES[floor_no].step - 2 * discount) * owned

static func toll_for(floor_no: int, yours: Dictionary) -> int:
	return STAKES[floor_no].toll + 15 * yours.get("toll", 0)

static func room_left(r: int) -> float: return START_X + r * ROOM_W
static func room_right(r: int) -> float: return START_X + (r + 1) * ROOM_W
