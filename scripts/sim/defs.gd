class_name Defs
extends RefCounted
## Every number and every piece of game text about the run, tools and moves lives here.
## Power-ups have their own list in power_ups.gd. Change a value, press F5, and see what it does.

# --- The run ---------------------------------------------------------------
const START_AGE := 22
const YEARS_PER_ATTEMPT := 3     # no longer a rule; goes when the new report screen lands
const END_AGE := 70              # keep him this long and you win
const START_MONEY := 336         # what you can spend before the first attempt
const PRICE_STEP := 8            # every tool you own makes the next one cost this much more

## Each floor: its name, what its gate costs, the doors that are shut for good, and its one rule.
## `year` is what any failed attempt costs him there. `hope` is how many more a Bait can add
## when he comes up just short. `bounty` is what the Company pays when you call Hold and he
## never reaches the gate. `note` is the banknote the floor is printed on.
const FLOORS := [
	{"name": "The Office", "note": 1, "toll": 60, "shut": [], "year": 1, "hope": 6, "bounty": 40,
		"rule": "", "rule_name": "", "rule_text": ""},
	{"name": "The Archive", "note": 5, "toll": 75, "shut": [Vector2i(4, 5)], "year": 2, "hope": 7, "bounty": 50,
		"rule": "blind", "rule_name": "Tall shelves", "rule_text": "He can't see what's in the next room, so he picks doors blind."},
	{"name": "The Server Room", "note": 20, "toll": 95, "shut": [Vector2i(0, 1)], "year": 2, "hope": 8, "bounty": 60,
		"rule": "badge", "rule_name": "Badge readers", "rule_text": "Every door charges him 3 coins."},
	{"name": "The Showroom", "note": 50, "toll": 120, "shut": [], "year": 3, "hope": 9, "bounty": 70,
		"rule": "gift", "rule_name": "Free gifts", "rule_text": "Two rooms have a gift worth 10 coins. He'll go out of his way for one."},
	{"name": "The Executive Suite", "note": 100, "toll": 150, "shut": [Vector2i(1, 2), Vector2i(3, 6)], "year": 4, "hope": 10, "bounty": 80,
		"rule": "carpet", "rule_name": "Thick carpet", "rule_text": "He walks a fifth slower. This gate is the front desk."},
]
const BADGE_FEE := 3
const GIFT_ROOMS := [2, 6]
const GIFT_COINS := 10
const GIFT_PULL := 0.9           # how often he picks the door that leads to a gift
const CARPET := 0.8

# --- The call --------------------------------------------------------------
const WASTED_YEARS := 1          # a Bait he never got close enough to see
const CLIMB_YEARS := 1           # getting through a gate
const HURRY := 1.15              # how much faster he walks when his post is on the gate

# --- The press -------------------------------------------------------------
const PRESS_COST := 20           # the first note you put back under the press
const PRESS_STEP := 15           # and how much more each one after it costs, all run
const PRESS_ODDS := [0.60, 0.35, 0.12]      # common to rare, rare to epic, epic to legendary
const PRESS_STREAK := 0.04       # added for every right call in a row
const PRESS_STREAK_MAX := 5

# --- A floor ---------------------------------------------------------------
const ROOMS := 5                 # rooms on any route
const ROOM_W := 312.0            # 52 to a metre
const START_X := 64.0            # where the first room begins
const DOOR_TIME := 2.8           # seconds to pry a door open
const TOLL_INTERVAL := 0.2       # seconds per coin fed into the gate

# --- The subject -----------------------------------------------------------
const WALK_SPEED := 66.0
const DESPERATE_AT := 10         # at this many coins they start to sprint
const DESPERATE_SPEED := 1.35
const START_COINS := 70          # attempt 1
const COINS_PER_ATTEMPT := 12    # added for every attempt after that
const COINS_GROWTH := 0.8         # and this much more each time, so late attempts get serious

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
const SUB_EVERY := 0.68          # Subscription: 1 coin this often
const BILL_AMOUNT := 9           # Surprise Bill: coins per slam
const BILL_EVERY := 3.6
const BILL_WINDUP := 0.75        # the warning before it lands
const BILL_HALF_WIDTH := 44.0
const COLLECTOR_AMOUNT := 2
const COLLECTOR_EVERY := 2.0
const PAPER_SLOW := 0.6          # walking and prying speed inside Paperwork
const DEBT_PER_SEC := 1.0
const DEBT_BONUS := 0.065        # each point of Debt makes charges this much bigger

const BRANCH_GRIP := 0.15        # how strong a trap is in the room next door, with Branch Offices
const GLOBAL_GRIP := 0.3         # and anywhere at all, with Going Global

const TOOL_ORDER: Array[String] = ["subscription", "bill", "collector", "paperwork", "loan"]
const TOOLS := {
	"subscription": {"name": "Subscription", "price": 14, "does": "Drains him for as long as he's in the room.", "tip": "Stops a Side Hustle"},
	"bill": {"name": "Surprise Bill", "price": 18, "does": "Slams down for 9 coins every few seconds.", "tip": "Breaks Insurance"},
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

static func coins_for(attempt: int) -> int: return START_COINS + COINS_PER_ATTEMPT * (attempt - 1) + int(COINS_GROWTH * (attempt - 1) * (attempt - 1))

## What one more tool costs when you already own some. Because the rise is the same for every
## kind, the order you buy and sell in never makes or loses money.
static func price(kind: String, owned: int) -> int:
	return TOOLS[kind].price + PRICE_STEP * owned

static func toll_for(floor_no: int, yours: Dictionary) -> int:
	return FLOORS[floor_no].toll + 15 * yours.get("toll", 0)

static func room_left(r: int) -> float: return START_X + r * ROOM_W
static func room_right(r: int) -> float: return START_X + (r + 1) * ROOM_W
