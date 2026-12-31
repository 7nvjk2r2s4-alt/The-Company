class_name Courier3D
extends Node3D
## The Courier. Modelled in Blender (tools/blender/lyle.py) as separate parts, and posed here.
## The coins on their back are their health bar. Every year they spend here shows on them: hair, nose,
## posture and step change with age, and the paint slowly turns into an engraving.

const MODEL := preload("res://art/lyle.glb")
const LAYER := 0.05
const STACK := Vector3(0, 0.40, -0.215)         # on top of the parcel, from the waist
const LOOKS := [22.0, 34.0, 46.0, 58.0, 68.0]   # the age each head and head of hair belongs to
const HAIR: Array[Color] = [Color("4a2c1c"), Color("4a2c1c"), Color("6b5a50"), Color("a8a29a"), Color("f2eee4")]
const SKIN := Color("e6ab84")
const COINS := 220
## His coins, pile by pile: which piles fill together, how far across and back, and how high they go.
## Past eighty they get wider instead of taller, on a tray, so he never turns into a mast.
const PILES := [[[-0.185, 0.0], [0.0, 0.0], [0.185, 0.0], 27], [[-0.37, 0.0], [0.37, 0.0], 24], [[-0.555, 0.0], [0.555, 0.0], 20], [[-0.185, -0.185], [0.0, -0.185], [0.185, -0.185], 17]]

var tower := 0.0            # height of the coin stack
var age := 22.0: set = set_age
var mood := ""              # "" follows what is happening; "sad", "glad", "shock" and "calm" hold a face
var reading := 0.0          # 1 = sitting with a letter
var asleep := 0.0           # 1 = two minutes, in a chair
var waiting := false        # on the front step, looking up at the building
var stroll := -1.0           # a walk that isn't part of an attempt: how fast, or -1
var painted := false        # never turns into an engraving, whatever his age
var pure := false           # nothing left but ink
var upright := false        # chin level, for the last portrait
var seated := false         # sitting for a portrait, so he holds himself up straighter

var _parts := {}            # name -> mesh
var _joints := {}
var _paints := {}           # what it colors -> material
var _look := -1
var _coins: MultiMeshInstance3D
var _spots: Array[Vector3] = []             # where each coin goes: across, which layer, back
var _tray: MeshInstance3D
var _dome: MeshInstance3D
var _dome_mat := Kit.flat(Look.COURIER, 0.5)
var _laptop := Node3D.new()
var _letter: MeshInstance3D
var _chair: Node3D
var _phase := 0.0
var _sway := 0.0
var _squash := 0.0
var _down := 0.0            # 1 = his money is on the floor beside him
var _blown := 0.0           # the umbrella flying off after a Surprise Bill
var _blink := 2.0
var stepped: Callable       # called on every footfall
var _foot := 0

func _ready() -> void:
	scale = Vector3.ONE * 1.25
	_build()
	_look = -1
	set_age(age)

func _build() -> void:
	var model: Node = MODEL.instantiate()
	var at := {}
	for n: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		_parts[String(n.name)] = n
		at[String(n.name)] = n.position
	var body := _joint("body", self, Vector3.ZERO, Vector3.ZERO)
	var waist: Vector3 = at.torso
	var torso := _joint("torso", body, waist, Vector3.ZERO)
	var neck := _joint("neck", torso, at.head0, waist)
	for s in ["L", "R"]:
		var arm := _joint("arm" + s, torso, at["arm" + s], waist)
		var fore := _joint("fore" + s, arm, at["fore" + s], at["arm" + s])
		var leg := _joint("leg" + s, body, at["leg" + s], Vector3.ZERO)
		var shin := _joint("shin" + s, leg, at["shin" + s], at["leg" + s])
		_wear(arm, ["arm" + s], "jacket", Look.COURIER)
		_wear(fore, ["fore" + s], "jacket", Look.COURIER)
		_wear(fore, ["hand" + s], "skin", SKIN)
		_wear(leg, ["leg" + s], "trousers", Color("35506b"))
		_wear(shin, ["shin" + s], "trousers", Color("35506b"))
		_wear(shin, ["sock" + s, "shoe" + s], "cloth", Look.PAPER_LIGHT)
		_wear(shin, ["sole" + s], "black", Look.INK)
		_wear(neck, ["eye" + s], "black", Look.INK)
		_wear(neck, ["brow" + s], "brow", Color("3a2418"))
	_wear(torso, ["torso"], "jacket", Look.COURIER)
	_wear(torso, ["pockets"], "pockets", Look.COURIER.darkened(0.25))
	_wear(torso, ["zip"], "cloth", Look.PAPER_LIGHT)
	_wear(torso, ["strap"], "trousers", Color("35506b"))
	_wear(torso, ["parcel"], "parcel", Color("c0935c"))
	_wear(torso, ["string", "label"], "cloth", Look.PAPER_LIGHT)
	for i in 5:
		_wear(neck, ["head%d" % i], "skin", SKIN)
		_wear(neck, ["hair%d" % i], "hair", HAIR[0])
		if i > 0: _wear(neck, ["tash%d" % i], "hair", HAIR[0])
	_wear(neck, ["mouthFlat", "mouthSmile", "mouthOpen"], "mouth", Color("7a2a22"))
	_wear(neck, ["glasses"], "black", Look.INK)
	model.free()
	var pack := _joint("pack", torso, STACK, Vector3.ZERO)
	_coins = Kit.many(pack, Kit.coin_mesh(0.09, 0.042), COINS, Kit.paint(Color.WHITE))
	for group in PILES:
		var wide: int = group.size() - 1
		for i in wide * int(group[-1]):
			@warning_ignore("integer_division")
			_spots.append(Vector3(group[i % wide][0], i / wide, group[i % wide][1]))
	_tray = Kit.box(pack, Vector3(1.34, 0.05, 0.42), Vector3(0, -0.015, -0.06), Kit.paint(Color("c0935c")))
	_tray.visible = false
	var half := SphereMesh.new()
	half.radius = 0.62; half.height = 0.5; half.is_hemisphere = true
	_dome = Kit.add(body, half, Vector3.ZERO, _dome_mat)
	_laptop.position = Vector3(0, 0.80, 0.42)
	body.add_child(_laptop)
	Kit.box(_laptop, Vector3(0.42, 0.03, 0.28), Vector3.ZERO, Kit.paint(Color("35506b")))
	Kit.box(_laptop, Vector3(0.42, 0.28, 0.02), Vector3(0, 0.15, 0.15), Kit.paint(Color("35506b"))).rotation.x = 0.25
	_chair = Node3D.new()
	add_child(_chair)
	Kit.box(_chair, Vector3(0.50, 0.06, 0.46), Vector3(0, 0.30, -0.04), Kit.print_heavy())
	Kit.box(_chair, Vector3(0.50, 0.42, 0.05), Vector3(0, 0.62, -0.42), Kit.print_heavy())
	for x in [-0.21, 0.21]:
		for z in [-0.24, 0.15]: Kit.cyl(_chair, 0.022, 0.30, Vector3(x, 0.15, z), Kit.print_dark())
		Kit.cyl(_chair, 0.02, 0.5, Vector3(x, 0.42, -0.38), Kit.print_dark())
	_chair.visible = false
	_letter = Kit.box(torso, Vector3(0.26, 0.34, 0.012), Vector3(0, 0.24, 0.40), Kit.paint(Look.PAPER_LIGHT))
	_letter.rotation.x = -0.7
	_letter.visible = false

func _joint(n: String, parent: Node3D, at: Vector3, parent_at: Vector3) -> Node3D:
	var j := Node3D.new()
	j.position = at - parent_at
	parent.add_child(j)
	_joints[n] = j
	return j

func _wear(joint: Node3D, names: Array, paint: String, color: Color) -> void:
	if not _paints.has(paint): _paints[paint] = Kit.paint(color)
	var home := Vector3.ZERO
	var up: Node = joint
	while up != self:
		home += (up as Node3D).position
		up = up.get_parent()
	for n in names:
		var m: MeshInstance3D = _parts[n]
		var at := m.position
		m.owner = null
		m.reparent(joint, false)
		m.position = at - home
		m.material_override = _paints[paint]
		if not n.begins_with("eye") and not n.begins_with("mouth"): m.material_overlay = Kit.his_outline() if not seated else Kit.outline(Kit.ROUND, Color.BLACK, 1.3)

func set_age(years: float) -> void:
	age = years
	if _parts.is_empty(): return
	var look := 0
	for i in LOOKS.size(): if years >= LOOKS[i] - (6.0 if i < 4 else 0.0): look = i
	var t := clampf((years - 22.0) / 48.0, 0.0, 1.0)
	for p in _paints:
		if p in ["black", "mouth"]: continue           # his eyes stay his
		if seated: _paints[p].set_shader_parameter("broad", 0.25)
		var late: float = {"trousers": 0.0, "parcel": 0.12, "jacket": 0.18, "pockets": 0.18, "skin": 0.45, "hair": 0.3}.get(p, 0.3)
		var drawn := 0.0 if painted else clampf((t - late) / (1.0 - late), 0.0, 1.0) * (1.0 if p != "skin" or pure else 0.8)
		if not seated and p in ["jacket", "pockets"]: drawn = minf(drawn, 0.66)      # out on the floor there's always enough red to find him by
		_paints[p].set_shader_parameter("drawn", drawn)
	if look == _look: return
	_look = look
	for i in 5:
		for n in ["head", "hair", "tash"]:
			if _parts.has(n + str(i)): _parts[n + str(i)].visible = i == look
	_parts.glasses.visible = look >= 3
	_paints.hair.set_shader_parameter("paper", HAIR[look])
	_paints.brow.set_shader_parameter("paper", HAIR[look].darkened(0.15) if look > 1 else Color("3a2418"))

## The same bones with another man's hair and moustache, all in ink. The last one who carried a parcel.
func set_disguise(on: bool) -> void:
	_look = -1
	pure = on
	set_age(age if not on else 70.0)
	if not on: return
	for i in 5:
		_parts["head%d" % i].visible = i == 2
		_parts["hair%d" % i].visible = i == 1
		if i > 0: _parts["tash%d" % i].visible = i == 4
	_parts.glasses.visible = false
	_paints.hair.set_shader_parameter("paper", Color("8a8378"))

## Bea, who cleans floor 2. The same clay as him, in a green tabard, with a mop.
func as_bea() -> void:
	set_age(34.0)
	_look = 9
	for i in 5:
		_parts["head%d" % i].visible = i == 3
		_parts["hair%d" % i].visible = i == 0
		if i > 0: _parts["tash%d" % i].visible = false
	for n in ["glasses", "parcel", "string", "label", "strap", "zip"]: _parts[n].visible = false
	for p in _paints: _paints[p].set_shader_parameter("drawn", 0.0)
	_paints.hair.set_shader_parameter("paper", Color("d9d3c6"))
	_paints.brow.set_shader_parameter("paper", Color("a8a29a"))
	_paints.jacket.set_shader_parameter("paper", Color("6fae8d"))
	_paints.pockets.set_shader_parameter("paper", Color("558f72"))
	_paints.trousers.set_shader_parameter("paper", Color("5b4a63"))
	mood = "glad"
	for n in _parts: if _parts[n].material_overlay: _parts[n].material_overlay = Kit.outline(Kit.ROUND, Color.BLACK, 1.3)
	var mop := Node3D.new()
	_joints.foreR.add_child(mop)
	mop.position = Vector3(0.0, -0.18, 0.06)
	mop.rotation.x = 1.0
	Kit.cyl(mop, 0.018, 1.5, Vector3(0, 0.05, 0), Kit.paint(Color("c0935c")))
	for i in 7: Kit.ball(mop, 0.07, Vector3(sin(i * 0.9) * 0.10, -0.70 + 0.02 * (i % 2), cos(i * 0.9) * 0.10), Kit.paint(Look.PAPER_LIGHT))

func lose_shield() -> void: _blown = 1.0
func squash() -> void: _squash = 1.0
func top() -> Vector3: return _joints.pack.to_global(Vector3(0, tower + 0.05, 0))
func hand() -> Vector3: return to_global(Vector3(0, 0.85, 0.45))
func face_point() -> Vector3: return _joints.neck.to_global(Vector3(0, 0.22, 0.05))

func pose(sim: FloorSim, coins: int, dt: float, time: float, hurt: float, sit: float) -> void:
	var speed := absf(sim.vel) if sim else 0.0
	if sim and sim.escaped: speed = 60.0
	if stroll >= 0.0: speed = stroll
	var walking := speed > 1.0
	var old := clampf((age - 22.0) / 48.0, 0.0, 1.0)
	_phase += speed * dt * lerpf(0.105, 0.14, old)
	var foot := int(floorf(_phase / PI + 0.5))
	if foot != _foot:
		_foot = foot
		if walking and stepped.is_valid(): stepped.call()
	_squash = maxf(0.0, _squash - dt * 4.0)
	for p in ["jacket", "skin", "trousers"]: _paints[p].set_shader_parameter("flash", hurt * 0.55)
	var busy := sim != null and stroll < 0.0 and (sim.prying or sim.paying or sim.hustle_t > 0.0)
	var stride := lerpf(0.75, 0.36, old)
	var hop := absf(sin(_phase)) * lerpf(0.075, 0.018, old)
	var body: Node3D = _joints.body
	var seat := maxf(reading, asleep)
	_chair.visible = asleep > 0.05
	body.position.y = -(0.40 * maxf(sit, reading) if asleep <= 0.0 else 0.26 * asleep) + (hop if walking else 0.0)
	body.scale = Vector3(1.0 + 0.2 * _squash, 1.0 - 0.4 * _squash, 1.0 + 0.2 * _squash)
	body.rotation.z = sin(_phase) * lerpf(0.03, 0.09, old) if walking else 0.0
	# The older they are, the further they lean into it.
	var lean := lerpf(-0.04, 0.52, old * old) + (lerpf(0.12, 0.05, old) if walking else 0.0)
	if sim and sim.prying: lean += 0.22 + sin(time * 16.0) * 0.04
	if seated: lean *= 0.30
	if upright: lean = -0.02
	_joints.torso.rotation.x = lean + 0.25 * sit
	_joints.pack.rotation.x = -lean * 0.8         # the load stays upright; only he bends
	# At the gate he puts his money down beside him, on the far side from us, and counts it out.
	_down = move_toward(_down, 1.0 if sim and sim.at_gate() and not sim.over else 0.0, dt * 2.5)
	var ease_down := smoothstep(0.0, 1.0, _down)
	var floor_spot := Basis(Vector3.RIGHT, -lean) * Vector3(0.50, 0.04 - _joints.torso.position.y, -0.30)
	_joints.pack.position = STACK.lerp(floor_spot, ease_down) + Vector3(0, 0.25 * sin(PI * ease_down), 0)
	_joints.pack.rotation.y = PI * 0.5 * ease_down
	_joints.torso.rotation.y = sin(_phase) * 0.10 if walking else 0.0
	var breath := sin(time * 1.9) * 0.018
	if not _joints.neck.has_meta("home"): _joints.neck.set_meta("home", _joints.neck.position)
	_joints.neck.position = _joints.neck.get_meta("home") + Vector3(0, -0.055, 0.085) * old * old * (0.3 if seated else 1.0) * (0.0 if upright else 1.0)
	_joints.neck.rotation = Vector3(-lean * lerpf(0.9, 0.42, old) + 0.45 * sit + 0.35 * reading + breath, sin(time * 0.7) * 0.16 if not walking else 0.0, sin(_phase) * 0.05 if walking else sin(time * 0.5) * 0.05)
	if asleep > 0.0: _joints.neck.rotation = Vector3(0.62 + 0.05 * sin(time * 1.4), 0.12, 0.22) * asleep
	if waiting: _joints.neck.rotation += Vector3(-0.30 - 0.05 * sin(time * 0.6), 0.55 + 0.25 * sin(time * 0.45), 0)
	if upright: _joints.neck.rotation = Vector3(breath, 0, 0)
	for i in 2:
		var s: String = ["L", "R"][i]
		var swing := sin(_phase + i * PI)
		var down := maxf(sit, seat)
		_joints["leg" + s].rotation.x = lerpf(-swing * stride if walking else 0.0, -1.5, down)
		_joints["shin" + s].rotation.x = lerpf(maxf(0.0, -cos(_phase + i * PI)) * stride * 1.3 if walking else 0.0, 1.55 if seat > 0.0 else 0.35, down)
		var work := sin(time * 16.0 + i * 2.0) * 0.14
		_joints["arm" + s].rotation = Vector3(lerpf(swing * stride * 0.85 if walking else 0.05, -0.95 + work, 1.0 if busy else 0.0), 0, 0)
		_joints["fore" + s].rotation = Vector3(-0.35 - (0.35 if walking else 0.0) - (0.45 if busy else 0.0), 0, 0)
		if reading > 0.0:
			_joints["arm" + s].rotation = Vector3(-0.75, 0, 0) * reading
			_joints["fore" + s].rotation = Vector3(-1.05, 0, (-0.5 if i == 0 else 0.5)) * reading
		elif asleep > 0.0:
			_joints["arm" + s].rotation = Vector3(-0.42, 0, 0) * asleep
			_joints["fore" + s].rotation = Vector3(-1.05, 0, (-0.75 if i == 0 else 0.75)) * asleep
	_letter.visible = reading > 0.4
	_make_face(sim, dt, hurt, sit)
	_stack(coins, speed, dt, time)
	var insured := sim != null and sim.insure_t > 0.0
	_blown = maxf(0.0, _blown - dt * 1.6)
	_dome.visible = insured or _blown > 0.0
	_dome.rotation.x = 0.0
	if insured:
		_dome.position = Vector3(0, maxf(1.6, 0.62 + STACK.y + tower + 0.05), -0.12)
		_dome_mat.albedo_color.a = 0.5 if sim.insure_t > 1.2 or fmod(time, 0.2) > 0.08 else 0.2
	elif _blown > 0.0:
		_dome.position += Vector3(0.6, 2.4, -0.8) * dt
		_dome.rotation.x = -(1.0 - _blown) * 2.6
		_dome_mat.albedo_color.a = 0.45 * _blown
	_laptop.visible = sim != null and sim.hustle_t > 0.0

func _make_face(sim: FloorSim, dt: float, hurt: float, sit: float) -> void:
	_blink -= dt
	if _blink < -0.12: _blink = randf_range(1.6, 4.5)
	if asleep > 0.3: _blink = -0.05
	var now := mood
	if now == "":
		if hurt > 0.25: now = "shock"
		elif sit > 0.0: now = "sad"
		elif sim == null: now = "glad" if _look < 2 else "calm"
		elif sim.escaped: now = "glad"
		else: now = "sad" if sim.coins <= Defs.DESPERATE_AT else "calm"
	_parts.mouthOpen.visible = now == "shock"
	_parts.mouthSmile.visible = now == "glad"
	_parts.mouthFlat.visible = now == "sad" or now == "calm"
	# At 22 his eyebrows still expect good news. By 60 they have come down.
	var young := 1.0 - clampf((age - 22.0) / 30.0, 0.0, 1.0)
	var up: float = {"shock": 0.032, "sad": 0.014, "glad": 0.020}.get(now, 0.0) + 0.016 * young
	var tip: float = {"shock": 0.25, "sad": 0.42, "glad": 0.16}.get(now, 0.0) + (0.20 * young if now == "calm" else 0.0)
	for s in ["L", "R"]:
		var side := 1.0 if s == "L" else -1.0
		_parts["eye" + s].scale.y = 0.12 if _blink < 0.0 else (1.25 if now == "shock" else 1.0)
		_parts["brow" + s].rotation.z = -tip * side
		var home: Vector3 = _parts["brow" + s].get_meta("home", _parts["brow" + s].position)
		_parts["brow" + s].set_meta("home", home)
		_parts["brow" + s].position = home + Vector3(0, up, 0)

func _stack(coins: int, speed: float, dt: float, time: float) -> void:
	_sway = lerpf(_sway, clampf(speed / 160.0, 0.0, 0.6) + sin(time * 2.1) * 0.04, minf(1.0, dt * 6.0))
	var mm := _coins.multimesh
	var n := mini(coins, COINS)
	mm.visible_instance_count = n
	tower = minf(ceilf(n / 3.0), PILES[0][-1]) * LAYER
	_tray.visible = n > 3 * int(PILES[0][-1])
	for i in n:
		var s := _spots[i]
		var row := int(s.y)
		var k := row / 30.0
		var p := Vector3(s.x * (1.0 + 0.10 * k) + sin(time * 5.0 + row * 0.2) * k * 0.03, row * LAYER + 0.02, s.z - _sway * k * k * 0.7)
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, p))
		mm.set_instance_color(i, Look.GOLD if (row + i) % 2 == 0 else Look.GOLD.darkened(0.16))
