class_name FloorSim
extends RefCounted
## One attempt at one floor, with no drawing and no sound.
## The view reads this state and the `events` list. Tests run it with no window.

const STEP := 1.0 / 60.0

var brain: SubjectBrain
var plan: FloorPlan
var tools: Array[Dictionary] = []
var moves: Array[String] = []
var events: Array[Dictionary] = []

var t := 0.0
var x := 40.0
var vel := 0.0
var room := 0                    # how many rooms they have crossed, 0 to 4
var cell := 0                    # which room of the plan they are in
var next_cell := -1              # the door they have picked, or -1 at an undecided fork
var path: Array[int] = [0]
var look_t := 0.0
var room_time := 0.0
var coins := 0
var start_coins := 0
var debt := 0.0
var peak_debt := 0.0
var paid := 0
var slowed := false
var doors: Array[float] = []     # 0 = shut, 1 = open
var prying := false
var paying := false
var dash_t := 0.0
var dash_dir := 1
var insure_t := 0.0
var hustle_t := 0.0
var hustle_earned := 0
var recent_small := 0.0
var cooldowns := {"dash": 0.0, "insurance": 0.0, "hustle": 0.0, "strike": 0.0}
var over := false
var escaped := false
var at_gate_when_over := false

# For the report
var dodged := 0
var insured_coins := 0
var insurance_broken := 0
var debt_cleared := 0.0
var hustled := 0
var hustles_stopped := 0
var hustle_lost := 0          # earned mid-hustle, then taken by a Subscription
var strike_seconds := 0.0
var strikes_broken := 0

var _pay_t := 0.0
var _hustle_tick := 0.0

## layout is a list of {"kind": String, "room": int, "slot": int}
func setup(layout: Array, subject_moves: Array, coin_count: int, rng_seed: int, floor_plan: FloorPlan = null) -> void:
	plan = floor_plan if floor_plan else FloorPlan.line()
	brain = SubjectBrain.new()
	brain.rng.seed = rng_seed
	moves.assign(subject_moves)
	coins = coin_count
	start_coins = coin_count
	for r in Defs.ROOMS - 1: doors.append(0.0)
	_plan_next()
	for i in layout.size():
		var p: Dictionary = layout[i]
		tools.append({
			"woke": -9,
			"id": i, "kind": p.kind, "room": p.room, "slot": p.slot,
			"x": Defs.slot_x(p.room, p.slot), "t": 0.0, "state": "idle", "aim": 0.0,
			"slams": 0, "off": 0.0, "rem": 0.0, "taken": 0, "blocked": 0, "missed": 0,
			"fx": Defs.slot_x(p.room, p.slot), "following": false,
		})

func can(move: String) -> bool:
	return moves.has(move) and cooldowns[move] <= 0.0 and dash_t <= 0.0 and hustle_t <= 0.0 and not over

func looking() -> bool: return next_cell < 0 and room < Defs.ROOMS - 1 and x >= mid_x() - 0.6
func mid_x() -> float: return Defs.room_left(room) + Defs.ROOM_W * 0.5

func stop_x() -> float:
	if room < Defs.ROOMS - 1 and next_cell < 0: return mid_x()
	if room < Defs.ROOMS - 1 and doors[room] < 1.0: return Defs.room_right(room) - 18.0
	return gate_x()

func gate_x() -> float: return Defs.room_right(Defs.ROOMS - 1) - 30.0
func at_gate() -> bool: return room == Defs.ROOMS - 1 and x >= gate_x() - 1.0

func step() -> void:
	if over: return
	t += STEP
	room_time += STEP
	recent_small = maxf(0.0, recent_small - STEP)
	for k in cooldowns: cooldowns[k] = maxf(0.0, cooldowns[k] - STEP)

	slowed = false
	for tool in tools:
		if tool.kind == "paperwork" and _active(tool): slowed = true

	_act(brain.think(self))
	_move_room()
	_run_tools()
	if not over: _pay()

func _emit(type: String, data := {}) -> void:
	data["type"] = type
	events.append(data)

func _active(tool: Dictionary) -> bool:
	return tool.off <= 0.0 and tool.room == cell and x > Defs.START_X

func _act(act: Dictionary) -> void:
	vel = 0.0
	prying = false
	paying = false

	if act.dash != 0 and can("dash") and not slowed:
		cooldowns.dash = Defs.DASH_COOLDOWN
		dash_t = Defs.DASH_TIME
		dash_dir = act.dash
		_emit("dash", {"dir": dash_dir})
	if act.insure and can("insurance"):
		cooldowns.insurance = Defs.INSURE_COOLDOWN
		insure_t = Defs.INSURE_TIME
		_emit("insure")
	if act.hustle and can("hustle"):
		cooldowns.hustle = Defs.HUSTLE_COOLDOWN
		hustle_t = Defs.HUSTLE_TIME
		_hustle_tick = 0.0
		hustle_earned = 0
		_emit("hustle")
	if act.strike >= 0 and can("strike"):
		cooldowns.strike = Defs.STRIKE_COOLDOWN
		tools[act.strike].off = Defs.STRIKE_TIME
		tools[act.strike].state = "idle"
		_emit("strike", {"tool": act.strike})

	insure_t = maxf(0.0, insure_t - STEP)

	if dash_t > 0.0:
		dash_t -= STEP
		vel = Defs.DASH_SPEED * dash_dir
	elif hustle_t > 0.0:
		_hustle()
		return
	elif act.dir != 0:
		var speed := Defs.WALK_SPEED
		if slowed: speed *= Defs.PAPER_SLOW
		if coins <= Defs.DESPERATE_AT and not at_gate(): speed *= Defs.DESPERATE_SPEED
		vel = speed * act.dir

	var limit := stop_x()
	var floor_x := maxf(14.0, Defs.room_left(room) + 14.0) if room > 0 else 40.0
	x = clampf(x + vel * STEP, floor_x, limit)
	if x >= limit - 0.5 and dash_t <= 0.0 and act.dir > 0:
		vel = 0.0
		if at_gate(): paying = true
		elif next_cell < 0:
			if look_t == 0.0: _emit("look", {"options": plan.exits[cell]})
			look_t += STEP
			if look_t >= FloorPlan.LOOK_TIME:
				next_cell = brain.choose(self, plan.exits[cell])
				_emit("choose", {"cell": next_cell})
		else:
			prying = true
			doors[room] = minf(1.0, doors[room] + STEP / Defs.DOOR_TIME * (Defs.PAPER_SLOW if slowed else 1.0))
			if doors[room] >= 1.0: _emit("door", {"room": room})

func _hustle() -> void:
	hustle_t -= STEP
	for tool in tools:
		if tool.kind == "subscription" and _active(tool) and hustle_t < Defs.HUSTLE_TIME - 0.8:
			hustle_t = 0.0
			hustles_stopped += 1
			var lost := mini(hustle_earned, coins - 1)
			if lost > 0: _lose(tool, lost)
			hustled -= lost
			hustle_lost += lost
			_emit("hustle_stopped", {"tool": tool.id})
			return
	var before := debt
	debt = maxf(0.0, debt - Defs.HUSTLE_DEBT_PER_SEC * STEP)
	debt_cleared += before - debt
	_hustle_tick += STEP
	if _hustle_tick >= Defs.HUSTLE_COIN_EVERY:
		_hustle_tick -= Defs.HUSTLE_COIN_EVERY
		coins += 1
		hustled += 1
		hustle_earned += 1
		_emit("earn")

func _move_room() -> void:
	var r := clampi(int((x - Defs.START_X) / Defs.ROOM_W), 0, Defs.ROOMS - 1)
	if r > room:
		room = r
		room_time = 0.0
		cell = next_cell
		path.append(cell)
		_plan_next()
		_emit("room", {"room": r, "cell": cell})

func _plan_next() -> void:
	look_t = 0.0
	next_cell = plan.exits[cell][0] if plan.exits[cell].size() == 1 else -1

func _run_tools() -> void:
	var collector_near := false
	for tool in tools:
		if tool.kind == "collector" and tool.following: collector_near = true

	for tool in tools:
		if over: return
		if tool.off > 0.0:
			tool.off -= STEP
			strike_seconds += STEP
			if collector_near and tool.off < Defs.STRIKE_TIME - 1.0 and tool.off > 0.0:
				tool.off = 0.0
				strikes_broken += 1
				_emit("strike_broken", {"tool": tool.id})
			continue
		match tool.kind:
			"subscription":
				if _active(tool):
					tool.t += STEP
					if tool.t >= Defs.SUB_EVERY:
						tool.t -= Defs.SUB_EVERY
						_charge(tool, 1.0, false)
			"loan":
				if _active(tool):
					debt += Defs.DEBT_PER_SEC * STEP
					peak_debt = maxf(peak_debt, debt)
			"collector":
				_run_collector(tool)
			"bill":
				_run_bill(tool)

func _run_collector(tool: Dictionary) -> void:
	if x > Defs.START_X and cell == tool.room and tool.woke < 0: tool.woke = room
	var near: bool = tool.woke >= 0 and room <= tool.woke + 1
	if near and not tool.following:
		tool.following = true
		tool.t = 0.8
		_emit("collector_wakes", {"tool": tool.id})
	elif not near and tool.following:
		tool.following = false
		_emit("collector_leaves", {"tool": tool.id})
	if tool.following:
		tool.fx = lerpf(tool.fx, x - 40.0, 0.05)
		tool.t -= STEP
		if tool.t <= 0.0:
			tool.t = Defs.COLLECTOR_EVERY
			_charge(tool, Defs.COLLECTOR_AMOUNT, false)

func _run_bill(tool: Dictionary) -> void:
	if tool.state == "windup":
		tool.t -= STEP
		if tool.t <= 0.0:
			tool.state = "idle"
			tool.t = Defs.BILL_EVERY - Defs.BILL_WINDUP
			var hit: bool = tool.room == cell and absf(x - tool.aim) < Defs.BILL_HALF_WIDTH and dash_t <= 0.0
			var by_dash: bool = not hit and cooldowns.dash > Defs.DASH_COOLDOWN - 1.2
			_emit("slam", {"tool": tool.id, "x": tool.aim, "hit": hit, "dodged": by_dash})
			if hit: _charge(tool, Defs.BILL_AMOUNT, true)
			else:
				tool.missed += 1
				if by_dash: dodged += 1
	elif _active(tool):
		if tool.slams == 0 and tool.t <= 0.0: tool.t = 0.9
		tool.t -= STEP
		# Don't swing at someone who is about to be through the door.
		var leaving := room < Defs.ROOMS - 1 and doors[room] > 0.72
		if tool.t <= 0.0 and not leaving:
			tool.state = "windup"
			tool.t = Defs.BILL_WINDUP
			tool.slams += 1
			var lead := x + (vel if dash_t <= 0.0 else 0.0) * Defs.BILL_WINDUP
			tool.aim = clampf(lead, Defs.room_left(room) + 34.0, minf(stop_x(), Defs.room_right(room) - 14.0))
			_emit("windup", {"tool": tool.id, "x": tool.aim})

func _charge(tool: Dictionary, base: float, big: bool) -> void:
	tool.rem += base * (1.0 + Defs.DEBT_BONUS * debt)
	var n := int(tool.rem)
	tool.rem -= n
	if n <= 0: return
	if insure_t > 0.0:
		if big:
			insure_t = 0.0
			insurance_broken += 1
			_emit("insurance_broken")
		else:
			insured_coins += n
			tool.blocked += n
			_emit("covered", {"tool": tool.id, "n": n})
			return
	if not big: recent_small = minf(6.0, recent_small + n)
	_lose(tool, n)

func _lose(tool: Dictionary, amount: int) -> void:
	var n := mini(amount, coins)
	coins -= n
	tool.taken += n
	_emit("take", {"tool": tool.id, "n": n, "x": x})
	if coins <= 0: _finish(false)

func _pay() -> void:
	if not paying:
		_pay_t = 0.0
		return
	_pay_t += STEP
	if _pay_t < Defs.TOLL_INTERVAL: return
	_pay_t -= Defs.TOLL_INTERVAL
	coins -= 1
	paid += 1
	_emit("pay", {"paid": paid})
	if paid >= Defs.TOLL: _finish(true)
	elif coins <= 0: _finish(false)

func _finish(did_escape: bool) -> void:
	over = true
	escaped = did_escape
	at_gate_when_over = at_gate()
	vel = 0.0
	_emit("over", {"escaped": did_escape})

func run_to_end() -> void:
	while not over and t < 240.0:
		step()
		events.clear()
