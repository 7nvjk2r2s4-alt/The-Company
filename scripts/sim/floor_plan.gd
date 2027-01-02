class_name FloorPlan
extends RefCounted
## A 3 by 3 block of rooms: which doors join them, which are locked for good, and how many
## tools fit in each. They start in room 0 and the gate is in room 8, five rooms away by any route.
## He can't miss those two, so there's only room for one trap in each. The rest have to go where he's got a choice.

const LOOK_TIME := 0.9       # seconds they spend choosing at a fork
const SENSE := 0.75          # how often he picks the door that looks cheaper, if nobody says who he is

## How expensive each trap looks through a doorway, and what one more of them really costs him, in coins (tests: 36 half-built
## floors, four rooms each). Where the two are far apart is where the fun is. Nobody notices a Subscription, nobody sees a Speed
## Camera till it flashes, and everybody's afraid of a stamp. So put the quiet ones behind one door and something loud behind the other.
const LOOKS := {"subscription": 4.0, "bill": 14.0, "collector": 11.0, "paperwork": 5.0, "loan": 5.0, "camera": 3.0, "tax": 10.0, "revolve": 5.0, "late": 5.0,
	"clock": 5.0, "records": 10.0, "algorithm": 9.0, "sale": 0.0, "contract": 9.0}
const COSTS := {"subscription": 15.0, "bill": 15.0, "collector": 18.0, "paperwork": 4.0, "loan": 7.0, "camera": 18.0, "tax": 26.0, "revolve": 5.0, "late": 13.0,
	"clock": 3.0, "records": 9.0, "algorithm": 11.0, "sale": 14.0, "contract": 13.0}

var exits: Array = []        # room -> rooms next to it on the way to the gate
var slots: Array[int] = []   # room -> how many tools fit
var grid: Array[Vector2i] = []
var locked: Array[Vector2i] = []      # doors shut for good, as (from, to)
var blind := false                    # he can't see ahead, so every fork is a coin toss
var gifts: Array = []                 # rooms with a free gift in them
var boxes: Array = []                 # and rooms with a parcel in them
var glasses := false                  # he's got his glasses on, so he goes by what they cost
var shun := ""                        # the kind of trap Bea's told him to keep away from

func _init(shut: Array = [], rule := "") -> void:
	blind = rule == "blind"
	if rule == "gift": gifts = Defs.GIFT_ROOMS.duplicate()
	for y in 3:
		for x in 3:
			var out := []
			if x < 2: out.append(y * 3 + x + 1)
			if y < 2: out.append((y + 1) * 3 + x)
			exits.append(out)
			slots.append(1 if (x + y == 0 or x + y == 4) else 3)
			grid.append(Vector2i(x, y))
	locked.assign(shut)

## The doors they can still use from a room.
func ways(cell: int) -> Array:
	return exits[cell].filter(func(to): return not locked.has(Vector2i(cell, to)))

## Rooms that share a wall, whether or not the door between them works.
func next_to(a: int, b: int) -> bool:
	return absi(grid[a].x - grid[b].x) + absi(grid[a].y - grid[b].y) == 1

## A door can be locked only while its room keeps another way on.
func can_lock(door: Vector2i) -> bool:
	return exits[door.x].has(door.y) and ways(door.x).size() > 1 and not locked.has(door)

static func looks(layout: Array, cell: int, by := LOOKS) -> float:
	var sum := 0.0
	for t in layout:
		if t.room == cell and t.get("off", 0.0) <= 0.0: sum += by[t.kind] * (1.0 + 0.5 * t.get("grade", 0))
	return sum

## Whether there's something in there he'll go out of his way for: a free gift, a parcel, or a Flash Sale.
func tempts(layout: Array, cell: int) -> bool:
	return gifts.has(cell) or boxes.has(cell) or layout.any(func(t): return t.kind == "sale" and t.room == cell and t.get("off", 0.0) <= 0.0)

func warned(layout: Array, cell: int) -> bool: return shun != "" and layout.any(func(t): return t.kind == shun and t.room == cell and t.get("off", 0.0) <= 0.0)

## The chance they take each open door of a room, given what they can see from the fork.
func exit_odds(layout: Array, cell: int, sense := SENSE) -> Array:
	var out := ways(cell)
	if out.size() < 2: return [1.0]
	if shun != "" and warned(layout, out[0]) != warned(layout, out[1]): return [0.0, 1.0] if warned(layout, out[0]) else [1.0, 0.0]
	if blind: return [0.5, 0.5]
	if tempts(layout, out[0]) != tempts(layout, out[1]):
		return [Defs.GIFT_PULL, 1.0 - Defs.GIFT_PULL] if tempts(layout, out[0]) else [1.0 - Defs.GIFT_PULL, Defs.GIFT_PULL]
	var a := looks(layout, out[0], COSTS if glasses else LOOKS)
	var b := looks(layout, out[1], COSTS if glasses else LOOKS)
	if is_equal_approx(a, b): return [0.5, 0.5]
	return [sense, 1.0 - sense] if a < b else [1.0 - sense, sense]

## The chance they pass through each room at all.
func room_odds(layout: Array, sense := SENSE) -> Array:
	var odds := []
	for i in exits.size(): odds.append(0.0)
	odds[0] = 1.0
	for cell in exits.size():      # rooms are numbered so that doors always lead to a higher number
		var each := exit_odds(layout, cell, sense)
		var out := ways(cell)
		for i in out.size(): odds[out[i]] += odds[cell] * each[i]
	return odds
