class_name Defs
extends RefCounted
## Every number and every piece of game text about tools and moves lives here.
## Change a value, press F5, and see what it does.

# --- The floor -------------------------------------------------------------
const ROOMS := 5
const SLOTS_PER_ROOM := 2
const ROOM_W := 208.0
const START_X := 64.0            # where room 1 begins
const DOOR_TIME := 3.4           # seconds to pry a door open
const TOLL := 30                 # coins the gate wants
const TOLL_INTERVAL := 0.27      # seconds per coin fed into the gate

# --- The subject -----------------------------------------------------------
const WALK_SPEED := 46.0
const DESPERATE_AT := 10         # at this many coins they start to sprint
const DESPERATE_SPEED := 1.35
const START_COINS := 84          # attempt 1
const BLOCK_START_COINS := 70       # the forked floor: they walk past only some of your tools
const BLOCK_COINS_PER_ATTEMPT := 2
const COINS_PER_ATTEMPT := 7    # added for every attempt after that

const DASH_SPEED := 300.0
const DASH_TIME := 0.32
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
const BILL_HALF_WIDTH := 34.0
const COLLECTOR_AMOUNT := 2
const COLLECTOR_EVERY := 2.0
const PAPER_SLOW := 0.5         # walking and prying speed inside Paperwork
const DEBT_PER_SEC := 1.0
const DEBT_BONUS := 0.065         # each point of Debt makes charges this much bigger

const START_STOCK := {"subscription": 1, "bill": 1, "collector": 1, "paperwork": 1, "loan": 1}
const BLOCK_START_STOCK := {"subscription": 2, "bill": 2, "collector": 1, "paperwork": 2, "loan": 1}
const TOOL_ORDER: Array[String] = ["subscription", "bill", "collector", "paperwork", "loan"]
const TOOLS := {
	"subscription": {"name": "Subscription", "does": "Keeps draining coins while they're in the room.", "tip": "Stops a Side Hustle"},
	"bill": {"name": "Surprise Bill", "does": "Slams down for 9 coins every few seconds.", "tip": "Breaks Insurance"},
	"collector": {"name": "Debt Collector", "does": "Takes 2 coins a hit. Follows into the next room.", "tip": "Breaks a Strike"},
	"paperwork": {"name": "Paperwork", "does": "Slows them down in this room.", "tip": "Stops a Dash"},
	"loan": {"name": "Loan Offer", "does": "Adds Debt. Every later charge gets bigger.", "tip": "Put it early"},
}
const FIXED_TOOLS: Array[String] = ["paperwork", "bill", "loan", "subscription"]

const MOVE_ORDER: Array[String] = ["dash", "insurance", "hustle", "strike"]
const MOVES := {
	"dash": {"name": "Dash", "does": "Dodges a Surprise Bill.", "beaten_by": "paperwork"},
	"insurance": {"name": "Insurance", "does": "Covers small charges for a while.", "beaten_by": "bill"},
	"hustle": {"name": "Side Hustle", "does": "Stops to earn coins and clear Debt.", "beaten_by": "subscription"},
	"strike": {"name": "Strike", "does": "Shuts off one tool for 6 seconds.", "beaten_by": "collector"},
}

static func move_count(attempt: int) -> int:
	if attempt <= 1: return 1
	if attempt <= 3: return 2
	if attempt <= 6: return 3
	return 4

## Which moves the subject brings to an attempt. Attempt 1 is always just Dash.
static func moves_for(attempt: int, rng: RandomNumberGenerator) -> Array[String]:
	var pool := MOVE_ORDER.duplicate()
	var out: Array[String] = []
	if attempt <= 1:
		out.append("dash")
		return out
	while out.size() < move_count(attempt):
		out.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
	return out

static func room_left(r: int) -> float: return START_X + r * ROOM_W
static func room_right(r: int) -> float: return START_X + (r + 1) * ROOM_W
static func slot_x(r: int, s: int) -> float: return room_left(r) + ROOM_W * (0.30 if s == 0 else 0.70)
