class_name FloorSim
extends RefCounted
## One attempt at one floor, with no drawing and no sound.
## The view reads this state and the `events` list. Tests run it with no window.

const STEP := 1.0 / 60.0
const STRIDE := 1.0 / 30.0        # what the practice men and the computer's guesses are played at. Half the work, and they end up in the same places

const SCOUT_STEPS := 120          # how far a Scout gets in one of his

var dt := STEP                   # seconds each step() is worth

var brain: SubjectBrain
var plan: FloorPlan
var yours := {}                  # your power-ups -> copies
var theirs := {}                 # their power-ups -> copies
var tools: Array[Dictionary] = []
var moves: Array[String] = []
var events: Array[Dictionary] = []

var t := 0.0
var x := 24.0
var vel := 0.0
var room := 0                    # how many rooms they have crossed, 0 to 4
var cell := 0                    # which room of the plan they are in
var next_cell := -1              # the door they have picked, or -1 at an undecided fork
var path: Array[int] = [0]
var look_t := 0.0
var room_time := 0.0
var hours := 0                   # doors he's got through this time
var clock := 0.0                 # years gone by since he came in. It starts with the part of a year he brought with him
var years_left := 48             # and when it gets to this he's as old as he'll ever be
var extra := {}                  # years your power-ups put on the clock at the end: id -> how many
var coins := 0
var start_coins := 0
var debt := 0.0
var peak_debt := 0.0
var floor_no := 0                # how high up, which sets the stakes
var dept := 0                    # whose floor it is
var rule := ""                   # this floor's one rule, from Defs.DEPTS
var card := {}                   # the scratch card he's uncovering: {panels, n, shown, t}
var may_card := true             # false if he had one last time
var carded := false              # he has had one this time
var age := Defs.START_AGE
var gait := 1.0                  # how fast he walks for how ambitious he is
var looks_first := FloorPlan.SENSE      # how often he takes the door that looks cheaper, from Defs.AMBITION
var unread: Array = []           # kinds of parcel nobody has seen yet, so he takes longer over the label
var buys := 1.0                  # how good a parcel looks to him, from Defs.WEALTH
var scouting := false            # somebody's watching, so work out which door they'd want. Practice men don't
var want := -1                   # the room you're hoping he'll go to, from just after he walks in here until he's through the door. -1 if it makes no odds
var likes := -1                  # and the one he'd go for himself, by the look of it
var doors_met := 0               # forks this time that made any odds to you...
var doors_won := 0               # ...and how many of them went your way
var turns: Array = []            # what happened at each of those: {cell, not, got, why, stakes}. Story.advice() tells you about the one that mattered
var stakes := 0.0                # how many coins apart the two doors ahead are, more or less. Never printed
var cost := {}                   # room -> what he's lost in it
var average := false             # no good days and no bad ones, for a Scout
var moments := true              # tests turn these off
var moment := ""                 # the last small thing that happened to him (see Defs.MOMENTS)
var coming := ""                 # the next one, or ""
var coming_room := 0
var still_t := 0.0               # how much longer he's stopped for it
var toll := 60                   # what this gate wants in total
var paid := 0                    # what is in it, counting earlier attempts
var paid_before := 0
var asked_again := false         # Terms Have Changed works once per floor
var slowed := false              # something has him going slowly, or not at all, so he can't Dash
var slow := 1.0                  # his speed on a Wet Floor
var spun_to := 0.0               # and where that is
var spun := -1                   # the Revolving Door that's putting him back where he came in, by id
var buying := 0.0                # how much longer he's stood at a Flash Sale
var held := false                # a Time Clock won't let him through the door yet
var muted := false               # a Non-Compete: nothing he's been given works
var biggest := 0                 # the most one charge has taken off him
var lost_here := 0               # what he's lost in this room
var lost_last := 0               # and in the one before it
var lost_all := 0                # and everywhere
var at_desk := -1                # the Paperwork he's sitting down to, by id
var sat := 0.0                   # and how long he's been there
var doors: Array[float] = []     # 0 = shut, 1 = open
var sticks: Array[float] = []    # how badly each door jams today: 1 is normal, 2 takes twice as long
var luck := RandomNumberGenerator.new()      # everything that isn't up to him
var prying := false
var paying := false
var dash_t := 0.0
var dash_dir := 1
var insure_t := 0.0              # the umbrella's up. It opens as the bill comes down
var hustle_t := 0.0
var hustle_earned := 0
var cooldowns := {"dash": 0.0, "insurance": 0.0, "hustle": 0.0, "strike": 0.0}
var over := false
var escaped := false             # the gate is full, so they climb to the next floor
var at_gate_when_over := false
var closed := false              # they shut the building with him still in it
var bell := false                # somebody has rung to say they're about to
var cooled := false              # the cooling-off period has saved him some money
var end := ""                    # "broke" on the way, "short" at the gate, "old" anywhere, or "through"

# For the report
var dodged := 0
var insured_coins := 0
var insurance_broken := 0
var debt_cleared := 0.0
var hustled := 0
var hustles_stopped := 0
var hustle_lost := 0             # earned mid-hustle, then taken by a Subscription
var strike_seconds := 0.0
var found := 0                   # coins from Adrenaline, Cash Back and the Emergency Fund
var limited := 0                 # hits their Spending Limit stopped
var fee_taken := 0               # coins taken by floor rules and power-ups, not by a trap
var fees := {}                   # which was for what: a power-up's id, "badge", "snack" or "pocket" -> coins
var postage := 0                 # coins he paid a gate that you were paid as well

# What he's found in a box. See parcels.gd
var parcels: Array = []          # the boxes in the building: {cell, id, price, n, state}, and state is "waiting", "bought" or "left"
var parcel := {}                 # the one he's reading the label of: {i, id, price, n, can, t, long, will, why}. Nothing moves while he is
var boxed := {}                  # what he's bought this time -> 1
var spent := 0                   # and what it all cost him. It goes to you
var wrap := 0                    # coins the Bubble Wrap will still take for him
var popped := 0                  # and what it has taken
var fuse := 0.0                  # seconds until the Space Heater's fuse is mended
var decoy := -1                  # the room his Cardboard Cut-Out is standing in
var pig := 0                     # coins in the Piggy Bank. They're still his, and they're in `coins` as well
var knitted := 0                 # coins he's made with the Knitting Kit
var invoiced := 0                # and what the Invoice Book has cost you

var live: Array[Dictionary] = []  # the tools that can matter in this room, so the rest cost nothing
var _held := {}                  # every power-up in play -> copies, both sides
var _everything := false
var _clocked := false            # there's a Time Clock that can matter in this room
var signed_away := false          # the legendary one: nothing he's been given works from now on
var _pay_t := 0.0
var _fed := 0                    # coins he has put in this time
var _goodwill := false
var _queued := false
var _pocket := 0.0
var _parked := false
var _stamps := 0
var _surveyed := false
var _own_luck := -1              # set on a fork
var _hole := 0                   # coins he has still to lose through the hole in it
var _pace := 1.0                 # his walking speed for his age, and for what he's eaten
var _gifts: Array = []
var _hustle_tick := 0.0
var _second := 0.0
var _cash_back := 0.0
var _funds := 0
var _hits := {}                  # tool id -> hits in this room
# What a step can skip, worked out once in setup() or on the way into a room. Twenty men are walking at once sometimes.
var _odd_clock := false          # something makes the clock run fast, or not at all
var _resting := false            # one of his moves isn't ready yet
var _wet := 0
var _each_second := false
var _bills := false              # there's a Surprise Bill that can matter in this room
var _desks := false              # or a form to fill in
var _box_here := false           # or a parcel he hasn't read
var _some_past := false          # he's bought something that gets him past some of them altogether
var _knit_t := 0.0
var _scout: Scout                # who's gone ahead to look
var _half := 0.0                 # the half coin a Bowler Hat has saved him so far

## layout is a list of {"kind": String, "room": int, "slot": int}, and "grade" if it's better than ordinary
func setup(layout: Array, coin_count: int, rng_seed: int, floor_plan: FloorPlan, your_ups := {}, their_ups := {}) -> void:
	plan = floor_plan
	yours = your_ups
	theirs = their_ups
	for ups in [yours, theirs]: for id in ups: _held[id] = _held.get(id, 0) + ups[id]
	_everything = _held.has("everything")
	_odd_clock = _held.has("deferred") or _held.has("important")
	_wet = has("wet_floor")
	_each_second = _held.has("time")
	brain = SubjectBrain.new()
	brain.rng.seed = rng_seed
	luck.seed = hash(rng_seed)
	moves.assign(moves_of(theirs))
	coins = coin_count
	start_coins = coin_count
	_funds = has("fund")
	for r in Defs.ROOMS - 1:
		doors.append(1.0 if has("master_key") > 0 else 0.0)
		sticks.append(luck.randf_range(Defs.DOOR_LUCK[0], Defs.DOOR_LUCK[1]))
	_gifts = plan.gifts.duplicate()
	_pace = lerpf(Defs.PACE_YOUNG, Defs.PACE_OLD, clampf((age - Defs.START_AGE) / float(Defs.END_AGE - Defs.START_AGE), 0.0, 1.0))
	_next_moment()
	_plan_next()
	for i in layout.size():
		var p: Dictionary = layout[i]
		tools.append({
			"id": i, "kind": p.kind, "room": p.room, "slot": p.slot,
			"t": 0.0, "state": "idle", "aim": 0.0, "slams": 0, "second": false,
			"off": 0.0, "rem": 0.0, "taken": 0, "blocked": 0, "missed": 0,
			"woke": -9, "following": false, "linger": 0.0, "drip": 0.0,
			"power": 1.0, "near": false, "grip": 1.0, "next": 0, "final": false,
			"grade": p.get("grade", 0), "strength": Defs.strength(p.kind, p.get("grade", 0)), "form": 0.0, "pages": 0.0, "lent": 0.0, "done": false, "turns": 0.0,
		})
	plan.boxes = parcels.map(func(p): return p.cell)
	_enter()

## The next small thing that will happen to him, in one of the rooms he hasn't got to yet.
func _next_moment() -> void:
	var could := Defs.MOMENTS.keys().filter(func(id): return id != moment and age >= Defs.MOMENTS[id])
	coming = ""
	if not moments: return
	for r in Defs.MOMENT_ROOMS:
		if r <= room or luck.randf() >= Defs.MOMENT_ODDS: continue
		coming_room = r
		coming = could[luck.randi_range(0, could.size() - 1)]
		return

## Works out which tools can get at him from here. Only a change of room changes the answer.
func _enter() -> void:
	live.clear()
	for tool in tools:
		tool.near = reaches(tool)
		tool.grip = 1.0 if tool.room == cell else maxf(Defs.GLOBAL_GRIP if has("global") > 0 else 0.0, (1.0 if has("franchise") > 0 else Defs.BRANCH_GRIP * has("branch")) if plan.next_to(tool.room, cell) else 0.0)
		if tool.near or tool.following or tool.woke >= 0 or tool.linger > 0.0 or tool.off > 0.0 or tool.state != "idle": live.append(tool)
	# Bundle Deal: they work together wherever they can all get at him.
	var together := tools.filter(func(q): return q.near).size()
	for tool in live: tool.power = tool.strength * (1.0 + 0.2 * has("bundle") * maxi(0, together - int(tool.near)))
	_bills = live.any(func(q): return q.kind == "bill")
	_box_here = parcels.any(func(p): return p.cell == cell and p.state == "waiting")
	_signs()
	if muted and theirs.has("master_key") and room < Defs.ROOMS - 1: doors[room] = 0.0
	held = false
	_clocked = live.any(func(q): return q.kind == "clock" and q.near)
	for tool in live:
		tool.done = false
		tool.turns = tool.strength * tool.grip if tool.near else 0.0
	# Every desk in here has a form for him. So does the busiest one that can reach him from somewhere else.
	var far := {}
	for tool in live:
		tool.form = 0.0
		if tool.kind != "paperwork" or not tool.near: continue
		tool.pages = Defs.DESK_TIME * tool.strength * tool.grip * pow(2.0, has("red_tape"))
		if tool.room == cell: tool.form = tool.pages
		elif far.is_empty() or tool.pages > far.pages: far = tool
	if not far.is_empty(): far.form = far.pages
	_desks = live.any(func(q): return q.form > 0.0)
	at_desk = -1

## Whether a Non-Compete has him in here.
func _signs() -> void:
	muted = signed_away or live.any(func(q): return q.kind == "contract" and q.near and q.grip >= 1.0 and q.off <= 0.0 and not past(q))

## Whether something he bought means this trap can't get at him at all.
func past(tool: Dictionary) -> bool: return tool.room == decoy or (boxed.has("phones") and tool.kind in Parcels.CALLS)

static func moves_of(ups: Dictionary) -> Array[String]:
	var out: Array[String] = ["dash"]
	for m in Defs.MOVE_ORDER: if ups.has(m): out.append(m)
	return out

func has(id: String) -> int: return 0 if muted and theirs.has(id) else _held.get(id, 0)
func sense() -> float: return 1.0 if has("smarts") > 0 else looks_first

func can(move: String) -> bool:
	if not moves.has(move) or move == "strike" and debt >= 1.0: return false      # he can't afford to
	if spun >= 0 or buying > 0.0 or muted and move != "dash": return false
	return cooldowns[move] <= 0.0 and dash_t <= 0.0 and hustle_t <= 0.0 and not over

func looking() -> bool: return next_cell < 0 and room < Defs.ROOMS - 1 and x >= mid_x() - 0.6
func mid_x() -> float: return Defs.room_left(room) + Defs.ROOM_W * 0.5

func desk_x() -> float: return Defs.room_left(room) + Defs.ROOM_W * Defs.DESK_AT

## The next form he has to fill in before he can go on, or an empty one.
func _form() -> Dictionary:
	if not _desks or x > desk_x() + 20.0: return {}
	for tool in live: if tool.kind == "paperwork" and tool.form > 0.0 and tool.off <= 0.0 and not past(tool): return tool
	return {}

func stop_x() -> float:
	if not _form().is_empty(): return desk_x()
	if room < Defs.ROOMS - 1 and next_cell < 0: return mid_x()
	if room < Defs.ROOMS - 1 and (doors[room] < 1.0 or room_time < shift()): return Defs.room_right(room) - 18.0
	return gate_x()

## How long a Time Clock makes him stay in this room, in seconds.
func shift() -> float:
	if not _clocked: return 0.0
	var tool := _time_clock()
	return 0.0 if tool.is_empty() else _shift_of(tool)

func _shift_of(tool: Dictionary) -> float: return Defs.SHIFT * tool.strength * tool.grip * pow(2.0, has("red_tape"))

## The Time Clock that keeps him longest, or an empty one.
func _time_clock() -> Dictionary:
	var most := {}
	for tool in live: if tool.kind == "clock" and tool.near and tool.off <= 0.0 and not past(tool) and (most.is_empty() or _shift_of(tool) > _shift_of(most)): most = tool
	return most

## Years he'd lose to financial stress if his money ran out this second.
func stress() -> int:
	for s in Defs.STRESS: if t < s[0]: return s[1]
	return 0

## When they lock up, in seconds.
func shuts_at() -> float: return Defs.CLOSING + (Defs.AGAIN if has("queue") > 0 else 0.0)

func gate_x() -> float: return Defs.room_right(Defs.ROOMS - 1) - 34.0
func at_gate() -> bool: return room == Defs.ROOMS - 1 and x >= gate_x() - 1.0

## What you earn from this attempt, before any bounty.
func earned() -> int:
	var sum := fee_taken + postage + spent - invoiced
	for tool in tools: sum += tool.taken
	return sum

## How many coins the gate still wants.
func short_by() -> int: return maxi(0, toll - paid)

## Whole years that have gone by since he came in.
func years_now() -> int: return int(clock)

## How fast the clock is running: 1 is a year every Defs.YEAR seconds.
func ageing() -> float:
	if boxed.has("cream"): return 0.0
	return (Defs.FASTER if has("deferred") > 0 and debt >= 1.0 else 1.0) * (Defs.FASTER if has("important") > 0 and t >= Defs.WAITING else 1.0)

## Runs the clock on by this many years, and says so every time a whole one goes by.
func _tick(more: float) -> void:
	var was := int(clock)
	clock = minf(clock + more, years_left)
	if is_equal_approx(clock, roundf(clock)): clock = roundf(clock)
	for n in range(was + 1, int(clock) + 1): _emit("year", {"n": n})

## Years that go on the clock when he has to go home: for financial stress, or one of your power-ups.
func _put_on(id: String, more: float) -> void:
	if more <= 0.0 or clock >= years_left or boxed.has("cream"): return
	var was := years_now()
	if id == "stress": _emit("stress", {"n": int(more)})
	else: _emit("perk", {"id": id})
	_tick(more)
	extra[id] = years_now() - was

## The same moment with other dice, for asking what happens next. Nothing it does reaches this one.
## Each number has his own luck in each room, so he only ends up somewhere new if something happened.
func fork(dice: int) -> FloorSim:
	var twin := FloorSim.new()
	for field in _fields():
		var v: Variant = get(field)
		if v is Array and field != "live": v = v.duplicate(true)
		elif v is Dictionary and field not in ["yours", "theirs", "_held"]: v = v.duplicate(true)
		twin.set(field, v)
	twin.events.clear()
	twin.live = []
	for tool in live: twin.live.append(twin.tools[tool.id])
	twin.brain = brain.copy(dice)
	twin.luck = RandomNumberGenerator.new()
	twin._own_luck = dice
	for r in range(room + 1, twin.sticks.size()):
		twin.luck.seed = hash([dice, r, "door"])
		twin.sticks[r] = twin.luck.randf_range(Defs.DOOR_LUCK[0], Defs.DOOR_LUCK[1]) if not average else (Defs.DOOR_LUCK[0] + Defs.DOOR_LUCK[1]) * 0.5
	twin.luck.seed = hash([dice, "moment"])
	if coming != "" and room < coming_room and not average: twin._next_moment()      # nobody knows what's coming
	twin._new_luck()
	return twin

func _new_luck() -> void:
	luck.seed = hash([_own_luck, hours])
	brain.rng.seed = hash([_own_luck, hours, "mind"])

static var _names: Array = []
func _fields() -> Array:
	if _names.is_empty():
		for p in get_property_list(): if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and p.name not in ["brain", "luck", "live", "_scout"]: _names.append(p.name)
	return _names

func step() -> void:
	if over: return
	if deciding():
		_decide()
		return
	t += dt
	var then := clock + dt / Defs.YEAR
	if not _odd_clock and int(then) == int(clock) and absf(then - roundf(then)) > 0.001: clock = then
	else: _tick(dt / Defs.YEAR * ageing())
	if clock >= years_left:
		_finish("old")
		return
	room_time += dt
	if _scout: _look_ahead()
	if scratching():
		_scratch()
		return
	if _resting:
		_resting = false
		for k in cooldowns:
			cooldowns[k] = maxf(0.0, cooldowns[k] - dt)
			if cooldowns[k] > 0.0: _resting = true

	if t < Defs.CLOSING - Defs.CLOSING_SOON: pass
	elif not bell and t >= shuts_at() - Defs.CLOSING_SOON and not at_gate():
		bell = true
		_emit("closing_soon")
	if t >= Defs.CLOSING and t >= shuts_at() and not at_gate():
		closed = true
		_emit("closing")
		_finish("broke")
		return
	if _odd_clock and has("important") > 0 and t >= Defs.WAITING and t - dt < Defs.WAITING: _emit("perk", {"id": "important"})
	if not _parked and x > Defs.START_X:
		_parked = true
		if has("parking") > 0:
			_emit("perk", {"id": "parking"})
			_fee(Defs.PARKING * has("parking"), "parking")
			if over or scratching(): return
	slowed = at_desk >= 0
	slow = 1.0
	if _wet > 0 and room > 0 and room_time < Defs.WET_TIME * _wet:
		slow = minf(slow, red_tape(Defs.WET_SLOW))
		slowed = true
	_act(brain.think(self))
	if boxed.has("knit") and not over: _knit()
	_move_room()
	if _box_here and not over and _finds_parcel(): return
	if not over: _run_tools()
	if not over and _hole > 0 and not at_gate():
		_pocket += dt
		if _pocket >= 0.22:
			_pocket = 0.0
			_hole -= 1
			_fee(1, "pocket")
	if _each_second and not over and x > Defs.START_X:
		_second += dt
		if _second >= 1.0:
			_second -= 1.0
			_fee(1, "time")
	if not over: _pay()

func _emit(type: String, data := {}) -> void:
	data["type"] = type
	events.append(data)

func _active(tool: Dictionary) -> bool:
	return tool.near and tool.off <= 0.0 and x > Defs.START_X

## Whether a trap can get at them where they are. Branch Offices and Going Global stretch it.
func reaches(tool: Dictionary) -> bool:
	return tool.room == cell or has("global") > 0 or (has("branch") + has("franchise") > 0 and plan.next_to(tool.room, cell))

## Red Tape doubles the time that anything slow costs him, and doubles it again for each copy.
func red_tape(speed: float) -> float: return 1.0 / (1.0 + (1.0 / speed - 1.0) * pow(2.0, has("red_tape")))


func _act(act: Dictionary) -> void:
	vel = 0.0
	prying = false
	paying = false

	if coming != "" and room == coming_room and room_time > 1.4 and dash_t <= 0.0 and hustle_t <= 0.0: _have_moment()
	if still_t > 0.0:
		still_t -= dt
		insure_t = maxf(0.0, insure_t - dt)
		return
	if over: return

	if spun >= 0:
		# Round he goes, and out where he came in.
		insure_t = maxf(0.0, insure_t - dt)
		vel = -Defs.SPUN_SPEED
		x = maxf(spun_to, x + vel * dt)
		if x <= spun_to:
			spun = -1
			vel = 0.0
			# Everything he has to walk past again gets another go at him.
			for tool in live: if Defs.SPRINGS.has(tool.kind) and _spring_x(tool) > x: tool.done = false
		return
	if buying > 0.0:
		buying -= dt
		insure_t = maxf(0.0, insure_t - dt)
		return

	if act.dash != 0 and can("dash") and not slowed:
		_resting = true
		cooldowns.dash = Defs.DASH_COOLDOWN * pow(0.5, has("reflexes"))
		dash_t = Defs.DASH_TIME
		dash_dir = act.dash
		_emit("dash", {"dir": dash_dir})
	if act.hustle and can("hustle"):
		_resting = true
		cooldowns.hustle = Defs.HUSTLE_COOLDOWN
		hustle_t = Defs.HUSTLE_TIME
		_hustle_tick = 0.0
		hustle_earned = 0
		_emit("hustle")
	if act.strike >= 0 and can("strike"):
		_resting = true
		cooldowns.strike = Defs.STRIKE_COOLDOWN
		for tool in tools:
			if tool.id == act.strike or (has("walkout") > 0 and tool.room == cell):
				tool.off = Defs.STRIKE_TIME
				tool.state = "idle"
				tool.linger = 0.0
		_emit("strike", {"tool": act.strike})

	insure_t = maxf(0.0, insure_t - dt)

	if dash_t <= 0.0 and hustle_t <= 0.0 and _sit_down(): return
	if dash_t > 0.0:
		dash_t -= dt
		vel = Defs.DASH_SPEED * dash_dir
	elif hustle_t > 0.0:
		_hustle()
		return
	elif act.dir != 0:
		var speed := Defs.WALK_SPEED * _pace * gait * (1.0 + has("shoes") / 3.0)
		if rule == "carpet": speed *= red_tape(Defs.CARPET)
		if slowed: speed *= slow
		if not at_gate(): speed *= maxf(Defs.DESPERATE_SPEED if coins <= Defs.DESPERATE_AT else 1.0, Defs.CLOSING_SPEED if bell else 1.0)
		vel = speed * act.dir

	var limit := stop_x()
	var floor_x := Defs.room_left(room) + 14.0 if room > 0 else 24.0
	x = clampf(x + vel * dt, floor_x, limit)
	if x >= limit - 0.5 and limit != desk_x() and dash_t <= 0.0 and act.dir > 0:
		vel = 0.0
		if room_time < shift() and (at_gate() or next_cell >= 0):
			if not held:
				held = true
				_emit("held", {"tool": _time_clock().id})
			return
		if held:
			held = false
			_emit("let_go")
		if at_gate(): paying = true
		elif next_cell < 0:
			var options := plan.ways(cell)
			if look_t == 0.0: _emit("look", {"options": options})
			look_t += dt
			if look_t >= FloorPlan.LOOK_TIME:
				next_cell = brain.choose(self, options)      # -1 if he's still thinking
				if next_cell >= 0: _has_chosen()
		else:
			prying = true
			var time := Defs.DOOR_TIME * sticks[room]
			doors[room] = minf(1.0, doors[room] + dt / time * (slow if slowed else 1.0))
			if doors[room] >= 1.0: _emit("door", {"room": room})

## He's picked a door. It's the one you wanted, or it isn't, or it never mattered.
func _has_chosen() -> void:
	if want >= 0:
		doors_met += 1
		doors_won += int(next_cell == want)
		var ways := plan.ways(cell)
		var other: int = ways[int(ways[0] == next_cell)]
		turns.append({"cell": next_cell, "not": other, "got": next_cell == want, "why": _why(next_cell, other), "stakes": stakes})
	_emit("choose", {"cell": next_cell, "want": want, "got": next_cell == want, "fooled": next_cell == want and next_cell == likes})

## What took him that way: a box, a gift, a sale, the look of it, or nothing much.
func _why(to: int, other: int) -> String:
	if plan.warned(tools, other) and not plan.warned(tools, to): return "bea"
	if plan.blind or next_cell != likes: return ""
	if plan.tempts(tools, to) == plan.tempts(tools, other): return "cheap"
	return "box" if plan.boxes.has(to) else ("gift" if plan.gifts.has(to) else "sale")

## He's called over to the desk, and that's where he stays until it's signed. True while he's there.
func _sit_down() -> bool:
	var form := _form()
	if form.is_empty() or x < desk_x() - 0.5:
		at_desk = -1
		return false
	if at_desk != form.id:
		at_desk = form.id
		sat = 0.0
		_emit("sit", {"tool": form.id, "far": form.room != cell})
	sat += dt
	form.form -= dt
	if form.form <= 0.0:
		at_desk = -1
		_emit("signed", {"tool": form.id})
	return true

func _have_moment() -> void:
	moment = coming
	_emit("moment", {"id": moment})
	match moment:
		"chat":
			still_t = 4.0      # she's got the key to the next one
			if next_cell >= 0 or plan.ways(cell).size() == 1: doors[room] = 1.0
		"nap": still_t = 5.0
		"sofa": _find(maxi(6, roundi(start_coins * luck.randf_range(Defs.SOFA[0], Defs.SOFA[1]))), "")
		"snack":
			_pace *= Defs.SNACK_PACE
			_fee(maxi(4, roundi(start_coins * Defs.SNACK)), "snack")
		"pocket": _hole = maxi(5, roundi(start_coins * Defs.POCKET))
		"knack": if next_cell >= 0 or plan.ways(cell).size() == 1: doors[room] = maxf(doors[room], 0.9)
	_next_moment()

func _hustle() -> void:
	hustle_t -= dt
	for tool in live:
		if tool.kind == "collector" and tool.following and tool.off <= 0.0 and hustle_t < Defs.HUSTLE_TIME - 0.8:
			hustle_t = 0.0
			hustles_stopped += 1
			var lost := mini(hustle_earned, coins - 1)
			if lost > 0: _lose(tool, lost)
			hustled -= lost
			hustle_lost += lost
			_emit("hustle_stopped", {"tool": tool.id})
			return
	var before := debt
	debt = maxf(0.0, debt - Defs.HUSTLE_DEBT_PER_SEC * dt)
	debt_cleared += before - debt
	_hustle_tick += dt
	if _hustle_tick >= Defs.HUSTLE_COIN_EVERY:
		_hustle_tick -= Defs.HUSTLE_COIN_EVERY
		coins += 1
		hustled += 1
		hustle_earned += 1
		_emit("earn")

func _move_room() -> void:
	var r := clampi(int((x - Defs.START_X) / Defs.ROOM_W), 0, Defs.ROOMS - 1)
	if r == Defs.ROOMS - 1 and r > room and has("queue") > 0 and not _queued:
		_back_of_the_queue()
		return
	if r > room:
		lost_last = lost_here
		lost_here = 0
		room = r
		room_time = 0.0
		hours += 1
		if _own_luck >= 0: _new_luck()
		cell = next_cell
		path.append(cell)
		_hits.clear()
		cooldowns.insurance = 0.0
		_enter()
		_plan_next()
		debt *= pow(1.0 + 0.25 * has("compound"), 1.0 / Defs.DEBT_CURVE)      # so what it adds goes up by exactly that
		_emit("room", {"room": r, "cell": cell})
		if rule == "badge":
			_emit("badge", {"n": Defs.BADGE_FEE})
			_fee(Defs.BADGE_FEE, "badge")
		if has("sticky") > 0 and not over:
			_emit("perk", {"id": "sticky"})
			_fee(2 * has("sticky"), "sticky")
		if has("wet_floor") > 0 and not over: _emit("perk", {"id": "wet_floor"})
		if has("cover") > 0 and not over:
			var here := tools.filter(func(q): return q.near and q.off <= 0.0).size()
			if here > 0:
				_emit("perk", {"id": "cover"})
				_fee(2 * here * has("cover"), "cover")
		if has("survey") > 0 and room == Defs.ROOMS - 1 and not _surveyed and not over:
			_surveyed = true
			still_t = Defs.SURVEY * has("survey")
			_emit("perk", {"id": "survey"})
		if _gifts.has(cell) and not over:
			_gifts.erase(cell)
			_emit("gift", {"cell": cell, "n": Defs.GIFT_COINS})
			_find(Defs.GIFT_COINS, "")

## The door to the last room opens onto the first. Everything he hasn't met is still there, and so is everything he has.
func _back_of_the_queue() -> void:
	_queued = true
	lost_last = lost_here
	lost_here = 0
	hours += 1
	room = 0
	room_time = 0.0
	cell = 0
	path = [0]
	x = Defs.room_left(0) + 14.0
	dash_t = 0.0
	for i in doors.size(): doors[i] = 1.0      # nobody's locked them again
	for tool in tools:
		tool.woke = -9
		tool.following = false
		if tool.state != "idle":
			tool.state = "idle"
			tool.second = false
			tool.t = 0.9
	_hits.clear()
	_enter()
	_plan_next()
	_emit("queue")

func _plan_next() -> void:
	look_t = 0.0
	var options := plan.ways(cell)
	next_cell = options[0] if options.size() == 1 else -1
	want = -1
	likes = -1
	_scout = Scout.new(self) if scouting and next_cell < 0 and room < Defs.ROOMS - 1 else null

func start_scouting() -> void:
	scouting = true
	_plan_next()

## Somebody's gone ahead to see which door would cost him more. They're back before he's halfway across.
func _look_ahead() -> void:
	if not _scout.go(SCOUT_STEPS): return
	for f in _scout.forks():
		if f.from != cell: continue
		want = f.want
		likes = f.likes
		stakes = absf(f.left[0] - f.left[1])
		if want >= 0: _emit("want", {"cell": want, "likes": likes})
	_scout = null

func _run_tools() -> void:
	fuse = maxf(0.0, fuse - dt)
	for tool in live:
		if over: return
		if tool.off > 0.0:
			tool.off -= dt
			if fuse <= 0.0: strike_seconds += dt
			if Defs.SPRINGS.has(tool.kind) and tool.near and x >= _spring_x(tool): tool.done = true      # he's got past it
			continue
		if _some_past and past(tool):
			_miss(tool)
			continue
		match tool.kind:
			"subscription":
				if _active(tool): tool.linger = INF if tool.grade >= 3 else 6.0 * has("renew")
				else: tool.linger = maxf(0.0, tool.linger - dt)
				if _active(tool) or tool.linger > 0.0: _drain(tool, "t")
			"loan":
				if _active(tool): _add_debt(tool.power * tool.grip * dt)
			"collector":
				_run_collector(tool)
			"bill":
				_run_bill(tool)
			"paperwork", "clock": pass      # see _sit_down() and shift()
			_: if not tool.done and _active(tool) and spun < 0 and x >= _spring_x(tool): _spring(tool)
		if _everything and tool.kind != "subscription" and _active(tool) and not over: _drain(tool, "drip")

func _spring_x(tool: Dictionary) -> float: return Defs.room_left(room) + Defs.ROOM_W * Defs.SPRINGS[tool.kind]

## The ones that go off once, as he goes by. Each says so, and then takes what it takes.
func _spring(tool: Dictionary) -> void:
	tool.done = true
	var base := 0.0
	match tool.kind:
		"camera": base = Defs.CAMERA_AMOUNT * minf(4.0, absf(vel) / Defs.WALK_SPEED)
		"tax": base = coins * Defs.TAX_SHARE
		"late": base = t / Defs.LATE_EVERY
		"records": base = lost_all * Defs.RECORDS_SHARE
		"algorithm": base = biggest
		"sale":
			base = Defs.SALE_AMOUNT
			buying = Defs.SALE_STOP * pow(2.0, has("red_tape"))
		"contract":
			base = Defs.CONTRACT_AMOUNT
			signed_away = signed_away or tool.grade >= 3
		"revolve":
			if tool.turns <= 0.0: return
			spun_to = lerpf(x, Defs.room_left(room) + 14.0, minf(1.0, tool.turns))      # from next door it can only push him part of the way
			tool.turns -= 1.0
			spun = tool.id
			dash_t = 0.0
	if base < 1.0 and tool.kind != "revolve": return      # nothing to charge him for
	_emit("sprung", {"tool": tool.id, "kind": tool.kind})
	if tool.kind != "revolve": _charge(tool, base, false)

func _drain(tool: Dictionary, clock: String) -> void:
	tool[clock] += dt
	var every := Defs.SUB_EVERY
	if tool[clock] >= every:
		tool[clock] -= every
		_charge(tool, 1.0, false)

func _add_debt(amount: float) -> void:
	debt += Defs.DEBT_PER_SEC * amount * pow(0.5, has("credit"))
	peak_debt = maxf(peak_debt, debt)

func _run_collector(tool: Dictionary) -> void:
	if tool.room == cell and x > Defs.START_X: tool.woke = room
	var met: bool = tool.woke >= 0 and (room <= tool.woke + 1 or tool.grade >= 3)
	var near: bool = met or (tool.near and x > Defs.START_X)
	if met: tool.grip = 1.0      # once he has met you he follows you at full strength
	if near and not tool.following:
		tool.following = true
		tool.t = 0.8
		_emit("collector_wakes", {"tool": tool.id})
	elif not near and tool.following:
		tool.following = false
		_emit("collector_leaves", {"tool": tool.id})
	if tool.following:
		tool.t -= dt
		if tool.t <= 0.0:
			tool.t = Defs.COLLECTOR_EVERY
			_charge(tool, Defs.COLLECTOR_AMOUNT, false)

func _run_bill(tool: Dictionary) -> void:
	if tool.state == "windup":
		tool.t -= dt
		if tool.t <= 0.0:
			tool.state = "idle"
			tool.t = Defs.BILL_EVERY - Defs.BILL_WINDUP
			var hit: bool = tool.near and (tool.grade >= 3 or absf(x - tool.aim) < Defs.BILL_HALF_WIDTH and dash_t <= 0.0)
			if hit and tool.grade >= 3: tool.aim = x
			var by_dash: bool = not hit and cooldowns.dash > Defs.DASH_COOLDOWN * pow(0.5, has("reflexes")) - 1.2
			_emit("slam", {"tool": tool.id, "x": tool.aim, "hit": hit, "dodged": by_dash, "n": tool.next, "final": tool.final, "from_room": tool.room, "far": tool.room != cell})
			if hit:
				_charge(tool, tool.next, true)
				if has("consolidation") > 0 and not over and debt >= 1.0: _emit("perk", {"id": "consolidation"})
				if has("cross_sell") > 0 and not over: _cross_sell(tool)
			else:
				tool.missed += 1
				if by_dash: dodged += 1
			if has("double_bill") > 0 and not tool.second and not over and tool.near:
				tool.second = true
				_wind_up(tool, 0.55)
			else: tool.second = false
	elif _active(tool):
		if tool.slams == 0 and tool.t <= 0.0: tool.t = 0.9
		tool.t -= dt
		# Don't swing at someone who is about to be through the door.
		var leaving := room < Defs.ROOMS - 1 and doors[room] > 0.72 and next_cell >= 0 and room_time >= shift()
		if tool.t <= 0.0 and not leaving: _wind_up(tool, Defs.BILL_WINDUP)

func _wind_up(tool: Dictionary, time: float) -> void:
	tool.state = "windup"
	tool.t = time
	tool.slams += 1
	tool.next = luck.randi_range(Defs.BILL_FROM, Defs.BILL_TO) if not average else Defs.BILL_AMOUNT
	tool.final = (luck.randf() < Defs.BILL_FINAL and not average) or tool.grade >= 3
	if tool.final: tool.next *= Defs.BILL_FINAL_TIMES
	var lead := x + vel * time
	if dash_t > 0.0: lead = x + vel * dash_t + Defs.WALK_SPEED * gait * (time - dash_t)      # where the dash will leave them
	tool.aim = clampf(lead, Defs.room_left(room) + 40.0, minf(stop_x(), Defs.room_right(room) - 14.0))
	_emit("windup", {"tool": tool.id, "x": tool.aim, "n": tool.next, "final": tool.final})
	if can("insurance"):
		insure_t = time + 0.4
		_emit("insure")

func _cross_sell(from: Dictionary) -> void:
	var any := false
	for tool in live:
		if over: return
		if tool.id == from.id or not _active(tool): continue
		if not any: _emit("perk", {"id": "cross_sell"})
		any = true
		_charge(tool, 3.0 * has("cross_sell"), false)

func _charge(tool: Dictionary, base: float, big: bool) -> void:
	var owed := owing() * (2.0 if big and has("consolidation") > 0 else 1.0)
	var amount: float = base * tool.power * (tool.grip if tool.near or tool.following else 1.0) * (1.0 + owed)
	if boxed.has("hat"): amount *= 0.5
	if tool.kind == "subscription": amount *= pow(0.5, has("credit"))
	if has("rock_bottom") > 0 and coins <= Defs.ROCK_BOTTOM: amount *= 2.0
	tool.rem += amount
	var n := int(tool.rem)
	tool.rem -= n
	if n <= 0: return
	if has("loyalty") > 0:
		_stamps += 1
		if _stamps * has("loyalty") >= Defs.STAMPS:
			_stamps = 0
			n *= 2
			_emit("perk", {"id": "loyalty"})
	if has("limit") > 0:
		_hits[tool.id] = _hits.get(tool.id, 0) + 1
		if _hits[tool.id] > (6 if has("limit") == 1 else 3):
			limited += 1
			if _hits[tool.id] == (7 if has("limit") == 1 else 4): _emit("perk", {"id": "limit"})
			return
	if big and has("insurance") > 0 and cooldowns.insurance <= 0.0:
		insure_t = 0.0
		if tool.final:
			insurance_broken += 1
			_emit("insurance_broken")
		else:
			_resting = true
			cooldowns.insurance = 999.0      # until the next room
			insured_coins += n
			tool.blocked += n
			_emit("covered", {"tool": tool.id, "n": n})
			return
	_lose(tool, n, owed / (1.0 + owed))

## How much more every charge is because of what he owes: 0.25 is a quarter more. It's what the Loan Offer's sign says.
func owing() -> float: return Defs.DEBT_BONUS * pow(debt, Defs.DEBT_CURVE)

## `lent` is how much of it is the Loan Offer's doing.
func _lose(tool: Dictionary, amount: int, lent := 0.0) -> void:
	var n := _wrapped(_spare(amount))
	if n <= 0: return
	coins -= n
	biggest = maxi(biggest, n)
	lost_here += n
	lost_all += n
	cost[cell] = cost.get(cell, 0) + n
	tool.taken += n
	tool.lent += n * lent
	_emit("take", {"tool": tool.id, "kind": tool.kind, "n": n, "from_room": tool.room, "far": tool.room != cell and not tool.following})
	if boxed.has("invoice") and coins > 0:
		invoiced += Parcels.ALL.invoice.n
		_find(Parcels.ALL.invoice.n, "")
		_emit("parcel_works", {"id": "invoice", "n": Parcels.ALL.invoice.n, "tool": tool.id})
	if has("cash_back") > 0:
		_cash_back += n * has("cash_back") / 6.0
		if _cash_back >= 1.0 and coins > 0:
			_find(int(_cash_back), "")
			_cash_back -= int(_cash_back)
	if coins <= 0: _broke()

## Coins taken by something that isn't a trap: a floor's rule, or one of your power-ups. If it's his own doing, nothing he's bought can help.
func _fee(amount: int, id := "") -> void:
	var his_own := id in ["pocket", "snack"]
	if boxed.has("hat") and not his_own:
		_half += amount * 0.5
		amount = int(_half)
		_half -= amount
	var n := _spare(amount) if his_own else _wrapped(_spare(amount))
	if n <= 0: return
	coins -= n
	biggest = maxi(biggest, n)
	lost_here += n
	lost_all += n
	cost[cell] = cost.get(cell, 0) + n
	fee_taken += n
	if id != "": fees[id] = fees.get(id, 0) + n
	_emit("take", {"tool": -1, "kind": "fee", "n": n})
	if coins <= 0: _broke()

## How much of this he can really be charged. There's a cooling-off period on the way in, and with
## Goodwill Gesture nothing takes his last few coins until he has seen the gate.
func _spare(amount: int) -> int:
	var cooling := ceili(start_coins * Defs.COOLING) if hours < Defs.COOLING_DOORS else 0
	var kept := maxi(8 * has("goodwill"), pig)
	var n := clampi(coins - maxi(cooling, kept), 0, amount)
	if n < amount and cooling > kept and not cooled:
		cooled = true
		_emit("cooling")
	elif n < amount and kept > maxi(cooling, pig) and not _goodwill:
		_goodwill = true
		_emit("perk", {"id": "goodwill"})
	return n

# --- Parcels ------------------------------------------------------------------

func deciding() -> bool: return not parcel.is_empty()

## There's a box just inside the door of some rooms. He stops and reads the label, and everything else stops with him.
func _finds_parcel() -> bool:
	if x < Defs.room_left(room) + Defs.ROOM_W * Parcels.AT or dash_t > 0.0 or spun >= 0: return false
	for i in parcels.size():
		var p: Dictionary = parcels[i]
		if p.cell != cell or p.state != "waiting": continue
		var can: bool = coins > p.price      # he can't spend his last coin. He'd have to go home
		parcel = {"i": i, "id": p.id, "price": p.price, "n": p.n, "can": can, "t": 0.0, "long": (Parcels.FIRST_READ if unread.has(p.id) else Parcels.READS) if can else Parcels.WALKS_PAST}
		parcel.merge(brain.shop(self) if can else {"will": false, "why": "He can't afford it."})
		vel = 0.0
		prying = false
		_emit("parcel", {"cell": cell, "id": p.id, "price": p.price, "n": p.n, "can": can})
		return true
	return false

func _decide() -> void:
	vel = 0.0
	parcel.t += dt
	var said := (-1 if parcel.t < parcel.long else 0) if not parcel.can else brain.parcel(self)
	if said < 0: return
	_box_here = false
	var was := parcel
	var bought: bool = said == 1 and parcel.can
	parcel = {}
	parcels[was.i].state = "bought" if bought else "left"
	if bought:
		coins -= was.price
		spent += was.price
		boxed[was.id] = 1
	_emit("parcel_over", {"cell": cell, "id": was.id, "price": was.price, "n": was.n, "bought": bought, "can": was.can, "why": was.why})
	if bought: _open(was.id, was.n)

## What only happens once, as he gets it out of the box. The rest is in the rules, wherever they ask what's in `boxed`.
func _open(id: String, n: int) -> void:
	match id:
		"wrap": wrap = n
		"pig": pig = coins / 2
		"heater":
			fuse = n
			for tool in tools:
				tool.off = maxf(tool.off, n)
				tool.state = "idle"
				tool.linger = 0.0
				if not live.any(func(q): return q.id == tool.id): live.append(tool)
		"cutout": decoy = cell
		"cream": _odd_clock = true
	if id in ["cutout", "phones"]:
		_some_past = true
		for tool in live:
			if not past(tool): continue
			tool.state = "idle"
			tool.linger = 0.0
			tool.t = 0.5 + 0.35 * tool.slot
			if tool.following: _emit("collector_leaves", {"tool": tool.id})
			tool.following = false
			tool.woke = -9
	var was := muted
	_signs()
	if was and not muted and has("master_key") > 0 and room < Defs.ROOMS - 1: doors[room] = 1.0

## A trap that can't get at him. In the room with the Cut-Out they all go for that, and say so now and then.
func _miss(tool: Dictionary) -> void:
	if tool.room != decoy or cell != decoy or tool.room != cell: return
	tool.t -= dt
	if tool.t > 0.0: return
	tool.t = 1.5
	_emit("parcel_works", {"id": "cutout", "n": roundi(FloorPlan.LOOKS[tool.kind] * tool.strength), "tool": tool.id})

## The Bubble Wrap goes first. Nobody gets those coins, because nobody lost any.
func _wrapped(n: int) -> int:
	if wrap <= 0 or n <= 0: return n
	var here := mini(wrap, n)
	wrap -= here
	popped += here
	_emit("parcel_works", {"id": "wrap", "n": here, "left": wrap})
	return n - here

## Anywhere he's kept waiting, he gets his needles out. Not at a door, because he needs both hands for the crowbar.
func _knit() -> void:
	if vel != 0.0 or prying or paying or at_gate() or hustle_t > 0.0 or (still_t > 0.0 and moment == "nap"): return
	_knit_t += dt
	var every: float = 1.0 / Parcels.ALL.knit.n
	if _knit_t < every: return
	_knit_t -= every
	knitted += 1
	_find(1, "")
	_emit("parcel_works", {"id": "knit", "n": 1})

func _find(n: int, id: String) -> void:
	coins += n
	found += n
	for i in n: _emit("earn")
	if id != "": _emit("perk", {"id": id, "n": n})

func _pay() -> void:
	if not paying:
		_pay_t = 0.0
		return
	if pig > 0:
		_emit("parcel_works", {"id": "pig", "n": pig})
		pig = 0
	_pay_t += dt
	var wait := pay_wait()
	if _pay_t < wait: return
	_pay_t -= wait
	_fed += 1
	coins -= 1
	postage += has("postage")
	paid += 2 if has("loophole") > 0 else 1
	_emit("pay", {"paid": paid})
	if paid >= toll:
		if has("terms") > 0 and not asked_again:
			asked_again = true
			paid = 0
			_emit("perk", {"id": "terms"})
		else:
			_finish("through")
			return
	if coins <= 0: _broke()

## Seconds before his next coin goes in. He hurries once he's started, and the last few come slowly,
## whether it's his pocket that's nearly empty or the gate that's nearly full.
func pay_wait() -> float:
	var left := mini(coins, ceili(short_by() / (2.0 if has("loophole") > 0 else 1.0)))
	var slow_down := 0.0
	for step_at in Defs.PAY_LAST: if left <= step_at[0]: slow_down = step_at[1]
	return maxf(slow_down, lerpf(Defs.PAY_FIRST, minf(Defs.PAY_FAST, Defs.PAY_WITHIN / maxi(1, _fed + left)), minf(1.0, _fed / 20.0)))

func _broke() -> void:
	if _funds > 0 and not muted:
		_funds -= 1
		_find(15, "fund")
	elif _finds_card(): _start_card()
	else: _finish("broke")

# --- The scratch card ---------------------------------------------------------

## Down to nothing, on the way to the gate, some days there's a scratch card in his jacket.
func _finds_card() -> bool:
	if carded or at_gate() or hours < Defs.CARD_FROM: return false
	return has("cards") > 0 or (may_card and moments and luck.randf() < Defs.CARD_ODDS)

func _start_card() -> void:
	carded = true
	var all := Defs.CARD_THINGS.duplicate()
	var a: String = all.pop_at(luck.randi_range(0, all.size() - 1))
	var b: String = all.pop_at(luck.randi_range(0, all.size() - 1))
	var c: String = all.pop_at(luck.randi_range(0, all.size() - 1))
	var won := luck.randf() < Defs.CARD_WIN
	var panels := [a, a, a] if won else ([a, a, b] if luck.randf() < Defs.CARD_TEASE else [a, b, c if luck.randf() < 0.5 else b])
	card = {"panels": panels, "n": maxi(12, ceili(start_coins * Defs.CARD_PRIZE)) if won else 0, "shown": 0, "t": 0.0}
	_emit("scratch", {"panels": panels, "n": card.n})

func scratching() -> bool: return not card.is_empty()

## Everything else waits while he does.
func _scratch() -> void:
	vel = 0.0
	prying = false
	card.t += dt
	if card.shown < 3 and card.t >= Defs.CARD_SHOWS[card.shown]:
		card.shown += 1
		_emit("scratch_panel", {"i": card.shown - 1, "match": card.shown > 1 and card.panels.slice(0, card.shown).count(card.panels[0]) == card.shown})
	if card.t < Defs.CARD_TIME: return
	var n: int = card.n
	card = {}
	_emit("scratch_over", {"n": n})
	if n > 0: _find(n, "")
	else: _finish("broke")

## `how` is "through", "old", or "broke", which is "short" if he got as far as the gate.
func _finish(how: String) -> void:
	over = true
	escaped = how == "through"
	at_gate_when_over = at_gate() or paid > paid_before
	end = "short" if how == "broke" and at_gate_when_over else how
	if end == "broke" and not closed: _put_on("stress", stress())
	if end == "short" and _fed > 0: _put_on("sunk", has("sunk"))
	if end in ["short", "broke"] and has("rounding") > 0: _put_on("rounding", ceilf(clock) - clock + has("rounding") - 1)
	vel = 0.0
	_emit("over", {"escaped": escaped})

func run_to_end() -> void:
	while not run_some(1000): pass

## The same, `steps` at a time. True once it's finished.
func run_some(steps: int) -> bool:
	while steps > 0 and not over and t < 300.0:
		step()
		events.clear()
		steps -= 1
	return over or t >= 300.0
