class_name Courier3D
extends Node3D
## The Courier. Modelled in Blender (tools/blender/lyle.py) as separate parts, and posed here.
## The coins on his back are his health bar. Every year he spends here shows on him: hair, nose,
## posture and step change with age, and the paint slowly turns into an engraving.

const MODEL := preload("res://art/lyle.glb")
const LAYER := 0.05
const STACK := Vector3(0, 0.40, -0.215)         # on top of the parcel, from the waist
const LOOKS := [22.0, 34.0, 46.0, 58.0, 68.0]   # the age each head and head of hair belongs to
const HAIR: Array[Color] = [Color("4a2c1c"), Color("4a2c1c"), Color("6b5a50"), Color("a8a29a"), Color("f2eee4")]
const SKIN := Color("e6ab84")
const COINS := 220
# His legs, in his own metres: the hip, the knee and the ankle above the floor, and heel to toe.
const HIP := 0.60
const THIGH := 0.27
const SHIN := 0.26
const ANKLE := 0.07
const TOE := 0.13
## His coins, pile by pile: which piles fill together, how far across and back, and how high they go.
## Past eighty they get wider instead of taller, on a tray, so he never turns into a mast.
const PILES := [[[-0.185, 0.0], [0.0, 0.0], [0.185, 0.0], 27], [[-0.37, 0.0], [0.37, 0.0], 24], [[-0.555, 0.0], [0.555, 0.0], 20], [[-0.185, -0.185], [0.0, -0.185], [0.185, -0.185], 17]]

var tower := 0.0            # height of the coin stack
var age := 22.0: set = set_age
var mood := ""              # "" follows what is happening; "sad", "glad", "shock" and "calm" hold a face
var reading := 0.0          # 1 = sitting with a letter
var asleep := 0.0           # 1 = two minutes, in a chair
var desk := 0.0             # 1 = sitting at one of the Company's, filling something in
var clipboard := false      # or doing it standing up
var waiting := false        # on the front step, looking up at the building
var stroll := -1.0           # a walk that isn't part of an attempt: how fast, or -1
var painted := false        # never turns into an engraving, whatever his age
var pure := false           # nothing left but ink
var upright := false        # chin level, for the last portrait
var seated := false         # sitting for a portrait, so he holds himself up straighter
var cut_out := false        # it isn't him. It's a picture of him on a sheet of cardboard
var weighing := 0.0         # 1 = looking down at a label with his hand on his chin

## Everything of his is one mesh on one skeleton, so all of him costs a few draws instead of a hundred.
var _cut := {}              # name -> {mesh, joint, coat, line, at}
var _worn := {}             # name -> true if he has it on
var _pegs := {}             # the parts of his face that move -> their joints
var _joints := {}
var _coats := {}            # what it colors -> which color
var _colors := PackedColorArray()      # and alpha is how far it has turned into an engraving
var _skin := Kit.sewn_ink(PackedColorArray([Color.WHITE]), true)
var _bones := Skeleton3D.new()
var _him := MeshInstance3D.new()
var _cast := MeshInstance3D.new()          # the shadow he throws and the paper rim round him, both cut rougher than he is
var _rim := MeshInstance3D.new()
var _sewn_as := []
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
var ahead := 0.0            # 1 = he carries the tray in front of him, because we're behind him
var _down := 0.0            # 1 = his money is on the floor beside him
var _blown := 0.0           # the umbrella flying off after a Surprise Bill
var _blink := 2.0
var stepped: Callable       # called on every footfall
var _foot := 0
var _go := 0.0              # 0 = standing, 1 = in his stride. He takes a moment to get going, and to stop
var _pace := 0.0            # how fast he's going, in his own metres a second
var _load := 0.0            # how heavy his money is, 0 to 1
var glance := 0.0           # which way he's looking while he makes up his mind
var _got := {}              # what he's had out of a parcel -> the thing itself
var _bubbles: MultiMeshInstance3D
var _scarf: MeshInstance3D

func _ready() -> void:
	scale = Vector3.ONE * 1.25
	_build()
	_look = -1
	set_age(age)
	if cut_out: _flatten()

func _build() -> void:
	var model: Node = MODEL.instantiate()
	var parts := {}
	var at := {}
	for n: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		parts[String(n.name)] = n.mesh
		at[String(n.name)] = n.position
	model.free()
	var body := _joint("body", self, Vector3.ZERO, Vector3.ZERO)
	var waist: Vector3 = at.torso
	var torso := _joint("torso", body, waist, Vector3.ZERO)
	var neck := _joint("neck", torso, at.head0, waist)
	# Each part hangs from a joint, in a color. The ones that move by themselves get a joint of their own.
	var wear := func(joint: String, names: Array, coat: String, color: Color, line := 1.0) -> void:
		if not _coats.has(coat):
			_coats[coat] = _colors.size()
			_colors.append(Color(color, 0.0))
		for n in names: _cut[n] = {"mesh": parts[n], "joint": joint, "coat": _coats[coat], "line": line, "at": at[n]}
	for s in ["L", "R"]:
		var arm := _joint("arm" + s, torso, at["arm" + s], waist)
		_joint("fore" + s, arm, at["fore" + s], at["arm" + s])
		var leg := _joint("leg" + s, body, at["leg" + s], Vector3.ZERO)
		_joint("shin" + s, leg, at["shin" + s], at["leg" + s])
		wear.call("arm" + s, ["arm" + s], "jacket", Look.COURIER)
		wear.call("fore" + s, ["fore" + s], "jacket", Look.COURIER)
		wear.call("fore" + s, ["hand" + s], "skin", SKIN)
		wear.call("leg" + s, ["leg" + s], "trousers", Color("35506b"))
		wear.call("shin" + s, ["shin" + s], "trousers", Color("35506b"))
		_joint("foot" + s, _joints["shin" + s], Vector3(at["leg" + s].x, ANKLE, 0.0), at["shin" + s])
		wear.call("shin" + s, ["sock" + s], "cloth", Look.PAPER_LIGHT)
		wear.call("foot" + s, ["shoe" + s], "cloth", Look.PAPER_LIGHT)
		wear.call("foot" + s, ["sole" + s], "black", Look.INK)
		_pegs["eye" + s] = _joint("eye" + s, neck, at["eye" + s], at.head0)
		_pegs["brow" + s] = _joint("brow" + s, neck, at["brow" + s], at.head0)
		wear.call("eye" + s, ["eye" + s], "black", Look.INK, 0.0)
		wear.call("brow" + s, ["brow" + s], "brow", Color("3a2418"))
	wear.call("torso", ["torso"], "jacket", Look.COURIER)
	wear.call("torso", ["pockets"], "pockets", Look.COURIER.darkened(0.25))
	wear.call("torso", ["zip"], "cloth", Look.PAPER_LIGHT)
	wear.call("torso", ["strap"], "trousers", Color("35506b"))
	wear.call("torso", ["parcel"], "parcel", Color("c0935c"))
	wear.call("torso", ["string", "label"], "cloth", Look.PAPER_LIGHT)
	for i in 5:
		wear.call("neck", ["head%d" % i], "skin", SKIN)
		wear.call("neck", ["hair%d" % i], "hair", HAIR[0])
		if i > 0: wear.call("neck", ["tash%d" % i], "hair", HAIR[0])
	for n in ["mouthFlat", "mouthSmile", "mouthOpen"]:
		_pegs[n] = _joint(n, neck, at.head0, at.head0)
		wear.call(n, [n], "mouth", Color("7a2a22"), 0.0)
	wear.call("neck", ["glasses"], "black", Look.INK)
	for n in _cut: _worn[n] = true
	add_child(_bones)
	for n in _joints: _bones.add_bone(n)      # his coins aren't one of them
	_bones.add_child(_him)
	_him.skeleton = ^".."
	_skin.set_shader_parameter("rigged", true)
	if seated: _skin.shader = Kit.SITTER_SHADER
	_him.material_override = _skin
	_him.material_overlay = Kit.his_outline() if not seated else Kit.outline(Kit.ROUND, Color.BLACK, 1.3, true)
	_him.custom_aabb = AABB(Vector3(-1.5, -0.5, -1.5), Vector3(3, 3.6, 3))
	_him.skin = Skin.new()
	for i in _joints.size(): _him.skin.add_bind(i, Transform3D.IDENTITY)
	if not seated:
		_him.layers = SunMap.SEEN
		_cast.layers = SunMap.MOVING
		_cast.material_override = _skin
		_rim.layers = SunMap.SEEN
		_rim.material_override = Kit.his_rim()
		for n in [_cast, _rim]:
			n.skeleton = ^".."
			n.skin = _him.skin
			n.custom_aabb = _him.custom_aabb
			_bones.add_child(n)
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
	Kit.join(_laptop)
	_chair = Node3D.new()
	add_child(_chair)
	Kit.box(_chair, Vector3(0.50, 0.06, 0.46), Vector3(0, 0.30, -0.04), Kit.print_heavy())
	Kit.box(_chair, Vector3(0.50, 0.42, 0.05), Vector3(0, 0.62, -0.42), Kit.print_heavy())
	for x in [-0.21, 0.21]:
		for z in [-0.24, 0.15]: Kit.cyl(_chair, 0.022, 0.30, Vector3(x, 0.15, z), Kit.print_dark())
		Kit.cyl(_chair, 0.02, 0.5, Vector3(x, 0.42, -0.38), Kit.print_dark())
	Kit.join(_chair)
	_chair.visible = false
	_letter = Kit.box(torso, Vector3(0.26, 0.34, 0.012), Vector3(0, 0.24, 0.40), Kit.paint(Look.PAPER_LIGHT))
	_letter.rotation.x = -0.7
	_letter.visible = false

func _joint(n: String, parent: Node3D, at: Vector3, parent_at: Vector3) -> Node3D:
	var j := Node3D.new()
	j.position = at - parent_at
	j.set_meta("at", at)
	parent.add_child(j)
	_joints[n] = j
	return j

## Sews together whatever he has on. Only happens when something about him has changed.
func _dress() -> void:
	var now := _cut.keys().filter(func(n): return _worn[n])
	if now == _sewn_as: return
	_sewn_as = now
	var home := {}
	for j in _joints: home[j] = _joints[j].get_meta("at")
	var bone := _joints.keys()
	var pieces := []
	for n in now:
		var p: Dictionary = _cut[n]
		pieces.append({"mesh": p.mesh, "at": Transform3D(Basis.IDENTITY, p.at - home[p.joint]), "coat": p.coat, "line": p.line, "bone": bone.find(p.joint),
			"lift": 1.0 if p.coat in [_coats.jacket, _coats.skin, _coats.trousers] else 0.0})      # what goes white when he's hit
	_him.mesh = Kit.sew(pieces, true, 0.0035 if seated else 0.010)
	if seated: return
	_rim.mesh = Kit.sew(pieces.filter(func(p): return p.line > 0.0), true, 0.020)
	_cast.mesh = _rim.mesh
	Kit.set_coats(_skin, _colors)

func _paint(coat: String, color: Color) -> void: _colors[_coats[coat]] = Color(color, _colors[_coats[coat]].a)

## The skeleton follows the joints.
func _move_bones() -> void:
	var at := {}
	for i in _bones.get_bone_count():
		var j: Node3D = _joints[_bones.get_bone_name(i)]
		var to: Transform3D = at.get(j.get_parent(), Transform3D.IDENTITY) * j.transform
		at[j] = to
		_bones.set_bone_pose(i, to if j.visible else Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), to.origin))

func set_age(years: float) -> void:
	age = years
	if _cut.is_empty(): return
	var look := 0
	for i in LOOKS.size(): if years >= LOOKS[i] - (6.0 if i < 4 else 0.0): look = i
	var t := clampf((years - 22.0) / 48.0, 0.0, 1.0)
	if seated: _skin.set_shader_parameter("broad", 0.25)
	for p in _coats:
		if p in ["black", "mouth"]: continue           # his eyes stay his
		var late: float = {"trousers": 0.0, "parcel": 0.12, "jacket": 0.18, "pockets": 0.18, "skin": 0.45, "hair": 0.3}.get(p, 0.3)
		var drawn := 0.0 if painted else clampf((t - late) / (1.0 - late), 0.0, 1.0) * (1.0 if p != "skin" or pure else 0.8)
		if not seated and p in ["jacket", "pockets"]: drawn = minf(drawn, 0.66)      # out on the floor there's always enough red to find him by
		if p == "skin" and _got.has("cream"): drawn = 0.0      # years off him
		_colors[_coats[p]].a = drawn
	if look != _look:
		_look = look
		for i in 5:
			for n in ["head", "hair", "tash"]:
				if _worn.has(n + str(i)): _worn[n + str(i)] = i == look
		_worn.glasses = look >= 3
		_paint("hair", HAIR[look])
		_paint("brow", HAIR[look].darkened(0.15) if look > 1 else Color("3a2418"))
		_dress()
	Kit.set_coats(_skin, _colors)

## The same bones with another man's hair and moustache, all in ink. The last one who carried a parcel.
func set_disguise(on: bool) -> void:
	_look = -1
	pure = on
	set_age(age if not on else 70.0)
	if not on: return
	for i in 5:
		_worn["head%d" % i] = i == 2
		_worn["hair%d" % i] = i == 1
		if i > 0: _worn["tash%d" % i] = i == 4
	_worn.glasses = false
	_paint("hair", Color("8a8378"))
	_dress()
	Kit.set_coats(_skin, _colors)

## Bea, who cleans floor 2. The same clay as him, in a green tabard, with a mop.
func as_bea() -> void:
	set_age(34.0)
	_look = 9
	for i in 5:
		_worn["head%d" % i] = i == 3
		_worn["hair%d" % i] = i == 0
		if i > 0: _worn["tash%d" % i] = false
	for n in ["glasses", "parcel", "string", "label", "strap", "zip"]: _worn[n] = false
	for i in _colors.size(): _colors[i].a = 0.0
	for c in [["hair", "d9d3c6"], ["brow", "a8a29a"], ["jacket", "6fae8d"], ["pockets", "558f72"], ["trousers", "5b4a63"]]: _paint(c[0], Color(c[1]))
	_dress()
	Kit.set_coats(_skin, _colors)
	mood = "glad"
	_him.material_overlay = Kit.outline(Kit.ROUND, Color.BLACK, 1.3, true)
	_rim.visible = false
	var mop := Node3D.new()
	_joints.foreR.add_child(mop)
	mop.position = Vector3(0.0, -0.18, 0.06)
	mop.rotation.x = 1.0
	Kit.cyl(mop, 0.018, 1.5, Vector3(0, 0.05, 0), Kit.paint(Color("c0935c")))
	for i in 7: Kit.ball(mop, 0.07, Vector3(sin(i * 0.9) * 0.10, -0.70 + 0.02 * (i % 2), cos(i * 0.9) * 0.10), Kit.paint(Look.PAPER_LIGHT))
	Kit.join(mop)

## Stuck on a board with a strut behind it, waving.
func _flatten() -> void:
	painted = true
	set_age(22.0)
	_him.material_overlay = Kit.outline(Kit.ROUND, Color.BLACK, 1.3, true)
	_rim.visible = false
	_tray.visible = false
	_joints.armR.rotation = Vector3(0, 0, -2.35)
	_joints.foreR.rotation = Vector3(0, 0, -0.35)
	_pegs.mouthFlat.visible = false
	_pegs.mouthOpen.visible = false
	_dome.visible = false
	_laptop.visible = false
	_move_bones()
	_bones.scale.z = 0.10
	var board := Node3D.new()
	add_child(board)
	for q in [[0.64, 0.64, 0.30], [0.72, 0.60, 0.88], [0.58, 0.62, 1.34]]: Kit.box(board, Vector3(q[0], q[1], 0.02), Vector3(0, q[2] + 0.02, -0.035), Kit.paint(ParcelBox.CARD))
	Kit.box(board, Vector3(0.16, 1.0, 0.02), Vector3(0, 0.48, -0.20), Kit.paint(ParcelBox.CARD.darkened(0.2))).rotation.x = 0.33
	Kit.join(board, 1.5)

# --- What he's had out of a parcel -------------------------------------------

const WORN := {"hat": ["neck", Vector3(0, 0.405, -0.045), Vector3(-0.20, 0, 0.05)], "phones": ["neck", Vector3(0, 0.235, 0.0), Vector3.ZERO], "pig": ["torso", Vector3(0.335, 0.10, 0.17), Vector3(0, 0.35, 0)],
	"knit": ["torso", Vector3(0, 0.13, 0.36), Vector3(0.3, 0, 0)], "invoice": ["foreL", Vector3(0.0, -0.20, 0.10), Vector3(-1.25, 0, 0)]}

## It's his now, and he has it on, or under his arm, or on his face.
func give(what: String) -> void:
	if _got.has(what): return
	_got[what] = null
	if WORN.has(what):
		var n := ParcelBox.thing(what)
		n.position = WORN[what][1]
		n.rotation = WORN[what][2]
		if what == "invoice": n.scale = Vector3.ONE * 1.3
		_joints[WORN[what][0]].add_child(n)
		_got[what] = n
	match what:
		"cream":
			_paint("skin", Color("f4f1ea"))
			set_age(age)
			var slices := Node3D.new()      # and two bits of cucumber, pushed up out of his eyes
			_joints.neck.add_child(slices)
			for s in [-1.0, 1.0]:
				var q := Node3D.new()
				q.position = Vector3(s * 0.092, 0.315, 0.205)
				q.rotation = Vector3(-0.30, s * 0.42, 0)
				slices.add_child(q)
				Kit.cyl(q, 0.066, 0.022, Vector3.ZERO, Kit.paint(Color("5f9a4b"))).rotation.x = PI / 2.0
				Kit.cyl(q, 0.050, 0.030, Vector3.ZERO, Kit.paint(Color("d5e8b4"))).rotation.x = PI / 2.0
			Kit.join(slices, 1.2)
			_got[what] = slices
		"wrap":
			var roll := Node3D.new()
			_joints.torso.add_child(roll)
			for i in 3: Kit.cyl(roll, 0.325, 0.135, Vector3(0, 0.07 + i * 0.145, -0.04), Kit.flat(Color("d9f0f4"), 0.42), 0.315)
			_bubbles = Kit.many(roll, _bubble(), 54, Kit.paint(Color.WHITE))
			for i in 54:
				@warning_ignore("integer_division")
				var ring := i / 18
				var a := (i % 18 + 0.5 * (ring % 2)) * TAU / 18.0
				_bubbles.multimesh.set_instance_transform((i * 23) % 54, Transform3D(Basis.IDENTITY, Vector3(cos(a) * 0.325, 0.07 + ring * 0.145, -0.04 + sin(a) * 0.325)))
				_bubbles.multimesh.set_instance_color(i, Color("e9f9fb"))
			_got[what] = roll
		"knit":
			_scarf = Kit.box(_got.knit, Vector3(0.17, 1.0, 0.03), Vector3(0, -0.5, 0.0), Kit.paint(ParcelBox.WOOL.lightened(0.15)))

static func _bubble() -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = 0.048
	m.height = 0.096
	m.radial_segments = 10
	m.rings = 5
	return m

## What's gone when he goes home is gone.
func give_back() -> void:
	for what in _got: if _got[what]: _got[what].queue_free()
	_got.clear()
	_bubbles = null
	_scarf = null
	_paint("skin", SKIN)
	set_age(age)

func lose(what: String) -> void:
	if _got.get(what): _got[what].queue_free()
	_got[what] = null

func holding(what: String) -> Vector3: return (_got[what] as Node3D).global_position if _got.get(what) else top()

func _mind_his_things(sim: FloorSim, dt: float, time: float) -> void:
	if _got.is_empty() or sim == null: return
	if _bubbles:
		var all := maxi(1, int(Parcels.number("wrap", 1)))
		for p in sim.parcels: if p.id == "wrap": all = p.n
		_bubbles.multimesh.visible_instance_count = ceili(54.0 * sim.wrap / all)
		_got.wrap.visible = sim.wrap > 0
		_got.wrap.scale = Vector3.ONE * (1.0 + 0.06 * sin(time * 50.0) * _flinch)
	if _got.get("knit"):
		_got.knit.rotation.z = sin(time * 13.0) * 0.14 * _knits
		_got.knit.position = WORN.knit[1] + Vector3(0, 0.19, 0.03) * _knits      # up where he can see it, over the top of a desk
		_scarf.scale.y = lerpf(_scarf.scale.y, clampf(0.05 + sim.knitted * 0.025, 0.05, 0.62), minf(1.0, dt * 6.0))
		_scarf.position = Vector3(0, -0.14 - _scarf.scale.y * 0.5, 0.03)
	if _got.get("invoice"): _got.invoice.scale = Vector3.ONE * (1.3 + 0.6 * _flinch)
	_flinch = maxf(0.0, _flinch - dt * 4.0)

var _flinch := 0.0          # one of his things has just done something
var _knits := 0.0           # 1 = his needles are going
func works(_what: String) -> void: _flinch = 1.0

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
	_go = move_toward(_go, 1.0 if walking else 0.0, dt * (4.0 if walking else 5.0))
	_load = lerpf(_load, clampf(coins / 110.0, 0.0, 1.0), minf(1.0, dt * 2.0))
	if walking: _pace = lerpf(_pace, speed / 52.0 / scale.x, 1.0 - exp(-dt * 9.0))
	# A step is as long as his pace calls for, and age shortens it. The feet stay where he puts them,
	# so how often he steps comes from how long the step is and never the other way round.
	var step := clampf(0.50 * sqrt(_pace), 0.10, 0.62) * lerpf(1.0, 0.76, old) * lerpf(1.0, 0.92, _load)
	if walking: _phase += minf(speed / 52.0 / scale.x / step, 4.6) * dt * PI
	var foot := int(floorf(_phase / PI))
	if foot != _foot:
		_foot = foot
		if walking and stepped.is_valid(): stepped.call()
	_squash = maxf(0.0, _squash - dt * 4.0)
	_skin.set_shader_parameter("flash", hurt * 0.55)
	var knits := sim != null and _got.has("knit") and not walking and sim.x > Defs.START_X and not (sim.over or sim.prying or sim.at_gate() or sim.deciding() or sim.hustle_t > 0.0)
	_knits = move_toward(_knits, float(knits), dt * 5.0)
	var busy := sim != null and stroll < 0.0 and (sim.prying or sim.paying or sim.hustle_t > 0.0 or knits)
	var around := _phase / TAU
	var side: float = signf(_joints.legL.position.x)
	var gait := [_step_at(fposmod(around, 1.0), step, old), _step_at(fposmod(around + 0.5, 1.0), step, old)]
	# He rises over the leg he's standing on and comes down between steps, and no lower than that leg allows.
	var rise := -lerpf(0.018, 0.034, old) - 0.010 * _load + lerpf(0.010, 0.005, old) * cos(TAU * 2.0 * (around - 0.30))
	for g in gait: if g.down: rise = minf(rise, g.y + sqrt(maxf(0.01, 0.276 - g.z * g.z)) - HIP)
	rise *= _go
	var over_leg := cos(TAU * (around - 0.30)) * side * _go      # which foot has his weight: 1 is +x
	var twist := cos(TAU * (around - 0.03)) * side * _go
	var body: Node3D = _joints.body
	var seat := maxf(maxf(reading, asleep), desk)
	_chair.visible = asleep > 0.05
	body.position.y = -(0.40 * maxf(sit, reading) if maxf(asleep, desk) <= 0.0 else 0.26 * maxf(asleep, desk)) + rise
	body.position.x = over_leg * lerpf(0.016, 0.030, old)
	body.scale = Vector3(1.0 + 0.05 * _squash, 1.0 - 0.10 * _squash, 1.0 + 0.05 * _squash)
	# The older they are, the further they lean into it.
	var lean := lerpf(-0.04, 0.52, old * old) + (lerpf(0.05, 0.03, old) + 0.10 * _load + 0.10 * smoothstep(1.3, 2.0, _pace)) * _go
	lean += 0.22 * _squash * _squash      # a blow bends him; it doesn't bounce him
	if sim and sim.prying: lean += 0.22 + sin(time * 16.0) * 0.04
	if seated: lean *= 0.30
	if upright: lean = -0.02
	lean += 0.10 * desk
	_joints.torso.rotation.x = lean + 0.25 * sit
	_joints.pack.rotation.x = -lean * 0.8         # the load stays upright; only he bends
	# At the gate he puts his money down beside him, on the far side from us, and counts it out. When he's as old as he'll be he puts it down too.
	_down = move_toward(_down, 1.0 if sim and (sim.at_gate() and not sim.over or sim.end == "old" or desk > 0.5) else 0.0, dt * (2.5 if sim == null or not sim.over else 1.2))
	var ease_down := smoothstep(0.0, 1.0, _down)
	var floor_spot := Basis(Vector3.RIGHT, -lean) * Vector3(0.50, 0.04 - _joints.torso.position.y, -0.30)
	# Up to eighty coins ride on the parcel. A tray goes round him to the front, if that's the far side of him.
	var round_him := smoothstep(0.0, 1.0, ahead) if _tray.visible else 0.0
	var carry := STACK.rotated(Vector3.UP, PI * round_him) * Vector3(1.6, 1.0 - 0.45 * round_him, 1.0 + 1.1 * round_him)
	_joints.pack.position = carry.lerp(floor_spot, ease_down) + Vector3(0, 0.25 * sin(PI * ease_down), 0)
	_joints.pack.rotation.y = PI * 0.5 * ease_down + PI * round_him * (1.0 - ease_down)
	_joints.torso.rotation.y = twist * lerpf(0.075, 0.045, old)
	_joints.torso.rotation.z = -over_leg * lerpf(0.018, 0.050, old)
	var breath := sin(time * 1.9) * 0.018
	if not _joints.neck.has_meta("home"): _joints.neck.set_meta("home", _joints.neck.position)
	_joints.neck.position = _joints.neck.get_meta("home") + Vector3(0, -0.055, 0.085) * old * old * (0.3 if seated else 1.0) * (0.0 if upright else 1.0)
	_joints.neck.rotation = Vector3(-lean * lerpf(0.9, 0.42, old) + 0.45 * sit + 0.35 * reading + breath, sin(time * 0.7) * 0.10 * (1.0 - _go) + glance, sin(time * 0.5) * 0.03 * (1.0 - _go))
	_joints.neck.rotation -= Vector3(0, _joints.torso.rotation.y, _joints.torso.rotation.z * 0.8)      # his eyes stay on where he's going
	if desk > 0.0 or clipboard: _joints.neck.rotation.x += (desk if desk > 0.0 else 1.0) * (0.34 + 0.05 * sin(time * 1.3))
	if asleep > 0.0: _joints.neck.rotation = Vector3(0.62 + 0.05 * sin(time * 1.4), 0.12, 0.22) * asleep
	if weighing > 0.0: _joints.neck.rotation += Vector3(0.42 + 0.03 * sin(time * 2.6), 0, 0.10) * weighing
	if waiting: _joints.neck.rotation += Vector3(-0.30 - 0.05 * sin(time * 0.6), 0.55 + 0.25 * sin(time * 0.45), 0)
	if upright: _joints.neck.rotation = Vector3(breath, 0, 0)
	for i in 2:
		var s: String = ["L", "R"][i]
		var down := maxf(sit, seat)
		var g: Dictionary = gait[i]
		var legs := _reach(lerpf(0.02 - 0.04 * i, g.z, _go), lerpf(ANKLE, g.y, _go) - HIP - rise)
		_joints["leg" + s].rotation = Vector3(lerpf(legs.x, -1.5, down), 0, -body.position.x / HIP * (1.0 - down))
		_joints["shin" + s].rotation.x = lerpf(legs.y, 1.55 if seat > 0.0 else 0.35, down)
		_joints["foot" + s].rotation.x = lerpf(g.tilt * _go - legs.x - legs.y, 0.0, down)
		var work := sin(time * 16.0 + i * 2.0) * 0.14
		# His arms swing against his legs, a little less with every coin he's carrying.
		var swing := twist * side * (1.0 if i == 0 else -1.0) * lerpf(0.34, 0.17, old) * lerpf(1.0, 0.45, _load) * clampf(_pace, 0.5, 1.5)
		_joints["arm" + s].rotation = Vector3(lerpf(swing + 0.04, -0.95 + work, 1.0 if busy else 0.0), 0, 0)
		_joints["fore" + s].rotation = Vector3(-0.30 - maxf(0.0, -swing) * 0.7 - 0.5 * smoothstep(1.3, 2.0, _pace) * _go - (0.50 if busy else 0.0), 0, 0)
		if round_him > 0.0 and _down <= 0.0:      # both hands on the tray
			_joints["arm" + s].rotation = _joints["arm" + s].rotation.lerp(Vector3(-0.55, 0, 0), round_him)
			_joints["fore" + s].rotation = _joints["fore" + s].rotation.lerp(Vector3(-0.95, 0, 0), round_him)
		if reading > 0.0:
			_joints["arm" + s].rotation = Vector3(-0.75, 0, 0) * reading
			_joints["fore" + s].rotation = Vector3(-1.05, 0, (-0.5 if i == 0 else 0.5)) * reading
		elif asleep > 0.0:
			_joints["arm" + s].rotation = Vector3(-0.42, 0, 0) * asleep
			_joints["fore" + s].rotation = Vector3(-1.05, 0, (-0.75 if i == 0 else 0.75)) * asleep
		elif desk > 0.0 or clipboard:      # one hand holds it still and the other one writes
			var much := desk if desk > 0.0 else 1.0
			var pen := sin(time * 11.0) * 0.07 + sin(time * 2.3) * 0.10
			_joints["arm" + s].rotation = _joints["arm" + s].rotation.lerp(Vector3(-0.62 + (pen if i == 1 else 0.0), 0, 0), much)
			_joints["fore" + s].rotation = _joints["fore" + s].rotation.lerp(Vector3(-0.95, 0, (-0.45 if i == 0 else 0.40 + pen * 1.5)), much)
	if weighing > 0.0:      # one hand on his chin, and the other one holding that arm up
		_joints.armR.rotation = _joints.armR.rotation.lerp(Vector3(-0.72, 0, 0.16), weighing)
		_joints.foreR.rotation = _joints.foreR.rotation.lerp(Vector3(-2.05 + 0.10 * sin(time * 7.0), 0, 0.34), weighing)
		_joints.armL.rotation = _joints.armL.rotation.lerp(Vector3(-0.30, 0, 0), weighing)
		_joints.foreL.rotation = _joints.foreL.rotation.lerp(Vector3(-1.35, 0, -0.70), weighing)
	if _got.get("pig"): _joints.armL.rotation = Vector3(-0.10, 0, 0.22)
	if _got.get("pig"): _joints.foreL.rotation = Vector3(-1.45, 0, 0)
	_letter.visible = reading > 0.4 or clipboard
	_mind_his_things(sim, dt, time)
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
	_move_bones()

## Where a foot is, `at` of the way round its own stride: it lands on the heel, goes flat, carries him while
## he passes over it, rolls up onto the toe and swings through just clear of the floor.
func _step_at(at: float, step: float, old: float) -> Dictionary:
	var stands := lerpf(0.59, 0.44, smoothstep(1.3, 2.2, _pace))      # quick enough and it's a run
	var reach := step * 2.0 * stands
	var front := reach * 0.42
	var heel := lerpf(0.30, 0.12, old)
	var toe := lerpf(0.62, 0.34, old) * minf(1.0, step / 0.4)
	var z := 0.0
	var tilt := 0.0
	var lift := 0.0
	var down := at < stands
	if down:
		var u := at / stands
		z = front - reach * u
		tilt = -heel * (1.0 - smoothstep(0.0, 0.16, u)) + toe * smoothstep(0.62, 1.0, u)
	else:
		var u := (at - stands) / (1.0 - stands)
		z = lerpf(front - reach, front, smoothstep(0.0, 1.0, u))
		tilt = lerpf(toe, -heel, smoothstep(0.0, 0.8, u))
		lift = sin(PI * u) * lerpf(0.030, 0.012, old)
	var up := maxf(0.0, sin(tilt))
	return {"z": z + TOE * (1.0 - cos(maxf(0.0, tilt))), "y": ANKLE + TOE * up + 0.04 * maxf(0.0, -sin(tilt)) + lift, "tilt": tilt, "down": down}

## How far to bend a hip and a knee to put the ankle there, seen from the hip.
static func _reach(z: float, y: float) -> Vector2:
	var far := clampf(Vector2(z, y).length(), 0.10, THIGH + SHIN - 0.002)
	var hip := acos(clampf((THIGH * THIGH + far * far - SHIN * SHIN) / (2.0 * THIGH * far), -1.0, 1.0))
	var knee := acos(clampf((THIGH * THIGH + SHIN * SHIN - far * far) / (2.0 * THIGH * SHIN), -1.0, 1.0))
	return Vector2(-atan2(z, -y) - hip, PI - knee)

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
	_pegs.mouthOpen.visible = now == "shock"
	_pegs.mouthSmile.visible = now == "glad"
	_pegs.mouthFlat.visible = now == "sad" or now == "calm"
	# At 22 his eyebrows still expect good news. By 60 they have come down.
	var young := 1.0 - clampf((age - 22.0) / 30.0, 0.0, 1.0)
	var up: float = {"shock": 0.032, "sad": 0.014, "glad": 0.020}.get(now, 0.0) + 0.016 * young
	var tip: float = {"shock": 0.25, "sad": 0.42, "glad": 0.16}.get(now, 0.0) + (0.20 * young if now == "calm" else 0.0)
	for s in ["L", "R"]:
		var side := 1.0 if s == "L" else -1.0
		_pegs["eye" + s].scale.y = 0.12 if _blink < 0.0 else (1.25 if now == "shock" else 1.0)
		_pegs["brow" + s].rotation.z = -tip * side
		var home: Vector3 = _pegs["brow" + s].get_meta("home", _pegs["brow" + s].position)
		_pegs["brow" + s].set_meta("home", home)
		_pegs["brow" + s].position = home + Vector3(0, up, 0)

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
		var p := Vector3(s.x * (1.0 + 0.10 * k) + sin(time * 2.6 + row * 0.2) * k * 0.018, row * LAYER + 0.02, s.z - _sway * k * k * 0.7)
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, p))
		mm.set_instance_color(i, Look.GOLD if (row + i) % 2 == 0 else Look.GOLD.darkened(0.16))
