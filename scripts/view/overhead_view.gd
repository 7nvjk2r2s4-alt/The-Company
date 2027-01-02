class_name OverheadView
extends Node3D
## Draws one floor in 3D from an angled overhead camera. It only reads a FloorSim and reacts to its events. It never changes the rules.

const SIZE := Building.SIZE
const EDGE := Building.EDGE
const DOOR_H := Building.DOOR_H
const TOOL_SCALE := 1.3
const SLOTS: Array[Vector3] = [Vector3(1.6, 0, -1.6), Vector3(-2, 0, 2), Vector3(2, 0, 2)]      # corners, clear of the paths. The one at the back comes in a bit, or it looks as if it's in the next room
const PX := 52.0                  # sim units in a metre
const TILT := deg_to_rad(40.0)
const LOW_CAM := Vector3(-0.60, 0.34, 0.72)      # which way the camera is when it comes down to his height
const Wires := preload("res://scripts/view/cords.gd")
const You := preload("res://scripts/view/player_brain.gd")
const POST := 4.5                 # the signpost at the top of the stairs
const LOW := 1.55                 # how high a stamp hangs while you're building
const AHEAD := 0.46               # how much light there is in the rooms he could go to next
const FACE_CAM := -PI / 4.0       # turns a prop to face the camera

enum Shot { BUILD, WATCH, REPORT, LETTER, TITLE, LANDING }

var sim: FloorSim                 # null while building
var plan: FloorPlan
var layout: Array = []            # what the player has placed
var hover := Vector2i(-1, -1)     # room, slot
var ghost := ""                   # tool being carried
var lifted := -1                  # the one it is, if it came off the floor
var floor_no := 0                 # how high up he is: the color everything is printed in
var dept := 0                     # whose floor it is: furniture, tiles, card readers
var lock_hover := Vector2i(-1, -1)     # the door you are about to lock
var locking := false
var gate_total := 60
var gate_paid := 0                # what is in the gate while building
var start_coins := 52
var time := 0.0
var pinned := false               # there's a letter for him on the gate
var vault := 0
var chain := 0
var on_pipe_coin: Callable
var on_step: Callable
var on_flip: Callable             # a television has just changed channels
var on_reach: Callable            # a trap has just had a coin off him from another room
var on_all_at_once: Callable      # Going Global: every trap in the building has just reached for him
var age := 22.0
var nobody := false               # he has gone, and left something on the step for you
var read_letter := false          # he sits on the stairs with it, facing us
var vault_at := Vector2(1128, 36) # where the vault counter sits on screen

var cam := Camera3D.new()
var env := Environment.new()
var dusk := false                 # ten seconds to closing time
var closing := false              # and they've started turning the lights off
var sun := SunMap.new()
var _day := 1.0                   # how much sun there is
var _over := Node2D.new()         # flat labels drawn over the 3D picture
var _toward_cam := Vector3(-cos(TILT) * sqrt(0.5), sin(TILT), cos(TILT) * sqrt(0.5))
var _at := Vector3.ZERO
var _dist := 0.0
var _low := 0.0
var _shot := 0
var _chain_t := 0.0
var _hurt := 0.0
var _end_t := 0.0
var _sit := 0.0
var _rng := RandomNumberGenerator.new()
var _courier := Courier3D.new()
var building := Building.new()
var watchers := Watchers.new()
var _lit: Array[float] = []
var _weave: Array[float] = []     # how far they stray from a straight line, per half room
var _props := {}                  # tool id -> its nodes
var _built := []                  # the layout the props were built from
var _open := {}                   # door -> how far open it is
var _cords := Wires.new()
var _calls := 0                   # how many telephones are for him this frame
var _ball: MeshInstance3D
var _links: Array[MeshInstance3D] = []
var _streaks: Array[MeshInstance3D] = []     # the lines a cartoonist draws behind somebody quick
var _gifts := {}                  # room -> present
var _coin_draw: MultiMeshInstance3D
var _coins: Array[Dictionary] = []
var _to_vault: Array[Dictionary] = []
var _pops: Array[Dictionary] = []
var _room_taken := {}
var _tally := 0                   # what he has lost in the last second, as one number
var _tally_t := 9.0
var _dodges := 0
var _lost: Array[Node3D] = []     # coins that fell through his pocket, still lying there
var _bea: Courier3D
var _bea_gone := 0.0
var _marks: Array[Node3D] = []    # where the practice runs fell
const PINNED := Vector3(-0.42, 1.15, 0)
var _letter := Node3D.new()
var _post := Node3D.new()
var _letter_t := -1.0             # he has it: it flies to his hand
var _speech := ""
var _speech_left := false
var _speech_t := 9.0
var _landing: Node3D             # the top of the stairs, once he's paid his way there
var _climb := -1                  # which flight he's been sent up
var _climb_t := 0.0
var yours := {}                   # your power-ups, for the ones you can see working
var reach: String:                # "branch" or "global", if your traps work outside their own rooms
	get: return "global" if yours.has("global") else ("branch" if yours.has("branch") or yours.has("franchise") else "")
var _tongs := LongArm.new()
var show := TrapShow.new(self)    # the newer traps, and what they do to him
var _showed_off := false          # every arm in the building has reached for him once, on his way in
var carried := 0                  # what he still had after lunch
var _pick := {}                   # the door he just chose (see chose())
var _signs: Array[Rect2] = []     # and where they are, so nothing's printed over them
var _plates := 0.0                # how far the plates over the doors at this fork have come up
var _points := 0.0                # seconds your hand's been pointing at one of them
var parcels: Array = []           # the boxes that have come this time, while you're building
var looking_at := -1              # the room whose box you're pointing at
var _steps: MultiMeshInstance3D   # where he'd walk, up to the door he'd go for
var forks: Array = []:             # while you're building: which door he'd go for at every fork, and which you'd want (see Scout)
	set(to):
		forks = to
		_step_out()
var hurry := 1                    # how fast you're watching
var building_it := true          # nothing's lying on top of the floor, so there's a point in naming the rooms
var _wet := {}                    # room -> Bea's sign in it
var _boxes := {}                  # room -> the box in it
var _left_out: Array[Node3D] = [] # a heater, or a sheet of cardboard: it stays where he put it
var _over_to := 0.0               # 1 = he's gone over to the box to read the label
var _box_in := -1                 # the room that's in
var _dead_t := -1.0               # seconds since he switched the heater on
var _his_time := 0.0              # he goes on breathing when nothing else does

func _ready() -> void:
	if plan == null: plan = FloorPlan.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Look.dark(floor_no)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	add_child(sun)
	cam.fov = 32.0
	cam.near = 2.0
	cam.far = 220.0
	add_child(cam)
	cam.add_child(Kit.edges(Look.INK.lerp(Look.NOTES[floor_no].ink, 0.45)))
	cam.make_current()
	building.plan = plan
	building.floor_no = floor_no
	building.dept = dept
	add_child(building)
	add_child(watchers)
	watchers.setup(building)
	for i in 9: _lit.append(0.0)
	_dress()
	add_child(_courier)
	_courier.stepped = func(): if on_step.is_valid(): on_step.call()
	_ball = Kit.ball(self, 0.5, Vector3.ZERO, Kit.print_heavy(Look.PAPER_DARK))
	for i in 3: _links.append(Kit.ring(self, 0.06, 0.025, Vector3.ZERO, Kit.flat(Look.INK)))
	for i in 14: _streaks.append(Kit.box(self, Vector3(0.022, 0.022, 1.0), Vector3.ZERO, Kit.flat(Look.INK, 0.9)))
	_coin_draw = Kit.many(self, Kit.coin_mesh(0.11, 0.045), 260, Kit.paint(Color.WHITE))
	_coin_draw.custom_aabb = AABB(Vector3(-15, -5, -15), Vector3(30, 20, 30))
	_make_letter()
	add_child(_tongs)
	add_child(_cords)
	add_child(_over)
	_over.draw.connect(_draw_over)
	reset(null)

func center(cell: int) -> Vector3:
	var g := plan.grid[cell]
	return Vector3((g.x - 1) * SIZE, 0, (g.y - 1) * SIZE)

func slot_pos(room: int, slot: int) -> Vector3:
	return center(room) + SLOTS[slot]

# --- His letter, and the practice runs ---------------------------------------

## An airmail envelope, if somebody's written. It's his, so it's in color.
func _make_letter() -> void:
	_letter.position = building.gate_at() + PINNED
	_letter.rotation = Vector3(0, -PI / 2, 0.06)
	add_child(_letter)
	_letter.add_child(_post)
	_post.position = Vector3(-0.30, 0.20, -0.05)
	_post.rotation.z = 0.16
	Kit.box(_post, Vector3(1.15, 0.72, 0.04), Vector3.ZERO, Kit.paint(Color("fffaf0")))
	for i in 9:
		for y in [-0.33, 0.33]: Kit.box(_post, Vector3(0.07, 0.06, 0.05), Vector3(-0.5 + i * 0.125, y, 0.002), Kit.paint(Color("35506b") if i % 2 else Look.COURIER)).material_overlay = null
	Kit.box(_post, Vector3(0.15, 0.18, 0.05), Vector3(0.42, 0.16, 0.006), Kit.paint(Color("6fae8d")))
	Kit.join(_post)
## Puts his letter up on the gate, if there is one.
func hang(post: bool) -> void: pinned = post

func clear_marks() -> void:
	forks = []
	for m in _marks: m.queue_free()
	_marks.clear()

## Paints an X where practice run `i` ended.
func mark(i: int, g: Dictionary) -> void:
	var at := center(g.cell) + Vector3(((i * 37) % 11 - 5) * 0.24, 0.03, ((i * 53) % 11 - 5) * 0.24)
	match g.end:
		"short": at = building.gate_at() + Vector3(-1.0 - (i % 3) * 0.62, 0.03, ((i * 7) % 5 - 2) * 0.5)
		"through": at = building.gate_at() + Vector3(0.75 + (i % 5) * 0.9, 0.27 + (i % 5) * 0.5, ((i * 3) % 3 - 1) * 0.6)
	var n := Node3D.new()
	n.position = at
	n.rotation.y = i * 1.3
	add_child(n)
	for s in [-1.0, 1.0]: Kit.box(n, Vector3(0.62, 0.02, 0.13), Vector3.ZERO, Kit.flat(Look.COURIER)).rotation.y = s * PI / 4
	n.scale = Vector3.ONE * 2.4
	create_tween().tween_property(n, "scale", Vector3.ONE, 0.16).set_ease(Tween.EASE_IN)
	_marks.append(n)

func give_letter() -> void: _letter_t = 0.0
func speak(s: String) -> void:
	# The doors and your hand are on his right, or they will be by the time he's finished saying it.
	_speech_left = sim != null and not sim.over and sim.next_cell < 0 and sim.room < Defs.ROOMS - 1 and plan.ways(sim.cell).size() > 1
	_speech = s
	_speech_t = 0.0

# --- The tools ---------------------------------------------------------------

func _tools_now() -> Array:
	if sim: return sim.tools
	var out := []
	for i in layout.size():
		if i == lifted: continue
		var p: Dictionary = layout[i]
		out.append({"id": i, "kind": p.kind, "room": p.room, "slot": p.slot, "grade": p.get("grade", 0), "linger": 0.0, "off": 0.0, "state": "idle", "following": false, "t": 0.0, "aim": 0.0})
	return out

func _sync_props() -> void:
	var now := _tools_now().map(func(t): return [t.kind, t.room, t.slot, t.grade])
	if now == _built: return
	_built = now
	for id in _props: _props[id].root.queue_free()
	_props.clear()
	for tool in _tools_now(): _props[tool.id] = _make_prop(tool)

func _make_prop(tool: Dictionary) -> Dictionary:
	var home := slot_pos(tool.room, tool.slot)
	var root := Node3D.new()
	root.position = home
	root.scale = Vector3.ONE * TOOL_SCALE
	add_child(root)
	var p := TrapProps.build(root, tool.kind, tool.grade)
	if kind_floats(tool.kind): p.under = Kit.cyl(root, 0.62, 0.012, Vector3(0, 0.02, 0), Kit.flat(Look.INK, 0.62))
	p.merge({"root": root, "home": home, "pulse": 0.0, "slam_t": 9.0, "drop": 0.0, "aside": 0.0})
	if yours.has("everything") and tool.kind != "subscription":      # it's one now, whatever it looks like
		p.gilt = Kit.ring(self, 0.95, 0.05, home + Vector3(0, 0.03, 0), Kit.flat(Look.GOLD))
		p.drain = Kit.box(self, Vector3.ONE, Vector3.ZERO, Kit.flat(Look.GOLD))
		root.tree_exiting.connect(func(): p.gilt.queue_free(); p.drain.queue_free())
	match tool.kind:
		"subscription":
			p.channel = (tool.id * 5 + tool.room) % 6
			p.snow = 0.0
			p.on = 0.0
			p.next = 1.5 + 0.7 * (tool.id % 4)
		"bill":
			p.mark = Kit.cyl(self, Defs.BILL_HALF_WIDTH / PX, 0.02, home + Vector3(0, 0.03, 0), Kit.coming())
			root.tree_exiting.connect(func(): p.mark.queue_free())
	return p

## It hangs in the air, so there's a hard black shadow right under it to say what it's over.
static func kind_floats(kind: String) -> bool: return kind == "bill"

# --- Where things are --------------------------------------------------------

func _way_in(k: int) -> Vector3:
	return Vector3.RIGHT if k == 0 else (center(sim.path[k]) - center(sim.path[k - 1])).normalized()

func _way_out(k: int) -> Vector3:
	if k + 1 < sim.path.size(): return (center(sim.path[k + 1]) - center(sim.path[k])).normalized()
	if k == Defs.ROOMS - 1: return Vector3.RIGHT
	if sim.next_cell >= 0: return (center(sim.next_cell) - center(sim.path[k])).normalized()
	return _way_in(k)

## Turns the sim's distance along the route into a place on the floor.
func spot(x: float) -> Vector3:
	var m := (x - Defs.START_X) / PX
	var k := clampi(floori(m / SIZE), 0, sim.path.size() - 1)
	var f := m - k * SIZE - SIZE * 0.5
	var along := _way_in(k) if f < 0.0 else _way_out(k)
	var bend := sin(clampf(absf(f) / (SIZE * 0.5), 0.0, 1.0) * PI) * _weave[k * 2 + (0 if f < 0.0 else 1)]
	return center(sim.path[k]) + along * f + Vector3(-along.z, 0, along.x) * bend

func _facing(x: float) -> Vector3:
	var m := (x - Defs.START_X) / PX
	var k := clampi(floori(m / SIZE), 0, sim.path.size() - 1)
	var ahead := spot(x + 6.0) - spot(x)
	if sim.vel != 0.0 and ahead.length() > 0.02: return ahead
	return _way_in(k) if m - k * SIZE < SIZE * 0.5 - 0.02 else _way_out(k)

func on_screen(p: Vector3) -> Vector2: return cam.unproject_position(p)
func slot_point(room: int, slot: int) -> Vector2: return on_screen(slot_pos(room, slot))

func slot_at(p: Vector2) -> Vector2i:
	var from := cam.project_ray_origin(p)
	var ray := cam.project_ray_normal(p)
	if ray.y > -0.01: return Vector2i(-1, -1)
	var hit := from + ray * (-from.y / ray.y)
	var cell := plan.grid.find(Vector2i(floori(hit.x / SIZE + 1.5), floori(hit.z / SIZE + 1.5)))
	if cell < 0: return Vector2i(-1, -1)
	var best := 0
	for s in plan.slots[cell]:
		if hit.distance_to(slot_pos(cell, s)) < hit.distance_to(slot_pos(cell, best)): best = s
	return Vector2i(cell, best)

## The lockable door nearest to a point on screen, if one is close.
func door_at(p: Vector2) -> Vector2i:
	var best := Vector2i(-1, -1)
	var near := 44.0
	for d in building.doors:
		var away := door_point(d).distance_to(p)
		if plan.can_lock(d) and away < near:
			near = away
			best = d
	return best

func door_point(d: Vector2i) -> Vector2: return on_screen((center(d.x) + center(d.y)) * 0.5 + Vector3(0, DOOR_H * 0.6, 0))

# --- Reacting to the sim -----------------------------------------------------

func reset(new_sim: FloorSim) -> void:
	sim = new_sim
	forks = []
	vault = 0; chain = 0; _end_t = 0.0; _hurt = 0.0; _sit = 0.0
	for list in [_coins, _to_vault, _pops]: list.clear()
	_room_taken.clear()
	_open.clear()
	_pick.clear()
	_speech_t = 9.0; _letter_t = -1.0
	_tally = 0; _tally_t = 9.0
	for q in _lost: q.queue_free()
	_lost.clear()
	if _bea: _bea.queue_free(); _bea = null
	_bea_gone = 0.0
	_letter.scale = Vector3.ONE
	_letter.position = building.gate_at() + PINNED
	_courier.reading = 0.0
	_built = [null]
	for room in _gifts: _gifts[room].visible = true; _gifts[room].scale = Vector3.ONE * 1.35
	for d in building.doors: building.open_door(d, 0.0)
	building.bars.position.y = 1.0
	_weave.clear()
	for i in Defs.ROOMS * 2: _weave.append(_rng.randf_range(0.10, 0.32) * (1.0 if _rng.randf() < 0.5 else -1.0))
	if sim: gate_total = sim.toll; gate_paid = sim.paid
	show_gate()
	_tongs.fold()
	show.reset()
	_tongs.golden = reach == "global"
	_showed_off = false
	dusk = false; closing = false
	_day = 1.0
	for q in _left_out: q.queue_free()
	_left_out.clear()
	_courier.give_back()
	_over_to = 0.0; _box_in = -1; _dead_t = -1.0; _back_t = 9.0

func flash(id: int) -> void: if _props.has(id): _props[id].pulse = 1.0

## One word by the thing that missed him, and it counts up instead of there being a pile of them.
func dodged(tool: int) -> void:
	_dodges = _dodges + 1 if _pops.any(func(q): return q.s.begins_with("Dodged")) else 1
	_pops = _pops.filter(func(q): return not q.s.begins_with("Dodged"))
	_pop((_props[tool].get("aim", _courier.position) as Vector3) + Vector3(0, -1.0, 0), "Dodged" if _dodges == 1 else "Dodged %d" % _dodges, Look.INK, 24)

## The law's on his side for a moment.
func cooling() -> void: _pop(_courier.position + Vector3(0, -0.55, 0), "Cooling-off period", Look.INK, 24)

func say(s: String, color: Color, size := 20) -> void: _pop(_courier.top() + Vector3(0, 0.35, 0), s, color, size)

func _pop(p: Vector3, s: String, color: Color, size: int) -> void:
	for q in _pops:
		if q.t < 0.3 and absf(q.p.y - p.y) < 0.5: p.y += 0.55
	_pops.append({"p": p, "s": s, "c": color, "t": 0.0, "size": size})

func take(e: Dictionary) -> void:
	var kind: String = e.kind
	flash(e.tool)
	if e.get("far", false) and kind != "bill":      # a bill comes over the wall by itself
		_tongs.grab(_shelf(_props[e.tool]))
		if on_reach.is_valid(): on_reach.call()
	chain += 1
	_chain_t = 1.1
	_hurt = minf(1.0, _hurt + 0.2 + e.n * 0.06)
	_room_taken[sim.cell] = _room_taken.get(sim.cell, 0) + e.n
	var top := _courier.top()
	var push := 1.0 if kind != "bill" else 2.3
	var into: bool = (kind in ["subscription", "collector"] or _props.get(e.tool, {}).has("mouth")) and not e.get("far", false)
	for i in e.n:
		if into:      # a television and a telephone don't knock coins out of him: he puts them in
			var up := Vector3(_rng.randf_range(-0.7, 0.7), _rng.randf_range(3.0, 4.2), _rng.randf_range(-0.7, 0.7))
			_coins.append({"p": top, "v": up, "t": -0.07 * i, "spin": _rng.randf() * 6.0, "axis": Vector3(1, 0, 0.3).normalized(), "mode": 5 if kind == "collector" else 4, "tool": e.tool, "from": top})
			continue
		var v := Vector3(_rng.randf_range(-1, 1), 0, _rng.randf_range(-1, 1)) * 1.3 * push
		v.y = _rng.randf_range(2.0, 4.0) * (1.0 if kind != "bill" else 1.35)
		_coins.append({"p": top + v * 0.05, "v": v, "t": 0.0, "spin": _rng.randf() * 6.0, "axis": Vector3(v.z + 0.1, 0, -v.x).normalized(), "mode": 0})
	# One number that adds up while the coins keep coming, instead of a stack of little ones.
	if _tally_t > 0.9: _tally = 0
	_tally += e.n
	_tally_t = 0.0
	if kind == "fee" and sim.moment == "pocket" and e.n == 1: _lost.append(Kit.add(self, Kit.coin_mesh(0.11, 0.045), _courier.position + Vector3(_rng.randf_range(-0.2, 0.2), 0.04, _rng.randf_range(-0.2, 0.2)), Kit.paint(Look.GOLD)))

## Presents on the floor with free gifts, and card readers by the doors on the floor that charges for them.
func _dress() -> void:
	for room in plan.gifts:
		var g := Node3D.new()
		g.position = center(room) + Vector3(0, 0.02, 0)
		g.rotation.y = 0.35
		g.scale = Vector3.ONE * 1.35
		add_child(g)
		TrapProps.gift(g)
		_gifts[room] = g
	if Defs.DEPTS[dept].rule != "badge": return
	var by_doors := []
	for cell in plan.exits.size():
		for to in plan.exits[cell]:
			var along := (center(to) - center(cell)).normalized()
			var at := (center(cell) + center(to)) * 0.5 - along * 0.42 + Vector3(along.z, 0, -along.x) * 1.15 * (1.0 if along.x > 0.5 else -1.0)
			by_doors.append(Transform3D(Basis(Vector3.UP, FACE_CAM).scaled(Vector3.ONE * 1.3), at))
	Kit.crowd(self, TrapProps.sewn("badge"), by_doors, TrapProps.ink(), 1.4)

## He gets the present. It opens, and it's ten coins.
func open_gift(room: int) -> void:
	if not _gifts.has(room): return
	var g: Node3D = _gifts[room]
	var t := create_tween()
	t.tween_property(g, "scale", Vector3(1.7, 0.7, 1.7), 0.08)
	t.tween_property(g, "scale", Vector3(0.2, 2.4, 0.2), 0.12)
	t.tween_callback(func(): g.visible = false)
	for i in 10: _coins.append({"p": g.position + Vector3(0, 0.6, 0), "v": Vector3(_rng.randf_range(-2, 2), _rng.randf_range(5, 9), _rng.randf_range(-2, 2)), "t": -_rng.randf_range(0.0, 0.3), "spin": 0.0, "axis": Vector3.RIGHT, "mode": 1})

# --- Parcels -----------------------------------------------------------------

func _parcels_now() -> Array: return sim.parcels if sim else parcels

func _sync_boxes() -> void:
	var now := _parcels_now()
	for cell in _boxes.keys():
		if now.any(func(p): return p.cell == cell and p.id == _boxes[cell].id and (p.state == "bought") == _boxes[cell].opened()): continue
		_boxes[cell].queue_free()
		_boxes.erase(cell)
	for p in now:
		if _boxes.has(p.cell): continue
		var b := ParcelBox.new(p.id)
		b.position = center(p.cell) + ParcelBox.SPOT
		add_child(b)
		_boxes[p.cell] = b
		if p.state == "bought": b.open()

## The middle of the box in a room on screen, or null.
func parcel_point(cell: int) -> Variant: return on_screen(_boxes[cell].global_position + Vector3(0, 0.45 * _boxes[cell].scale.x, 0)) if _boxes.has(cell) else null

## The room whose box is under a point on screen, or -1. A controller only has to be somewhere in the room.
func parcel_at(p: Vector2, roughly := false) -> int:
	for cell in _boxes: if p.distance_to(parcel_point(cell)) < 30.0 or roughly and slot_at(p).x == cell: return cell
	return -1

## He's having it. His money goes in the box, the lid comes up, and it's his.
func open_parcel(e: Dictionary) -> void:
	if not _boxes.has(e.cell): _sync_boxes()
	for i in e.price:
		_coins.append({"p": _courier.top(), "v": Vector3(_rng.randf_range(-0.6, 0.6), _rng.randf_range(2.6, 3.8), _rng.randf_range(-0.6, 0.6)), "t": -0.018 * i, "spin": _rng.randf() * 6.0, "axis": Vector3(1, 0, 0.3).normalized(), "mode": 6, "from": _courier.top(), "to": _boxes[e.cell].global_position + Vector3(0, 0.6, 0)})
	_boxes[e.cell].open()

## It's out of the box. He puts it on, or stands it somewhere.
func _has_it(cell: int) -> void:
	var id: String = _boxes[cell].id
	if on_unpacked.is_valid(): on_unpacked.call(id)
	_courier.squash()
	_courier.give(id)
	if id in ["heater", "cutout"]:
		var n := ParcelBox.thing(id)
		n.position = _stands(cell)
		n.rotation.y = FACE_CAM + (0.25 if id == "heater" else 0.1)
		n.scale = Vector3.ONE * (1.35 if id == "heater" else 1.0)
		add_child(n)
		_left_out.append(n)
	if id == "heater": _dead_t = 0.0
var on_unpacked: Callable

func _stands(cell: int) -> Vector3: return center(cell) + ParcelBox.SPOT + Vector3(1.35, 0, -0.30)

## Something he bought has just earned its keep.
func parcel_works(e: Dictionary) -> void:
	_courier.works(e.id)
	match e.id:
		"wrap": _pop(_courier.top() + Vector3(0, 0.1, 0), "Pop" if e.n == 1 else "Pop %d" % e.n, Look.INK, 20)
		"pig":
			for i in mini(e.n, 40): _coins.append({"p": _courier.holding("pig"), "v": Vector3(_rng.randf_range(-2, 2), _rng.randf_range(3, 6), _rng.randf_range(-2, 2)), "t": -_rng.randf_range(0.0, 0.25), "spin": 0.0, "axis": Vector3.RIGHT, "mode": 1})
			for i in 9: _shards.append({"n": Kit.box(self, Vector3(_rng.randf_range(0.08, 0.17), 0.025, _rng.randf_range(0.07, 0.13)), _courier.holding("pig"), Kit.paint(ParcelBox.PINK)), "v": Vector3(_rng.randf_range(-2, 2), _rng.randf_range(1, 4), _rng.randf_range(-2, 2)), "t": 0.0})
			_courier.lose("pig")
			say("+%d" % e.n, Look.INK, 30)
		"cutout":
			flash(e.tool)
			for i in mini(e.n, 4): _shards.append({"n": Kit.box(self, Vector3(0.10, 0.07, 0.012), _stands(sim.decoy) + Vector3(0, 1.3, 0), Kit.paint(ParcelBox.CARD)), "v": Vector3(_rng.randf_range(-2, 2), _rng.randf_range(1, 3), _rng.randf_range(-2, 2)), "t": 0.0})
			_knocked = 1.0
		"invoice":
			if not _props.has(e.tool): return
			flash(e.tool)
			for i in e.n: _coins.append({"p": _shelf(_props[e.tool]), "v": Vector3(0, 3.5, 0), "t": -0.08 * i, "spin": 0.0, "axis": Vector3.RIGHT, "mode": 1})
var _shards: Array[Dictionary] = []
var _knocked := 0.0

func _advance_boxes(dt: float, sim_dt: float) -> void:
	_sync_boxes()
	for cell in _boxes:
		var b: ParcelBox = _boxes[cell]
		b.scale = Vector3.ONE * lerpf(1.25, 1.75, smoothstep(22.0, 42.0, _dist))
		b.advance(sim_dt, _courier.position + Vector3(0, 1.5, 0) if b.id not in ["heater", "cutout"] else _stands(cell), _has_it.bind(cell))
	_knocked = maxf(0.0, _knocked - sim_dt * 2.5)
	for q in _left_out: q.rotation.x = -0.22 * _knocked * sin(_knocked * 14.0)
	for i in range(_shards.size() - 1, -1, -1):
		var q := _shards[i]
		q.t += sim_dt
		q.v.y -= 11.0 * sim_dt
		q.n.position += q.v * sim_dt
		q.n.rotation += Vector3(5, 3, 4) * sim_dt
		if q.n.position.y < 0.04:
			q.n.position.y = 0.04
			q.v = Vector3.ZERO
		if q.t > 1.6:
			q.n.queue_free()
			_shards.remove_at(i)
	if _dead_t >= 0.0: _dead_t += dt
	if _dead(): _back_t = 0.0
	elif _back_t >= 0.0: _back_t += dt

## The heater's on and the fuse has gone, so there isn't a light in the building.
func _dead() -> bool: return sim != null and sim.fuse > 0.0 and _dead_t > FUSE_GOES and not sim.over
const FUSE_GOES := 0.69            # into the sound of it
var _back_t := 9.0                 # seconds since somebody found the fuse box

## How much light there is: none while the fuse is gone, and then the tubes come on, one and then another and then the rest.
func _power() -> float: return 0.0 if _dead() or _back_t < 0.20 else (0.3 if _back_t < 0.46 else (0.6 if _back_t < 0.97 else 1.0))

func earn() -> void:
	_coins.append({"p": _courier.hand() + Vector3(0, 0.2, 0), "v": Vector3(0, 3, 0), "t": 0.0, "spin": 0.0, "axis": Vector3.RIGHT, "mode": 1})

## Fills the gate with the coins that are in it.
func show_gate() -> void: building.set_gate(gate_total, gate_paid)

func pay() -> void:
	_coins.append({"p": _courier.hand(), "v": Vector3(0, 2.5, 0), "t": 0.0, "spin": 0.0, "axis": Vector3.RIGHT, "mode": 2, "slot": clampi(sim.paid - 1, 0, building.slots.size() - 1)})
	gate_paid = sim.paid
	building.beat = 1.0

## One bill in a dozen is a Final Demand. It goes the Company's own red, and he can see it coming.
func wind_up(e: Dictionary) -> void:
	var p: Dictionary = _props[e.tool]
	p.words.text = "FINAL DEMAND" if e.final else "PAST DUE"
	p.words.pixel_size = (0.12 if e.final else 0.21) / 96.0
	p.words.modulate = Look.PAPER_LIGHT if e.final else Look.INK
	p.final = 1.0 if e.final else 0.0
	Kit.set_coats(p.inks[0], PackedColorArray([Color(Look.OXBLOOD, 0.0) if e.final else Look.PAPER_LIGHT, Color(Look.OXBLOOD, 0.0) if e.final else Color("fffaf0"), Look.INK]))
	_speech_left = true          # whatever he's saying goes to the other side of it
	(p.mark.material_override as ShaderMaterial).set_shader_parameter("ink", Look.OXBLOOD if e.final else Look.INK)

func slam(e: Dictionary) -> void:
	var p: Dictionary = _props[e.tool]
	p.slam_t = 0.0
	p.drop = maxf(1.9, _courier.top().y) if e.hit else 0.13      # it lands on the money, not on his face
	flash(e.tool)
	if e.hit: _courier.squash()

## One small thing that happens to him that has nothing to do with you.
func moment(id: String) -> void:
	if id != "chat": return
	_bea = Courier3D.new()
	add_child(_bea)
	_bea.as_bea()
	var way := _facing(sim.x).normalized()
	_bea.position = _courier.position + way * 1.25 + Vector3(-_toward_cam.x, 0, -_toward_cam.z).normalized() * 0.55
	var back := _courier.position - _bea.position
	_bea.rotation.y = atan2(back.x, back.z)

## Straight to where he is, with no gliding. For when he opens the last door and it's the first room.
func cut() -> void:
	_at = spot(sim.x) + Vector3(0, 0.95, 0)
	_courier.position = spot(sim.x)

func _change_channel(p: Dictionary) -> void:
	p.channel = (p.channel + 1 + _rng.randi_range(0, 3)) % 6
	p.snow = 1.0
	p.pulse = maxf(p.pulse, 0.6)
	if sim and on_flip.is_valid(): on_flip.call()

func shield_break() -> void: _courier.lose_shield()

## The door he picked at a fork, how likely that was, and whether it's the one you wanted.
func chose(e: Dictionary) -> void:
	_pick = {"to": e.cell, "from": sim.cell, "odds": plan.exit_odds(sim.tools, sim.cell, sim.sense()), "t": 0.0, "want": e.want, "got": e.got, "fooled": e.fooled}
	if sim.turns and sim.turns[-1].why == "bea" and _wet.has(sim.turns[-1].not): _wet[sim.turns[-1].not].rock()

## One of her signs in every room Bea's told him to keep out of, while you build and while he walks.
func _put_out_signs(dt: float) -> void:
	if plan.shun == "" and _wet.is_empty(): return
	var tools := _tools_now()
	for cell in range(1, 9):
		var wanted := plan.warned(tools, cell)
		if wanted and not _wet.has(cell):
			_wet[cell] = WetSign.new()
			_wet[cell].position = center(cell) + WetSign.SPOT
			add_child(_wet[cell])
		if _wet.has(cell): _wet[cell].advance(dt, wanted and not (sim and sim.cell == cell))

## The one big thing in a room, by name.
func thing(cell: int) -> String: return building.thing_in(cell)

# --- Every frame -------------------------------------------------------------

func advance(dt: float, sim_dt: float) -> void:
	_his_time += dt
	var he := sim_dt
	var him := dt
	if sim and sim.deciding():      # everything but him stands still
		he = dt * hurry
		dt = 0.0
		sim_dt = 0.0
	time += dt
	_chain_t -= sim_dt
	if _chain_t <= 0.0: chain = 0
	_hurt = maxf(0.0, _hurt - him * 2.2)
	if _pick: _pick.t += him
	var fork := _at_fork()
	_plates = move_toward(_plates, 1.0 if fork else 0.0, him * (4.0 if fork else 9.0))
	_points = _points + him if fork and sim.want >= 0 else 0.0
	_sync_props()
	_put_out_signs(him)
	_advance_courier(him, he)
	_advance_boxes(dt, sim_dt)
	_calls = 0
	_cords.start()
	for tool in _tools_now(): _advance_prop(tool, dt, sim_dt)
	_cords.finish()
	show.advance(dt, sim_dt)
	_clear_the_step()
	watchers.advance(sim_dt if sim else dt, _courier.position, sim != null and not sim.over)
	_advance_rooms(him)
	_advance_coins(maxf(sim_dt, him * (1.0 if sim and sim.deciding() else 0.35)), him)      # what's in the air comes down, even when time has stopped
	for i in range(_pops.size() - 1, -1, -1):
		_pops[i].t += him
		if _pops[i].t > 1.1: _pops.remove_at(i)
	_tally_t += him
	building.dance(dt)
	if reach == "global" and sim and not _showed_off and sim.x > Defs.START_X:
		_showed_off = true
		for id in _props:
			_tongs.grab(_shelf(_props[id]), 0.55)
			flash(id)
		if on_all_at_once.is_valid(): on_all_at_once.call()
	_tongs.advance(sim_dt, _courier.top(), _toward_cam, clampf(_dist / 19.0, 1.0, 2.0))
	_day = move_toward(_day, 0.3 if closing else lerpf(0.22, 0.66 if dusk else 1.0, _power()), dt * (12.0 if _dead() or _back_t < 1.5 else 0.5 if closing else 0.05))
	RenderingServer.global_shader_parameter_set("daylight", _day)
	_speech_t += him
	_letter.visible = pinned and _letter_t < 0.5
	if pinned and _letter_t < 0.0: _letter.rotation.z = 0.06 + sin(time * 2.2) * 0.03
	if _letter_t >= 0.0:
		_letter_t += dt
		_letter.position = _letter.position.lerp(_courier.hand(), 1.0 - exp(-dt * 9.0))
		_letter.scale = Vector3.ONE * maxf(0.35, 1.0 - _letter_t * 1.4)
	_over.queue_redraw()

func _advance_courier(dt: float, sim_dt: float) -> void:
	var at := center(0) + Vector3(-SIZE * 0.5 - 0.77, 0, 0)
	var face := Vector3(_toward_cam.x, 0, _toward_cam.z)
	var glance := 0.0
	if sim:
		at = spot(sim.x)
		face = _facing(sim.x)
		if sim.over: _end_t += dt
		if sim.looking() and not sim.over:
			# He stops, and looks down one way and then the other.
			var options := plan.ways(sim.cell)
			var way := center(options[0 if sim.look_t < FloorPlan.LOOK_TIME * 0.5 else 1]) - center(sim.cell)
			glance = clampf(wrapf(atan2(way.x, way.z) - _courier.rotation.y, -PI, PI), -0.95, 0.95)
		if sim.escaped:
			var gone := minf(_end_t * 1.5, 3.4)
			at += Vector3(gone, maxf(0.0, gone - 0.9) * 0.56, 0)
			face = Vector3.RIGHT
		elif sim.end == "old": face = Vector3(_toward_cam.x + 0.25, 0, _toward_cam.z)
		elif sim.over: _sit = smoothstep(0.2, 0.9, _end_t) if _landing == null else 0.0
		elif show.looks_at() != Vector3.ZERO: face = show.looks_at()
		elif sim.at_gate():
			face = Vector3(1, 0, 0.75)           # half turned, so you can see what it does to him
			at.x -= 0.5 * smoothstep(40.0, 66.0, age)      # the further he stoops the further back he stands, or his head's behind the sign
		elif sim.moment == "nap" and sim.still_t > 0.0: face = Vector3(_toward_cam.x + 0.25, 0, _toward_cam.z)
	if _landing:
		var up := Vector3(0, 0, -1) if _climb == 0 else Vector3(1, 0, 0)
		at = _landing.position + Vector3(-0.35, 0, 0.35)
		face = Vector3(0.50, 0, 0.90)      # side on to us, looking up at the sign
		if _climb >= 0:
			_climb_t += dt
			var foot := _landing.position + up * 1.6
			var k := minf(1.0, _climb_t * 1.6)
			var on := maxf(0.0, _climb_t - 0.62) * 2.2
			at = at.lerp(foot, k) + up * on + Vector3(0, on * 0.25 / 0.45, 0)
			face = up if k >= 1.0 else foot - at
	_courier.stroll = -1.0 if _landing == null else (0.0 if _climb < 0 else 62.0)
	# He goes over to the box to read what it says on it, and comes away again when he's made up his mind.
	var reads := sim != null and sim.deciding()
	if reads: _box_in = sim.cell
	_over_to = move_toward(_over_to, 1.0 if reads else 0.0, sim_dt * (2.4 if reads else 1.7))
	_courier.weighing = move_toward(_courier.weighing, 1.0 if reads and _over_to > 0.7 else 0.0, sim_dt * 5.0)
	if _over_to > 0.0 and sim and not sim.over:
		var by: Vector3 = center(_box_in) + ParcelBox.SPOT + Vector3(0.74, 0, 0.74)
		var was := at
		at = at.lerp(by, smoothstep(0.0, 1.0, _over_to))
		if reads:
			face = (by - was) if _over_to < 0.85 else center(_box_in) + ParcelBox.SPOT - by + _toward_cam * 0.9
			_courier.stroll = 78.0 if _over_to < 1.0 else -1.0
	# Called over to a desk: he walks round to the chair, sits, fills it in and walks back. From next door they bring him a clipboard.
	var form: Dictionary = sim.tools[sim.at_desk] if sim and sim.at_desk >= 0 and not sim.over else {}
	var seat_now := 0.0
	_courier.clipboard = false
	if not form.is_empty():
		if form.room != sim.cell: _courier.clipboard = true
		else:
			var stroll := minf(1.2, (sim.sat + form.form) * 0.25)
			var k := clampf(minf(sim.sat, form.form) / stroll, 0.0, 1.0)
			var chair := slot_pos(form.room, form.slot) + Basis(Vector3.UP, FACE_CAM) * TrapProps.CHAIR * TOOL_SCALE
			var round_it: Vector3 = center(form.room) + [Vector3(0.1, 0, -2.6), Vector3(-0.7, 0, 0.7), Vector3(1.4, 0, 0.5)][form.slot]
			var from := at
			at = from.lerp(round_it, k).lerp(round_it.lerp(chair, k), k)
			if k < 0.93:
				var way := from.lerp(round_it, k + 0.05).lerp(round_it.lerp(chair, k + 0.05), k + 0.05) - at
				face = way if sim.sat < form.form else -way
				_courier.stroll = 74.0
			else:
				face = Vector3(_toward_cam.x, 0, _toward_cam.z)
				seat_now = 1.0
	_courier.desk = move_toward(_courier.desk, seat_now, sim_dt * 5.0)
	var turned := show.turned(sim_dt)      # in the Revolving Door, and back out of it
	if not turned.is_empty():
		at = turned.at
		face = turned.face
		_courier.stroll = turned.stroll
	if read_letter:
		at = building.gate_at() + Vector3(-1.75, 0.12, 0.35)
		face = Vector3(-0.75, 0, 1)
	_courier.reading = move_toward(_courier.reading, 1.0 if read_letter else 0.0, dt * 2.5)
	_courier.age = age
	_courier.mood = "glad" if read_letter else ""
	_courier.glance = lerpf(_courier.glance, glance, 1.0 - exp(-dt * 9.0))
	# He cuts a corner and slows into a stop, like anybody. A dash or a cut to somewhere else is sudden.
	var went := at - _courier.position
	if sim == null or _landing or read_letter or sim.escaped or (went.length() > 1.2 and turned.is_empty() and _over_to <= 0.0) or sim.dash_t > 0.0: _courier.position = at
	else: _courier.position += went * (1.0 - exp(-sim_dt * 9.0))
	at = _courier.position
	_courier.scale = Vector3.ONE * lerpf(1.25, 1.75, smoothstep(22.0, 42.0, _dist))     # from far away he's a playing piece
	var line := Kit.his_outline()
	line.set_shader_parameter("width", lerpf(1.3, 0.6, smoothstep(22.0, 42.0, _dist)))
	Kit.his_rim().set_shader_parameter("width", lerpf(3.6, 2.4, smoothstep(22.0, 42.0, _dist)))
	RenderingServer.global_shader_parameter_set("him", Vector4(at.x, at.y, at.z, 0.62 * _courier.scale.x))
	var turn := wrapf(atan2(face.x, face.z) - _courier.rotation.y, -PI, PI)
	_courier.rotation.y += clampf(turn * (1.0 - exp(-dt * 7.0)), -3.8 * dt, 3.8 * dt) if sim_dt <= dt * 1.5 else turn * (1.0 - exp(-sim_dt * 7.0))
	# His tray goes on whichever side of him we aren't.
	var from_us := wrapf(atan2(-_toward_cam.x, -_toward_cam.z) - _courier.rotation.y, -PI, PI)
	_courier.ahead = move_toward(_courier.ahead, 1.0 if absf(from_us) < PI * 0.5 else 0.0, dt * 2.6)
	_courier.pose(sim, carried if _landing else (sim.coins if sim else start_coins), sim_dt, _his_time, _hurt, _sit)
	var debt: float = sim.debt if sim and not sim.over else 0.0
	_ball.visible = debt > 0.6
	var r := 0.12 + minf(debt, 24.0) * 0.014
	_ball.scale = Vector3.ONE * r * 2.0
	var behind := spot(sim.x - 40.0 - r * 40.0) if sim else at
	_ball.position = behind + Vector3(0, r, 0)
	for i in 3:
		_links[i].visible = _ball.visible
		_links[i].position = at.lerp(behind, (i + 1) / 4.0) + Vector3(0, 0.08, 0)
	for q in _streaks:
		var m: StandardMaterial3D = q.material_override
		m.albedo_color.a = maxf(0.0, m.albedo_color.a - dt * 3.2)
		q.visible = m.albedo_color.a > 0.01
		q.scale.z = maxf(0.05, q.scale.z - dt * 2.4)
	if sim and sim.dash_t > 0.0:
		var q2 := _streaks[int(time * 40.0) % _streaks.size()]
		if not q2.visible:
			var way := face.normalized()
			q2.position = at - way * _rng.randf_range(0.9, 1.7) + Vector3(way.z, 0, -way.x) * _rng.randf_range(-0.42, 0.42) + Vector3(0, _rng.randf_range(0.15, 2.0), 0)
			q2.rotation.y = atan2(way.x, way.z)
			q2.scale.z = _rng.randf_range(0.9, 2.2)
			(q2.material_override as StandardMaterial3D).albedo_color.a = 1.0

	_courier.visible = not nobody
	_courier.asleep = move_toward(_courier.asleep, 1.0 if sim and (sim.end == "old" and _end_t > 0.8 or sim.moment == "nap" and sim.still_t > 0.0 and not sim.over) else 0.0, dt * (3.0 if sim == null or not sim.over else 1.1))
	_courier.waiting = (sim == null and not read_letter) or (_landing != null and _climb < 0)
	if _bea:
		# She goes back to work when he does.
		var busy := sim != null and sim.still_t > 0.0 and not sim.over
		if not busy: _bea_gone += dt
		_bea.pose(null, 0, dt, time + 3.0, 0.0, 0.0)
		_bea.scale = Vector3.ONE * _courier.scale.x * maxf(0.01, 1.0 - _bea_gone * 1.5)
		if _bea_gone > 0.65: _bea.queue_free(); _bea = null; _bea_gone = 0.0

## When he reads his letter there's nothing near him but the gate and the step. Nobody stands between you and him.
func _clear_the_step() -> void:
	var gate := building.gate_at()
	for id in _props:
		var p: Dictionary = _props[id]
		var where: Vector3 = p.head.global_position if p.has("head") else p.home
		var gone: bool = read_letter and minf(where.distance_to(gate), (p.home as Vector3).distance_to(gate)) < SIZE * 1.6
		p.root.visible = not gone
		for part in ["mark", "gilt", "drain"]: if gone and p.has(part): p[part].visible = false

## The top of a trap, where its arm folds out from.
func _shelf(p: Dictionary) -> Vector3: return (p.home as Vector3) + Vector3(0, 1.7 * TOOL_SCALE, 0)

## He's stopped for something that isn't us: Bea, a nap, a scratch card. The camera goes in to see.
func _close_up() -> bool: return sim != null and (sim.end == "old" or not sim.over and (sim.still_t > 0.0 or sim.scratching() or sim.deciding()))

## Is this trap standing between him and the camera while it's in close? Then it makes room, unless it's busy hitting him.
func _spoils_it(tool: Dictionary, p: Dictionary) -> bool:
	if not _close_up() or tool.state != "idle" or p.slam_t < 1.0: return false
	var him := _courier.position + Vector3(0, 1.1, 0)
	var sight := _toward_cam.lerp(LOW_CAM, 0.55).normalized()
	var off: Vector3 = (p.head.global_position if p.has("head") else p.home + Vector3(0, 1.2, 0)) - him
	var near := off.dot(sight)
	return near > 0.3 and (off - sight * near).length() < 3.2

func _live(tool: Dictionary) -> bool:
	return sim != null and not sim.over and tool.off <= 0.0 and sim.reaches(tool) and sim.x > Defs.START_X

func _advance_prop(tool: Dictionary, dt: float, sim_dt: float) -> void:
	var p: Dictionary = _props[tool.id]
	var on: bool = _live(tool) or tool.following
	p.pulse = maxf(0.0, p.pulse - dt * 3.5)
	p.slam_t += sim_dt
	var bright: float = p.pulse * 0.8 + (0.12 if on else 0.0) - (0.3 if tool.off > 0.0 else 0.0)
	for m in p.inks: m.set_shader_parameter("lift", bright)
	p.root.scale = Vector3.ONE * TOOL_SCALE * (0.86 if tool.kind == "loan" else 1.0) * (1.0 + p.pulse * 0.08)
	p.aside = move_toward(p.aside, 1.0 if _spoils_it(tool, p) else 0.0, dt * 4.0)
	p.root.scale *= maxf(0.001, 1.0 - p.aside)
	var chest := _courier.position + Vector3(0, 1.0, 0)
	var here: bool = sim != null and (tool.room == sim.cell or tool.following)      # from anywhere else it uses the tongs
	if p.has("drain"):
		p.drain.visible = on and here and not sim.over
		if p.drain.visible: Kit.beam(p.drain, _shelf(p), chest, 0.025 + p.pulse * 0.09)
	match tool.kind:
		"subscription":
			# It's on whenever there's somebody to watch it. While you build it's only somebody flicking through.
			p.on = move_toward(p.on, 1.0 if (on or sim == null or tool.linger > 0.0 and not sim.over) and tool.off <= 0.0 else 0.0, dt * 5.0)
			p.snow = maxf(0.0, p.snow - dt * 4.5)
			if sim == null:
				p.next -= dt
				if p.next <= 0.0: _change_channel(p); p.next = _rng.randf_range(2.5, 5.0)
			p.glass.set_shader_parameter("channel", float(p.channel))
			p.glass.set_shader_parameter("snow", p.snow)
			p.glass.set_shader_parameter("on", p.on)
		"bill":
			p.high = move_toward(p.get("high", LOW), LOW if sim == null else 2.5, dt * 2.0)      # it goes up when he comes in
			var at: Vector3 = p.home + Vector3(0, p.high + sin(time * 2.0 + tool.id) * 0.05, 0)
			p.mark.visible = tool.state == "windup"
			if tool.state == "windup":
				var k: float = clampf(1.0 - tool.t / Defs.BILL_WINDUP, 0.0, 1.0)
				var under := _courier.position if sim.at_desk >= 0 and absf(tool.aim - sim.x) < 30.0 else spot(tool.aim)
				p.aim = under
				at = p.home.lerp(under, smoothstep(0.0, 0.45, k)) + Vector3(0, 2.5 + 0.8 * k, 0)
				p.mark.position = under + Vector3(0, 0.03, 0)
				(p.mark.material_override as ShaderMaterial).set_shader_parameter("nearly", k)
			elif p.slam_t < 1.0 and p.has("aim"):
				var low: Vector3 = p.aim + Vector3(0, p.drop, 0)
				at = low if p.slam_t < 0.3 else low.lerp(at, smoothstep(0.3, 1.0, p.slam_t))
			p.head.global_position = at
			p.head.scale = p.head.scale.lerp(Vector3.ONE * (1.0 + 0.55 * p.get("final", 0.0)), 1.0 - exp(-sim_dt * 14.0))
		"collector": _advance_phone(tool, p, on, dt, sim_dt)
		"paperwork":
			# The forms go from the pile on one side to the tray on the other, one at a time.
			var mine: bool = sim != null and sim.at_desk == tool.id
			var done: float = 1.0 - tool.form / tool.pages if mine and tool.pages > 0.0 else 0.0
			for i in p.pages.size():
				var k := clampf((done - 0.12) * 1.25 * p.pages.size() - i, 0.0, 1.0) if mine else 0.0
				var from := Vector3(0.52, 0.806 + (2 - i) * 0.004, 0.24)
				var here_now := Vector3(-0.02, 0.622, 0.06)
				var to := Vector3(-0.52, 0.66 + i * 0.006, 0.24)
				var come := smoothstep(0.0, 0.18, k)
				var go := smoothstep(0.82, 1.0, k)
				p.pages[i].position = from.lerp(here_now, come).lerp(to, go) + Vector3(0, 0.22 * (sin(PI * come) + sin(PI * go)), 0)
				p.pages[i].rotation = Vector3(-PI / 2, 0, PI + 0.06 * (i - 1))
		"loan":
			var more: int = roundi(sim.owing() * 100.0) if sim else 0
			if more != p.get("more", 0):
				@warning_ignore("integer_division")
				if more / 10 > int(p.get("more", 0)) / 10: p.pulse = 1.0
				p.more = more
				p.words.text = "+%d%%" % more
				p.words.pixel_size = TrapProps.RATE * [1.0, 1.0, 1.0, 1.0, 0.82, 0.61][mini(5, p.words.text.length())] / 96.0
				p.small.text = TrapProps.small_print(more / 100.0)
			Kit.ink_words(p.words, Look.OXBLOOD if on else Look.INK)      # while it's going up
			p.words.scale = Vector3.ONE * (1.0 + 0.16 * p.pulse)
		_: show.prop(tool, p, on, dt, sim_dt)

## It rings, and then it's for him. The handset goes with him as far as the cord will stretch, and what he
## pays goes back down it.
func _advance_phone(tool: Dictionary, p: Dictionary, on: bool, dt: float, sim_dt: float) -> void:
	p.rang = p.get("rang", 0.0) + sim_dt if tool.following else 0.0
	var answered: bool = tool.following and p.rang > 0.55 and not read_letter and _landing == null
	p.out = move_toward(p.get("out", 0.0), 1.0 if answered else 0.0, sim_dt * (3.4 if answered else 1.6) if sim else 1.0)
	var ringing: bool = tool.following and p.out < 0.05
	if ringing: p.out = 0.0
	var shake: float = sin(time * 58.0) * (0.055 if ringing else 0.0) + sin(time * 70.0) * 0.03 * p.pulse
	p.phone.rotation.z = shake
	var hook: Transform3D = p.root.global_transform * Transform3D(Basis(Vector3.BACK, shake * 1.6), TrapProps.ON_HOOK + Vector3(0, absf(shake) * 0.9, 0))
	var k := smoothstep(0.0, 1.0, p.out)
	if k <= 0.001:
		p.handset.global_transform = hook
		return
	# At his ear: the bar stands up beside his head with both cups turned to it. Every caller gets a side.
	var head := _courier.face_point() + Vector3(0, -0.02, 0)
	var flat := Vector3(_toward_cam.x, 0, _toward_cam.z).normalized()
	var where: float = [1.25, -1.25, 2.3, -2.3, 0.5, -0.5][_calls % 6]
	_calls += 1
	var out := flat.rotated(Vector3.UP, where)
	var ear: Vector3 = head + out * (0.52 + 0.10 * sin(time * 40.0) * p.pulse) + Vector3(0, 0.05 * sin(time * 1.7 + tool.id), 0)
	var y := out
	var x := (Vector3.UP + y * 0.15).normalized()
	x = (x - y * x.dot(y)).normalized()
	var held := Basis(x, y, x.cross(y)).scaled(Vector3.ONE * p.root.scale.x)
	var turn := Quaternion(hook.basis.orthonormalized()).slerp(Quaternion(held.orthonormalized()), k)
	var at := hook.origin.lerp(ear, k) + Vector3(0, 0.9 * sin(PI * k), 0)
	p.handset.global_transform = Transform3D(Basis(turn).scaled(Vector3.ONE * p.root.scale.x * (1.0 + 0.25 * p.pulse)), at)
	var cup: Vector3 = p.handset.global_transform * Vector3(-0.25, 0.0, 0)
	_cords.draw(tool.id, p.phone.global_transform * Vector3(-0.24, 0.08, 0.12), cup, 0.034)

func _advance_rooms(dt: float) -> void:
	building.board_up()
	var ahead: Array = plan.ways(sim.cell) if _at_fork() and not plan.blind else []      # he can see in from here, and so can you
	for i in _lit.size():
		var want := 0.0
		if sim: want = lerpf(0.16, 1.0, _power()) if sim.cell == i and sim.x > Defs.START_X else (AHEAD * _power() if ahead.has(i) else 0.0)
		else: want = 0.85 if ghost != "" and hover.x == i else 0.5
		_lit[i] = lerpf(_lit[i], want, minf(1.0, dt * (7.0 if _back_t > 1.5 else 22.0)))
	building.light(_lit)
	if sim == null: return
	for r in sim.doors.size():
		var to: int = sim.path[r + 1] if r + 1 < sim.path.size() else sim.next_cell
		if r >= sim.path.size() or to < 0: continue
		var d := Vector2i(sim.path[r], to)
		var goal: float = 1.0 if sim.doors[r] >= 1.0 else sim.doors[r] * 0.12 + (0.03 * sin(time * 30.0) if sim.prying and r == sim.room else 0.0)
		_open[d] = lerpf(_open.get(d, 0.0), goal, minf(1.0, dt * 12.0))
		building.open_door(d, _open[d])
	building.bars.position.y = lerpf(building.bars.position.y, -1.2 if sim.escaped else 1.0, minf(1.0, dt * 6.0))

func _advance_coins(dt: float, real_dt: float) -> void:
	var mm := _coin_draw.multimesh
	for i in range(_coins.size() - 1, -1, -1):
		var c := _coins[i]
		c.t += dt
		if c.mode in [3, 4, 5, 6] and c.t < 0.0: continue        # still in somebody's pocket
		c.spin += dt * 11.0
		if c.mode == 0:
			c.v.y -= 13.0 * dt
			c.p += c.v * dt
			if c.p.y < 0.06 and c.v.y < 0.0 and absf(c.p.x) < EDGE + 0.2 and absf(c.p.z) < EDGE + 0.2:
				c.p.y = 0.06
				c.v = Vector3(c.v.x * 0.6, -c.v.y * 0.42, c.v.z * 0.6)
				if c.v.y < 0.6: c.spin = 0.0
			if c.t > 1.15:
				_to_vault.append({"p": on_screen(c.p), "t": _rng.randf_range(-0.15, 0.0)})
				_coins.remove_at(i)
		elif c.mode == 4:      # up in the air, and into the set, or the scales, or whatever it is
			var p: Dictionary = _props.get(c.tool, {})
			var mouth: Node3D = p.get("screen", p.get("mouth"))
			var goal: Vector3 = mouth.global_position if mouth else c.from
			var k := clampf(c.t / 0.42, 0.0, 1.0)
			c.p = c.from.lerp(goal, k * k * (3.0 - 2.0 * k)) + Vector3(0, 1.3 * sin(PI * k), 0)
			if k >= 1.0:
				if p.has("screen"): _change_channel(p)
				_to_vault.append({"p": on_screen(goal), "t": 0.0})
				_coins.remove_at(i)
		elif c.mode == 6:      # over the counter
			var k := clampf(c.t / 0.30, 0.0, 1.0)
			c.p = (c.from as Vector3).lerp(c.to, k) + Vector3(0, 0.9 * sin(PI * k), 0)
			if k >= 1.0:
				_to_vault.append({"p": on_screen(c.p), "t": -0.1})
				_coins.remove_at(i)
		elif c.mode == 5:      # into the mouthpiece, and down the line
			var p: Dictionary = _props.get(c.tool, {})
			var k: float = c.t / 0.65
			c.p = _cords.along(c.tool, 1.0 - k) + Vector3(0, 0.12, 0) if p.get("out", 0.0) > 0.3 else c.from
			if k >= 1.0:
				_to_vault.append({"p": on_screen(c.p), "t": 0.0})
				_coins.remove_at(i)
		else:
			var goal: Vector3 = _courier.top() if c.mode == 1 else building.slots[c.slot]
			c.v = c.v.lerp((goal - c.p) * 9.0, minf(1.0, dt * 9.0))
			c.p += c.v * dt
			if c.t > 0.5 or c.p.distance_to(goal) < 0.15:
				if c.mode == 2: show_gate()
				_coins.remove_at(i)
	mm.visible_instance_count = mini(_coins.size(), mm.instance_count)
	for i in mm.visible_instance_count:
		var c := _coins[i]
		mm.set_instance_transform(i, Transform3D(Basis(c.axis, c.spin), c.p))
		mm.set_instance_color(i, Look.GOLD)
	for i in range(_to_vault.size() - 1, -1, -1):
		_to_vault[i].t += real_dt * 2.2
		if _to_vault[i].t >= 1.0:
			_to_vault.remove_at(i)
			vault += 1
			if on_pipe_coin.is_valid(): on_pipe_coin.call()

## Building shows the whole block. Watching stays close to him. The report steps back.
## The letter comes right up to where he is sitting.
func aim(dt: float, view: int, zoom: float, jolt: Vector2) -> void:
	var want := Vector3(0.4, -0.7 - floor_no * 0.25, -0.4)
	var dist := 45.0
	if view == Shot.WATCH and sim:
		var here := _courier.position
		want = here.lerp(center(sim.cell), 0.3) + Vector3(0, 1.35, 0)      # low enough to keep the back of the room out from under the clock
		dist = lerpf(18.4, 13.4, zoom)
		if sim.looking():
			want += Vector3(0.5, 0.55, 0.5)      # a step back and to the side, to see what's in both the rooms ahead
			dist = 17.6
		if sim.tools.any(func(q): return q.kind == "loan" and q.room == sim.cell and q.slot == 0): want.y += 0.95      # its number's what you're watching, so it stays out from under the clock
		if reach == "global" and sim.t < 2.4:      # you've earned a look at all of it
			want = Vector3(-0.6, 0.6, 0.2)
			dist = 38.0
		if _close_up():
			want = here + Vector3(0, 1.1, 0)      # he's stopped for something that isn't us, so we go and look
			dist = 10.5
			if sim.deciding():
				want = center(sim.cell) + ParcelBox.SPOT + Vector3(0.45, 0.55, 0.45)
				dist = 9.5
		if sim.at_gate():
			# A step to the side and a little lower, so you see his face while he counts it out.
			want = building.gate_at() + Vector3(-1.15, 2.55, 0)
			dist = lerpf(12.5, 11.0, zoom)
	elif view == Shot.REPORT:
		want += cam.basis.x * 6.2
		dist = 47.0
	elif view == Shot.LETTER:
		want = _courier.position + Vector3(0, 1.0, 0) - cam.basis.x * 1.55
		dist = 8.0
	elif view == Shot.LANDING and _landing:
		want = _landing.position + Vector3(0.88, 2.12, -0.04)
		dist = 12.8
	elif view == Shot.TITLE: dist = 60.0
	var k := 1.0 - exp(-dt * (5.5 if view == Shot.WATCH and sim and sim.deciding() else 3.0 if view in [Shot.WATCH, Shot.LETTER] else 5.0))
	if _dist == 0.0: k = 1.0
	_at = _at.lerp(want, k)
	_dist = lerpf(_dist if _dist > 0.0 else dist, dist, k)
	_shot = view
	# Everything is seen from above, except this: for his post we come down to his height.
	_low = lerpf(_low, 1.0 if view == Shot.LETTER else 0.82 if view == Shot.LANDING else (0.55 if view == Shot.WATCH and sim and (sim.at_gate() or sim.still_t > 0.0 or sim.end == "old") else 0.30 if view == Shot.WATCH and sim and sim.deciding() else 0.0), k)
	cam.look_at_from_position(_at + _toward_cam.lerp(LOW_CAM, _low).normalized() * _dist, _at)
	var per_px := 2.0 * _dist * tan(deg_to_rad(cam.fov * 0.5)) / 720.0
	cam.h_offset = -jolt.x * per_px
	cam.v_offset = jolt.y * per_px

# --- Flat labels over the picture --------------------------------------------

func _tag(at: Vector2, s: String, size: int, color: Color, back := Look.PAPER_LIGHT) -> void:
	var w := Look.head.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + 16.0
	_over.draw_rect(Rect2(at.x - w * 0.5, at.y - size * 0.95, w, size * 1.25), back)
	Look.text(_over, Look.head, at, s, size, color, 1)

func _draw_over() -> void:
	if _shot == Shot.LANDING: _draw_speech()
	if _shot in [Shot.TITLE, Shot.LETTER, Shot.LANDING]: return
	if sim == null:
		if building_it:
			_draw_room_lit()
			_draw_forks()
			_draw_names()
		_draw_reach()
		_draw_slots()
	else:
		if not sim.over: _draw_fork()
		if sim.prying and not sim.over:
			var d := on_screen(spot(Defs.room_right(sim.room)) + Vector3(0, 0.1, 0)) + Vector2(0, 26)
			_over.draw_rect(Rect2(d - Vector2(37, 4), Vector2(74, 12)), Look.INK)
			_over.draw_rect(Rect2(d - Vector2(35, 2), Vector2(70, 8)), Look.PAPER_LIGHT)
			_over.draw_rect(Rect2(d - Vector2(35, 2), Vector2(70 * sim.doors[sim.room], 8)), Look.INK)
		if sim.at_desk >= 0 and not sim.over:
			var form: Dictionary = sim.tools[sim.at_desk]
			var d := on_screen(_courier.position) + Vector2(0, 58 if form.room == sim.cell else 34)
			_over.draw_rect(Rect2(d - Vector2(47, 4), Vector2(94, 12)), Look.INK)
			_over.draw_rect(Rect2(d - Vector2(45, 2), Vector2(90, 8)), Look.PAPER_LIGHT)
			_over.draw_rect(Rect2(d - Vector2(45, 2), Vector2(90 * clampf(1.0 - form.form / form.pages, 0.0, 1.0), 8)), Look.INK)
		for tool in sim.tools:
			if sim.fuse > 0.0 and not sim.over:
				if _dead() and tool.room == sim.cell: _tag(on_screen(slot_pos(tool.room, tool.slot) + Vector3(0, 2.0, 0)), "OFF %d" % ceili(sim.fuse), 18, Look.PAPER_LIGHT, Look.INK)
			elif tool.off > 0.0 and not sim.over: _tag(on_screen(slot_pos(tool.room, tool.slot) + Vector3(0, 2.0, 0)), "ON STRIKE", 18, Look.INK, Look.PAPER_LIGHT)
		if sim.owing() >= 0.05 and not sim.over:      # on the far side of the ball from him
			var ball := on_screen(_ball.position)
			var off := (ball - on_screen(_courier.position)).normalized() * Vector2(46, 30)
			_tag(ball + off + Vector2(0, 7), "+%d%%" % roundi(sim.owing() * 100.0), 18, Look.INK)
		if yours.has("time") and not sim.over and sim.x > Defs.START_X and _shot == Shot.WATCH: _draw_watch_hand()
		if _shot == Shot.REPORT: _draw_route()
	show.draw(_over)
	_draw_speech()
	_draw_tally()
	var tally := _tally_box()
	for q in _pops:
		var a := clampf((1.1 - q.t) * 3.0, 0.0, 1.0)
		var size := int(q.size * (1.0 + 0.5 * maxf(0.0, 1.0 - q.t * 8.0)))
		var at := on_screen(q.p) - Vector2(0, 40.0 * (1.0 - pow(1.0 - minf(q.t, 1.0), 3)))
		var w := Look.wide(Look.head, q.s, size)
		if tally.intersects(Rect2(at - Vector2(w * 0.5, size), Vector2(w, size))): at.y = tally.position.y - 4.0
		_over.draw_string_outline(Look.head, at - Vector2(w * 0.5, 0), q.s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 9, Color(Look.PAPER_LIGHT, a))
		Look.text(_over, Look.head, at, q.s, size, Color(q.c, a), 1)
	for c in _to_vault:
		var k := clampf(c.t, 0.0, 1.0)
		var bend: Vector2 = Vector2(c.p.x, vault_at.y + 60.0)
		Look.coin(_over, (c.p as Vector2).bezier_interpolate(bend, bend, vault_at, k * k), lerpf(8.0, 5.0, k), cos(k * 14.0))

func _gets(from: int, to: int) -> bool: return from != to and (reach == "global" or (reach == "branch" and plan.next_to(from, to)))

## With Branch Offices or Going Global, point at a room and you see stencilled on its floor what gets at him
## there from somewhere else. Point at a trap, or carry one, and it shows you where else it will get him.
func _draw_reach() -> void:
	if reach == "" or hover.x < 0: return
	var held := ghost != "" or layout.any(func(q): return q.room == hover.x and q.slot == hover.y)
	if not held: _draw_stencils(layout.filter(func(q): return _gets(q.room, hover.x)).map(func(q): return q.kind))
	else: _draw_ways_out()

func _draw_stencils(kinds: Array) -> void:
	var c := center(hover.x) + Vector3(0, 0.02, 0)
	var o := on_screen(c)
	var per := 40.0                            # stencil units to a metre
	_over.draw_set_transform_matrix(Transform2D((on_screen(c + Vector3(0.7071, 0, 0.7071)) - o) / per, (on_screen(c + Vector3(-0.7071, 0, 0.7071)) - o) / per, o))
	var across := mini(kinds.size(), 4)
	@warning_ignore("integer_division")
	var rows := (kinds.size() + 3) / 4
	for i in kinds.size():
		@warning_ignore("integer_division")
		var at := Vector2((i % 4 - (across - 1) * 0.5) * 46.0, (i / 4 - (rows - 1) * 0.5) * 50.0)
		Look.tool_icon(_over, kinds[i], at, 38, Color(Look.INK, 0.7))
	_over.draw_set_transform(Vector2.ZERO)

func _draw_ways_out() -> void:
	var from := slot_pos(hover.x, hover.y) + Vector3(0, 0.03, 0)
	for room in plan.exits.size():
		if not _gets(hover.x, room): continue
		var to := center(room) + Vector3(0, 0.03, 0)
		var n := int(from.distance_to(to) / 0.45)
		for i in range(2, n, 2): _over.draw_line(on_screen(from.lerp(to, float(i) / n)), on_screen(from.lerp(to, (i + 1.0) / n)), Look.INK, 3.0, true)
		Look.disc(_over, on_screen(to), 5.0, Look.INK)

## The floor of the room you're pointing into, so a trap in a back corner is plainly in this one and not next door's.
func _draw_room_lit() -> void:
	if hover.x < 0 or ghost == "" and not layout.any(func(q): return q.room == hover.x and q.slot == hover.y): return
	var edge := PackedVector2Array()
	for k in [Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(1, 0, 1), Vector3(-1, 0, 1)]: edge.append(on_screen(center(hover.x) + k * (SIZE * 0.5 - 0.3) + Vector3(0, 0.02, 0)))
	Look.fill(_over, edge, Color(Look.PAPER_LIGHT, 0.20))
	Look.outline(_over, edge, Look.PAPER_LIGHT, 2.5)

## Where a trap can stand. Only printed while you are carrying one, or over the trap you are about to lift.
func _draw_slots() -> void:
	for room in plan.slots.size():
		for s in plan.slots[room]:
			var hot := hover == Vector2i(room, s)
			var taken := layout.any(func(q): return q.room == room and q.slot == s)
			if not hot and (ghost == "" or taken): continue
			if hot and ghost == "" and not taken: continue
			var c := slot_pos(room, s) + Vector3(0, 0.02, 0)
			var line := PackedVector2Array()
			for i in 25: line.append(on_screen(c + Vector3(cos(i * TAU / 24.0), 0, sin(i * TAU / 24.0)) * 0.95))
			if hot: Look.fill(_over, line.slice(0, 24), Color(Look.INK, 0.12))
			for i in 12 if not hot else 24: _over.draw_line(line[i * (2 if not hot else 1)], line[i * (2 if not hot else 1) + 1], Look.INK, 3.0 if hot else 2.0, true)
	for tool in _tools_now(): if tool.grade > 0 and tool.grade < 3: _tag(slot_point(tool.room, tool.slot) + Vector2(0, 30), "x%d" % (tool.grade + 1), 15, Look.INK, TrapProps.paper(tool.grade))
	if locking: _draw_lockable()
	if ghost != "":
		var m := _over.get_local_mouse_position()
		if hover.x >= 0: m = slot_point(hover.x, hover.y) - Vector2(0, 14)
		Look.tool_icon(_over, ghost, m, 46, Look.INK)

## Time Is Money: a gold watch over his shoulder, and every tick of it is a coin.
func _draw_watch_hand() -> void:
	var c := on_screen(_courier.top()) + Vector2(-64, -6)
	var beat := fposmod(sim.t, 1.0)
	var r := 23.0 + 4.0 * exp(-beat * 9.0)
	Look.disc(_over, c, r + 2.5, Look.INK)
	Look.disc(_over, c, r, Look.GOLD)
	Look.disc(_over, c, r - 5.0, Look.PAPER_LIGHT)
	for i in 12: _over.draw_line(c + Vector2.from_angle(i * TAU / 12.0) * (r - 9.0), c + Vector2.from_angle(i * TAU / 12.0) * (r - 6.0), Look.INK, 1.5, true)
	var at := (floorf(sim.t) + smoothstep(0.0, 0.12, beat)) * TAU / 12.0 - PI * 0.5
	_over.draw_line(c, c + Vector2.from_angle(at) * (r - 8.0), Look.INK, 3.0, true)

func _tally_size() -> int: return int(clampf(28.0 + _tally * 1.1, 28.0, 62.0) * (1.0 + 0.35 * maxf(0.0, 1.0 - _tally_t * 9.0)))

## Where that number is, from its foot to the top of its figures. Nothing else gets printed on it.
func _tally_box() -> Rect2:
	if _tally <= 0 or _tally_t > 0.9: return Rect2()
	var size := _tally_size()
	var at := on_screen(_courier.top()) + Vector2(0, -16 - 22.0 * maxf(0.0, _tally_t - 0.5))
	if sim and sim.at_gate(): at = on_screen(_courier.position) + Vector2(-96, 18)      # clear of the clock
	var w := Look.wide(Look.number, "-%d" % _tally, size)
	if not (sim and sim.at_gate()) and _props.values().any(func(p): return p.slam_t < 1.0 and p.drop > 1.0): at += Vector2(-72.0 - w * 0.5, 24)      # there's a stamp on his money
	var box := Rect2(at.x - w * 0.5, at.y - size * 0.8, w, size * 0.8)
	if _signs.any(func(s): return s.intersects(box)): box.position = on_screen(_courier.position) + Vector2(-72.0 - w, -size * 0.5)      # by his feet, not on a sign
	return box

## What he's lost in the last second, over his head.
func _draw_tally() -> void:
	var box := _tally_box()
	if not box.has_area(): return
	var a := clampf((0.9 - _tally_t) * 4.0, 0.0, 1.0)
	var foot := Vector2(box.position.x, box.end.y)
	_over.draw_string_outline(Look.number, foot, "-%d" % _tally, HORIZONTAL_ALIGNMENT_LEFT, -1, _tally_size(), 10, Color(Look.PAPER_LIGHT, a))
	Look.text(_over, Look.number, foot, "-%d" % _tally, _tally_size(), Color(Look.INK, a))

## What he says.
func _draw_speech() -> void:
	if _speech == "" or _speech_t > 2.8: return
	var a := clampf(minf(_speech_t * 8.0, (2.8 - _speech_t) * 4.0), 0.0, 1.0)
	var at := on_screen(_courier.face_point()) + Vector2(74, -58 + 10.0 * (1.0 - a))
	var lines: PackedStringArray = [_speech]
	var w := Look.wide(Look.hand, _speech, 21) + 26.0
	at.x = minf(at.x, 1262.0 - w)
	var tail := [12.0, 34.0, -12.0]
	if _speech_left:
		var edge := 18.0 if _shot != Shot.WATCH else 254.0      # clear of his card
		if at.x - 212.0 - w < edge:                             # and of him: a long one goes on two lines
			var gap := _speech.find(" ", _speech.length() / 2 - 2)
			if gap > 0: lines = [_speech.left(gap), _speech.substr(gap + 1)]
			w = maxf(Look.wide(Look.hand, lines[0], 21), Look.wide(Look.hand, lines[-1], 21)) + 26.0
		at = Vector2(maxf(edge, at.x - 212.0 - w), at.y + 46.0)
		tail = [w - 12.0, w - 34.0, w + 12.0]
	var r := Rect2(at.x, at.y - 30.0 - 24.0 * (lines.size() - 1), w, 40.0 + 24.0 * (lines.size() - 1))
	Look.fill(_over, PackedVector2Array([Vector2(r.position.x + tail[0], r.end.y - 1), Vector2(r.position.x + tail[1], r.end.y - 1), Vector2(r.position.x + tail[2], r.end.y + 20)]), Color(Look.COURIER, a))
	_over.draw_rect(r, Color(Look.COURIER, a))
	for i in lines.size(): Look.text(_over, Look.hand, Vector2(r.position.x + 13, r.position.y + 27 + 24 * i), lines[i], 21, Color(Look.PAPER_LIGHT, a))

# --- The landing ---------------------------------------------------------------

## He's through the gate and up the stairs. Two more flights, and a post with a sign on it.
func land() -> void:
	_climb = -1
	_climb_t = 0.0
	_landing = Node3D.new()
	building.city.billboard.hide()           # it stands right behind the stairs
	_landing.position = building.gate_at() + Vector3(0.6 + 9 * 0.45 + 0.22 + 1.8, 2.4, 0)
	add_child(_landing)
	var ink: Color = Look.NOTES[floor_no].ink
	var pale := Kit.print_pale(ink, 0.62)
	var trim := Kit.print_pale(ink, 0.85, Look.PAPER_DARK)
	Kit.box(_landing, Vector3(3.6, 0.3, 3.6), Vector3(0, -0.15, 0), trim)
	Kit.box(_landing, Vector3(3.4, 2.4, 3.4), Vector3(0, -1.5, 0), pale)
	for i in 9:
		var h := 0.25 * (i + 1)
		Kit.box(_landing, Vector3(2.2, h + 2.4, 0.45), Vector3(0, h * 0.5 - 1.2, -2.02 - i * 0.45), pale)
		Kit.box(_landing, Vector3(0.45, h + 2.4, 2.2), Vector3(2.02 + i * 0.45, h * 0.5 - 1.2, 0), pale)
	Kit.cyl(_landing, 0.30, 0.16, Vector3(1.35, 0.08, -1.35), trim)
	Kit.cyl(_landing, 0.09, POST, Vector3(1.35, POST * 0.5, -1.35), trim)
	Kit.ball(_landing, 0.19, Vector3(1.35, POST + 0.1, -1.35), trim)
	Kit.merge(_landing)
	for c in _coins: _to_vault.append({"p": on_screen(c.p), "t": 0.0})
	_coins.clear()

func post_top() -> Vector3: return _landing.position + Vector3(1.35, POST, -1.35)
func climb(i: int) -> void: _climb = i

func _draw_lockable() -> void:
	for d in building.doors:
		if not plan.can_lock(d): continue
		var hot: bool = d == lock_hover
		var p := door_point(d)
		Look.disc(_over, p, 24.0 if hot else 19.0 + sin(time * 4.0) * 2.0, Look.PAPER_LIGHT)
		Look.padlock(_over, p, 26.0 if hot else 20.0, Look.INK)

## At a fork, show the odds over each door, then which way it went. When it's you who chooses, ForkSign has the doors.
## He's in a room with two ways on, and he hasn't picked one.
func _at_fork() -> bool: return sim != null and not sim.over and sim.next_cell < 0 and sim.room < Defs.ROOMS - 1 and sim.x > Defs.START_X and plan.ways(sim.cell).size() > 1

## Each door he could go through has the room's name over it. If there's one you'd like him to take, your hand's on it.
## If you're him nobody points, and nobody tells you the odds (and ForkSign puts the names up).
func _draw_fork() -> void:
	_signs.clear()
	if _over_to > 0.0 or sim.brain is You: return
	if _at_fork():
		var ways := plan.ways(sim.cell)
		var odds := plan.exit_odds(sim.tools, sim.cell, sim.sense())
		for i in ways.size():
			var r := plate(_over, _door_top(sim.cell, ways[i]), name_of(ways[i]), "%d%%" % roundi(odds[i] * 100) if sim.looking() else "", false, 1.0, _plates)
			_signs.append(r.grow(4.0))
			if ways[i] != sim.want or odds[i] <= 0.0: continue      # there's no point in pointing where he'll never go
			# It knocks twice, and then it just points.
			var knock := maxf(0.0, sin(minf(_points, 0.9) * TAU / 0.45)) * (1.0 if _points < 0.9 else 0.0) + 0.25 * (0.5 + 0.5 * sin(_points * 4.0))
			CompanyHand.draw(_over, r.position + Vector2(r.size.x * 0.72, -4) + HAND_FROM * (CompanyHand.TIP * HAND + 12.0 * knock + 60.0 * pow(1.0 - minf(1.0, _points * 6.0), 2.0)), PI - 0.85, HAND, CompanyHand.POINTS, minf(1.0, _points * 8.0), true)
	elif _pick and _pick.t < (HAND_STAYS if _pick.want >= 0 else 1.0):
		var i: int = plan.ways(_pick.from).find(_pick.to)
		var a := clampf((HAND_STAYS - _pick.t) * 4.0, 0.0, 1.0)
		plate(_over, _door_top(_pick.from, _pick.to), name_of(_pick.to), "%d%%" % roundi(_pick.odds[i] * 100), true, 1.0 + 0.35 * maxf(0.0, 1.0 - _pick.t * 4.0), a)
		if _pick.want < 0 or _pick.odds[plan.ways(_pick.from).find(_pick.want)] <= 0.0: return
		# Thumb up, or thumb down. When he's only gone in because it looked cheap, that's the whole job, and it knows it.
		var k := 1.0 - pow(1.0 - minf(1.0, _pick.t * 5.0), 3.0)
		var at := _door_top(_pick.from, _pick.want) + Vector2(64, -58 if _pick.got else -34.0 + 30.0 * _pick.t)
		if _pick.fooled: Deco.burst(_over, at, 34.0 * k, 104.0 * k, 24, Color(Look.GOLD, a))
		CompanyHand.draw(_over, at, PI - 0.85 * (1.0 - k) + (0.10 * sin(_pick.t * 16.0) * exp(-_pick.t * 3.0)), HAND * (1.0 + (0.3 if _pick.fooled else 0.12) * sin(PI * minf(1.0, _pick.t * 3.0))), CompanyHand.PLEASED if _pick.got else CompanyHand.CROSS, a, _pick.got)

const HAND := 0.86
const HAND_FROM := Vector2(0.66, -0.75)      # which way it comes from
const HAND_STAYS := 1.35

func _foot_of(cell: int) -> Vector2: return on_screen(center(cell) + RoomThings.SPOT + Vector3(-0.25, 0, 0.95)) + Vector2(0, 12)

## While you build, each room's name is at the foot of the thing that gives it one.
func _draw_names() -> void:
	for cell in plan.exits.size():
		var words := name_of(cell)
		if cell == 8 or cell == 0 and not layout.any(func(t): return t.room == 0): continue      # reception's only worth a name once there's something in it
		var at := _foot_of(cell) if cell > 0 else slot_point(0, 0) + Vector2(0, 20)      # he's standing where that would be
		_over.draw_string_outline(Look.head, at - Vector2(Look.wide(Look.head, words, 15) * 0.5, 0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 7, Color(Look.night(floor_no), 0.9))
		Look.text(_over, Look.head, at, words, 15, Look.PAPER_LIGHT, 1)

## He'd walk up to the door he'd go for, left, right, left: a print for each, in the dust.
func _step_out() -> void:
	if _steps == null: _steps = Kit.crowd(self, _print_of_his(), range(16).map(func(_i): return Transform3D.IDENTITY), Kit.flat(Look.COURIER))
	var n := 0
	for f in forks:
		if f.want < 0 or f.likes < 0: continue
		var way: Vector3 = (center(f.likes) - center(f.from)).normalized()
		for i in 3:
			var side := Vector3(-way.z, 0, way.x) * (0.30 if i % 2 else -0.30)
			_steps.multimesh.set_instance_transform(n, Transform3D(Basis(Vector3.UP, atan2(way.x, way.z) + (0.14 if i % 2 else -0.14)).scaled(Vector3.ONE * 0.80), center(f.from) + way * (0.20 + i * 0.47) + side + Vector3(0, 0.015, 0)))
			n += 1
	_steps.multimesh.visible_instance_count = n

## The bottom of a trainer: three pieces of tread, a gap, and the heel.
static func _print_of_his() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for bar in [[0.00, 0.06, 0.24, 0.34], [0.06, 0.25, 0.34, 0.31], [0.34, 0.47, 0.30, 0.40], [0.50, 0.65, 0.42, 0.44], [0.68, 0.80, 0.44, 0.38], [0.80, 0.90, 0.38, 0.20]]:
		var q := [Vector3(-bar[2] * 0.5, 0, bar[0]), Vector3(bar[2] * 0.5, 0, bar[0]), Vector3(bar[3] * 0.5, 0, bar[1]), Vector3(-bar[3] * 0.5, 0, bar[1])]
		for i in [0, 1, 2, 0, 2, 3]:
			st.set_normal(Vector3.UP)
			st.add_vertex(q[i])
	return st.commit()

## Your hand's on the door you'd like him to go for. When he's walking up to the same one, you've got him.
func _draw_forks() -> void:
	for f in forks:
		if f.want < 0: continue
		# It comes from the middle of the room, where there's never a trap to cover up.
		var door := door_point(Vector2i(f.from, f.want))
		var to := (door - on_screen(center(f.from))).angle()
		if f.likes == f.want: CompanyHand.draw(_over, door + Vector2(-4, -26), 0.0, 0.40, CompanyHand.PLEASED, 1.0, false, true)
		else: CompanyHand.draw(_over, door - Vector2.from_angle(to) * (CompanyHand.TIP * 0.40 + 15.0), to, 0.40, CompanyHand.POINTS, 1.0, false, true)

func name_of(cell: int) -> String: return Defs.ROOMS_ON[dept][cell].get("name", Story.UI.room_first if cell == 0 else Story.UI.room_last)

## An enamel plate: what's through there, and how likely he is to go and see.
static func plate(ci: CanvasItem, at: Vector2, words: String, odds := "", gold := false, big := 1.0, a := 1.0) -> Rect2:
	var size := int(21 * big)
	var w := Look.wide(Look.head, words, size) + 20.0 * big
	var w2 := Look.wide(Look.number, odds, size) + 16.0 * big if odds != "" else 0.0
	var h := 31.0 * big
	var r := Rect2(at - Vector2((w + w2) * 0.5, h * 0.7), Vector2(w + w2, h))
	ci.draw_rect(r.grow(3.0), Color(Look.INK, a))
	ci.draw_rect(r, Color(Look.GOLD if gold else Look.PAPER_LIGHT, a))
	ci.draw_rect(Rect2(r.position + Vector2(2, 2), Vector2(w - 2.0, h - 4.0)), Color(Look.INK, a))
	Look.text(ci, Look.head, r.position + Vector2(w * 0.5, h * 0.72), words, size, Color(Look.GOLD_LIGHT if gold else Look.PAPER_LIGHT, a), 1)
	if odds != "": Look.text(ci, Look.number, r.position + Vector2(w + w2 * 0.5 - 1.0, h * 0.72), odds, size, Color(Look.INK, a), 1)
	return r

func _door_top(from: int, to: int) -> Vector2: return on_screen((center(from) + center(to)) * 0.5 + Vector3(0, 1.75, 0))

## In the report: the way they went, and what each room took.
func _draw_route() -> void:
	var last := center(0) + Vector3(-SIZE * 0.5 - 1.0, 0.05, 0)
	for k in sim.path.size():
		var c := center(sim.path[k]) + Vector3(0, 0.05, 0)
		_dots(last, c)
		last = c
	_dots(last, spot(sim.x) + Vector3(0, 0.05, 0))
	var up: Array[Rect2] = []
	for cell in _room_taken:
		var words := "%s %d" % [name_of(cell), _room_taken[cell]]
		var wide := Look.wide(Look.head, words, 18) + 16.0
		var at := _beside_traps(_foot_of(cell), wide, up)
		up.append(Rect2(at - Vector2(wide * 0.5, 20), Vector2(wide, 28)))
		_tag(at, words, 18, Look.INK)
	if gate_paid < gate_total: _tag(on_screen(building.gate_at() + Vector3(0, 5.6, 0)), Story.UI.wants % (gate_total - gate_paid), 20 + int(6.0 * building.beat), Look.INK)

## Where a tag this wide can hang without covering a trap or the tags already `up`: at the foot of the room's own thing, or else left of that, or over it.
func _beside_traps(at: Vector2, wide: float, up: Array[Rect2]) -> Vector2:
	var traps: Array = _props.values().map(func(p):
		var foot := on_screen(p.root.global_position)
		var top := on_screen(p.root.global_position + Vector3(0, 1.9, 0))
		return Rect2(top.x - 24.0, top.y, 48.0, foot.y - top.y))
	var nudges := [Vector2.ZERO, Vector2(-wide * 0.5, 0), Vector2(-wide * 0.5, 26), Vector2(0, -74), Vector2(-wide * 0.5, -74), Vector2(0, 28), Vector2(0, -28)]
	for clear_of in [traps + up, up]:      # covering a bit of a trap is better than covering another tag
		for nudge: Vector2 in nudges:
			var r := Rect2(at + nudge - Vector2(wide * 0.5, 17), Vector2(wide, 23))
			if not clear_of.any(func(t): return t.intersects(r)): return at + nudge
	return at

func _dots(a: Vector3, b: Vector3) -> void:
	var n := int(a.distance_to(b) / 0.6)
	for i in n: Look.disc(_over, on_screen(a.lerp(b, float(i) / n)), 3.6, Look.COURIER)
