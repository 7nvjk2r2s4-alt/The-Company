class_name Courier3D
extends Node3D
## The subject, built from simple shapes. The coins on their back are their health bar.

const LAYER := 0.05
const STACK := Vector3(0, 0.88, -0.32)

var tower := 0.0            # height of the coin stack
var _body := Node3D.new()
var _head := Node3D.new()
var _legs: Array[Node3D] = []
var _arms: Array[Node3D] = []
var _coins: MultiMeshInstance3D
var _coat := Kit.mat(Color("3d8f86"))
var _skin := Kit.mat(Color("d9a07a"))
var _dome: MeshInstance3D
var _dome_mat := Kit.mat(Color("ffd9f0"), 0.5, 0.55)
var _laptop := Node3D.new()
var _phase := 0.0
var _sway := 0.0
var _squash := 0.0
var _blown := 0.0           # the umbrella flying off after a Surprise Bill

func _ready() -> void:
	scale = Vector3.ONE * 1.2
	add_child(_body)
	var trousers := Kit.mat(Color("24414a"))
	var orange := Kit.mat(Color("d8643f"))
	var wood := Kit.mat(Color("6b4a2c"))
	for s in [-1.0, 1.0]:
		var leg := Node3D.new()
		leg.position = Vector3(0.1 * s, 0.5, 0)
		_body.add_child(leg)
		Kit.pill(leg, 0.075, 0.5, Vector3(0, -0.23, 0), trousers)
		Kit.box(leg, Vector3(0.12, 0.08, 0.22), Vector3(0, -0.46, 0.05), Kit.mat(Look.INK))
		_legs.append(leg)
		var arm := Node3D.new()
		arm.position = Vector3(0.24 * s, 0.95, 0)
		_body.add_child(arm)
		Kit.pill(arm, 0.06, 0.4, Vector3(0, -0.17, 0), _coat)
		Kit.ball(arm, 0.06, Vector3(0, -0.38, 0), _skin)
		_arms.append(arm)
	Kit.pill(_body, 0.2, 0.62, Vector3(0, 0.76, 0), _coat)
	var strap := Kit.box(_body, Vector3(0.05, 0.62, 0.42), Vector3(0, 0.78, 0), orange)
	strap.rotation.z = 0.6
	_head.position = Vector3(0, 1.08, 0)
	_body.add_child(_head)
	Kit.ball(_head, 0.17, Vector3(0, 0.1, 0.02), _skin)
	Kit.cyl(_head, 0.185, 0.12, Vector3(0, 0.2, 0), orange, 0.15)
	Kit.box(_head, Vector3(0.24, 0.03, 0.2), Vector3(0, 0.155, 0.22), orange)
	for s in [-1.0, 1.0]: Kit.ball(_head, 0.022, Vector3(0.065 * s, 0.11, 0.18), Kit.mat(Look.INK))
	Kit.box(_body, Vector3(0.6, 0.24, 0.26), Vector3(0, 0.74, -0.32), wood)
	_coins = Kit.many(_body, Kit.coin_mesh(0.09, 0.042), 200, Kit.mat(Color.WHITE))
	(_coins.material_override as StandardMaterial3D).metallic = 0.35
	(_coins.material_override as StandardMaterial3D).roughness = 0.35
	var half := SphereMesh.new()
	half.radius = 0.62; half.height = 0.5; half.is_hemisphere = true
	_dome = Kit.add(_body, half, Vector3.ZERO, _dome_mat)
	_laptop.position = Vector3(0, 0.72, 0.42)
	_body.add_child(_laptop)
	Kit.box(_laptop, Vector3(0.42, 0.03, 0.28), Vector3.ZERO, Kit.mat(Look.MUTED))
	var lid := Kit.box(_laptop, Vector3(0.42, 0.28, 0.02), Vector3(0, 0.15, 0.15), Kit.mat(Color("7fe3ee"), 1.5))
	lid.rotation.x = 0.25

func lose_shield() -> void: _blown = 1.0
func squash() -> void: _squash = 1.0
func top() -> Vector3: return to_global(STACK + Vector3(0, tower + 0.05, 0))
func hand() -> Vector3: return to_global(Vector3(0, 0.8, 0.4))

func pose(sim: FloorSim, coins: int, dt: float, time: float, hurt: float, sit: float) -> void:
	var speed := absf(sim.vel) if sim else 0.0
	if sim and sim.escaped: speed = 60.0
	var walking := speed > 1.0
	_phase += speed * dt * 0.12
	_squash = maxf(0.0, _squash - dt * 4.0)
	_coat.albedo_color = Color("3d8f86").lerp(Color.WHITE, hurt * 0.6)
	_skin.albedo_color = Color("d9a07a").lerp(Look.ALERT, hurt * 0.6)
	var busy := sim != null and (sim.prying or sim.paying or sim.hustle_t > 0.0)
	_body.position.y = -0.3 * sit + (absf(sin(_phase)) * 0.05 if walking else 0.0)
	_body.scale = Vector3(1.0 + 0.2 * _squash, 1.0 - 0.35 * _squash, 1.0 + 0.2 * _squash)
	_body.rotation.x = (0.13 if walking else 0.0) + (0.2 + sin(time * 16.0) * 0.04 if sim and sim.prying else 0.0)
	_head.rotation.x = 0.5 * sit
	for i in 2:
		var s := sin(_phase + i * PI)
		_legs[i].rotation.x = lerpf(s * 0.7 if walking else 0.0, -1.35, sit)
		_arms[i].rotation.x = lerpf(-s * 0.6 if walking else 0.0, -1.2 + sin(time * 16.0 + i * 2.0) * 0.12, 1.0 if busy else 0.0)
	_sway = lerpf(_sway, clampf(speed / 160.0, 0.0, 0.6) + sin(time * 2.1) * 0.04, minf(1.0, dt * 6.0))
	var mm := _coins.multimesh
	var n := mini(coins, 200)
	mm.visible_instance_count = n
	tower = ceilf(n / 3.0) * LAYER
	for i in n:
		@warning_ignore("integer_division")
		var row := i / 3
		var k := row / 30.0
		var p := STACK + Vector3((i % 3 - 1) * 0.185 + sin(time * 5.0 + row * 0.2) * k * 0.03, row * LAYER, -_sway * k * k * 0.7)
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, p))
		mm.set_instance_color(i, Look.GOLD if (row + i) % 2 == 0 else Look.GOLD.darkened(0.18))
	var insured := sim != null and sim.insure_t > 0.0
	_blown = maxf(0.0, _blown - dt * 1.6)
	_dome.visible = insured or _blown > 0.0
	_dome.rotation.x = 0.0
	if insured:
		_dome.position = Vector3(0, maxf(1.4, STACK.y + tower + 0.05), -0.12)
		_dome_mat.albedo_color.a = 0.42 if sim.insure_t > 1.2 or fmod(time, 0.2) > 0.08 else 0.2
	elif _blown > 0.0:
		_dome.position += Vector3(0.6, 2.4, -0.8) * dt
		_dome.rotation.x = -(1.0 - _blown) * 2.6
		_dome_mat.albedo_color.a = 0.45 * _blown
	_laptop.visible = sim != null and sim.hustle_t > 0.0
