class_name LongArm
extends Node3D
## How a trap gets at him from another room: lazy tongs that shoot over the wall, take a coin off the top
## and fold themselves away again. Iron ones for the rooms next door. Gold, from anywhere, once you're global.

const IRON := Color("5f6b6a")
const CELL := 0.62                # metres one cross of the tongs covers when it's stretched
const BAR := 1.12                 # how much longer than that its bars are, so they never quite lie flat
const OUT := 0.15
const HOLD := 0.09
const BACK := 0.45
const MOST := 420                 # bars, over every arm that's out at once

var golden := false
var _thick := 0.07
var _arms: Array[Dictionary] = []      # {from, t}
var _bars: MultiMeshInstance3D
var _coins: MultiMeshInstance3D

func _ready() -> void:
	var bar := BoxMesh.new()
	_bars = Kit.many(self, bar, MOST, Kit.paint(Color.WHITE))
	_bars.material_overlay = Kit.outline(Kit.BOX)
	_coins = Kit.many(self, Kit.coin_mesh(0.15, 0.06), 24, Kit.paint(Color.WHITE))
	for m in [_bars, _coins]: m.custom_aabb = AABB(Vector3(-15, -5, -15), Vector3(30, 20, 30))

func fold() -> void: _arms.clear()

## The trap standing at `from` reaches for him. If its arm is still out there it just has another go.
func grab(from: Vector3, hold := HOLD) -> void:
	for a in _arms:
		if a.from == from:
			a.t = OUT if _reach(a) > 0.6 else 0.0
			return
	_arms.append({"from": from, "t": 0.0, "hold": hold})

func _reach(a: Dictionary) -> float:
	if a.t < OUT: return 1.0 - pow(1.0 - a.t / OUT, 3.0)
	return 1.0 - smoothstep(0.0, 1.0, (a.t - OUT - a.hold) / BACK)

## `coarse` is 1 close up. From further away there are fewer, thicker bars, or it's all outline.
func advance(dt: float, him: Vector3, toward_cam: Vector3, coarse: float) -> void:
	for a in _arms: a.t += dt
	_arms = _arms.filter(func(a): return a.t < OUT + a.hold + BACK)
	_thick = 0.07 * coarse
	var bars := _bars.multimesh
	var coins := _coins.multimesh
	var n := 0
	var held := 0
	for a in _arms:
		var from: Vector3 = a.from
		var far := from.distance_to(him)
		var cells := clampi(roundi(far / CELL / coarse), 3, 26)
		if n + cells * 2 + 4 > MOST: break
		var out := maxf(0.04, _reach(a))
		var high := 0.8 + far * 0.10
		var at := func(s: float) -> Vector3: return from.lerp(him, s) + Vector3(0, high * 4.0 * s * (1.0 - s), 0)
		var p: Vector3 = from
		var side := Vector3.RIGHT
		var half := 0.0
		var on := Vector3.UP
		for i in cells:
			var q: Vector3 = at.call(out * (i + 1) / cells)
			on = (q - p).normalized()
			side = on.cross(toward_cam).normalized()
			half = 0.5 * sqrt(maxf(0.0, pow(far / cells * BAR, 2.0) - p.distance_squared_to(q))) + 0.03
			_bar(bars, n, p - side * half, q + side * half)
			_bar(bars, n + 1, p + side * half, q - side * half)
			n += 2
			p = q
		# two fingers on the end
		for s in [-1.0, 1.0]:
			var knuckle: Vector3 = p + on * 0.20 + side * s * 0.21
			_bar(bars, n, p + side * s * half, knuckle)
			_bar(bars, n + 1, knuckle, p + on * 0.42 + side * s * 0.05)
			n += 2
		if a.t > OUT and held < coins.instance_count:
			coins.set_instance_transform(held, Transform3D(Basis(Quaternion(Vector3.UP, toward_cam)), p + on * 0.32))
			coins.set_instance_color(held, Look.GOLD)
			held += 1
	bars.visible_instance_count = n
	coins.visible_instance_count = held

func _bar(bars: MultiMesh, i: int, a: Vector3, b: Vector3) -> void:
	var d := b - a
	var up := Vector3.UP if absf(d.normalized().y) < 0.98 else Vector3.RIGHT
	bars.set_instance_transform(i, Transform3D(Basis.looking_at(d, up) * Basis.from_scale(Vector3(_thick, _thick, d.length() + 0.05)), (a + b) * 0.5))
	bars.set_instance_color(i, Look.GOLD if golden else IRON)
