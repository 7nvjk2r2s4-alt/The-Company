class_name FloorPlan
extends RefCounted
## Which rooms a floor has, which doors join them, and how many tools fit in each.
## Every way through crosses five rooms, so both floors play for about the same time.

const LOOK_TIME := 1.1       # seconds they spend choosing at a fork
const SENSE := 0.75          # how often they pick the door that looks cheaper

## How expensive each tool looks through a doorway.
const LOOKS := {"subscription": 9.0, "bill": 14.0, "collector": 11.0, "paperwork": 5.0, "loan": 5.0}

var id := ""
var exits: Array = []        # room -> rooms you can reach from it
var slots: Array[int] = []   # room -> how many tools fit
var grid: Array[Vector2i] = []
var stock := {}              # the tools you own on attempt 1
var start_coins := 84
var coins_per_attempt := 7

## Five rooms in a row. Used by the side view.
static func line() -> FloorPlan:
	var p := FloorPlan.new()
	p.id = "line"
	for r in Defs.ROOMS:
		p.exits.append([r + 1] if r < Defs.ROOMS - 1 else [])
		p.slots.append(2)
		p.grid.append(Vector2i(r, 0))
	p.stock = Defs.START_STOCK
	p.start_coins = Defs.START_COINS
	p.coins_per_attempt = Defs.COINS_PER_ATTEMPT
	return p

## A 3 by 3 block. They start in one corner and the gate is in the opposite one.
static func block() -> FloorPlan:
	var p := FloorPlan.new()
	p.id = "block"
	for y in 3:
		for x in 3:
			var out := []
			if x < 2: out.append(y * 3 + x + 1)
			if y < 2: out.append((y + 1) * 3 + x)
			p.exits.append(out)
			p.slots.append(1 if (x + y == 0 or x + y == 4) else 2)
			p.grid.append(Vector2i(x, y))
	p.stock = Defs.BLOCK_START_STOCK
	p.start_coins = Defs.BLOCK_START_COINS
	p.coins_per_attempt = Defs.BLOCK_COINS_PER_ATTEMPT
	return p

func coins_for(attempt: int) -> int: return start_coins + coins_per_attempt * (attempt - 1)

func slot_count() -> int:
	var n := 0
	for s in slots: n += s
	return n

static func looks(layout: Array, cell: int) -> float:
	var sum := 0.0
	for t in layout:
		if t.room == cell and t.get("off", 0.0) <= 0.0: sum += LOOKS[t.kind]
	return sum

## The chance they take each exit of a room, given what they can see from the fork.
func exit_odds(layout: Array, cell: int) -> Array:
	var out: Array = exits[cell]
	if out.size() < 2: return [1.0]
	var a := looks(layout, out[0])
	var b := looks(layout, out[1])
	if is_equal_approx(a, b): return [0.5, 0.5]
	return [SENSE, 1.0 - SENSE] if a < b else [1.0 - SENSE, SENSE]

## The chance they pass through each room at all.
func room_odds(layout: Array) -> Array:
	var odds := []
	for i in exits.size(): odds.append(0.0)
	odds[0] = 1.0
	for cell in exits.size():      # rooms are numbered so that exits always lead to a higher number
		var each := exit_odds(layout, cell)
		for i in exits[cell].size(): odds[exits[cell][i]] += odds[cell] * each[i]
	return odds
