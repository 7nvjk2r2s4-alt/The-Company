class_name TrapShow
extends RefCounted
## Moves the parts of the nine newer traps, and draws what they do to him. TrapModels builds them.
## The floor's view owns one of these and passes things on to it. Like the view, it never decides anything.

const IN_DOOR := 0.42             # seconds he's in the Revolving Door, going half way round
const OUT_AGAIN := 185.0          # and how fast he walks back out of it, in sim units a second
const STRESSED := 2.2

var v: OverheadView
var on_tick: Callable             # the Time Clock has counted off another second
var _round := {}                  # he's been sent round: {t, id, x}
var _flashes: Array[Dictionary] = []     # {at, t}
var _shots: Array[Dictionary] = []       # numbers on their way to him: {from, s, t}
var _locked := 0.0                # the padlock on everything he's been given
var _stress := 9.0
var _rng := RandomNumberGenerator.new()

func _init(view: OverheadView) -> void: v = view

func reset() -> void:
	_round = {}
	_flashes.clear()
	_shots.clear()
	_locked = 0.0
	_stress = 9.0

# --- What just happened ---------------------------------------------------------

func sprung(e: Dictionary) -> void:
	var p: Dictionary = v._props.get(e.tool, {})
	if p.is_empty(): return
	p.since = 0.0
	v.flash(e.tool)
	match e.kind:
		"camera": _flashes.append({"at": p.turret.to_global(Vector3(0.43, 0.38, 0.20)), "t": 0.0})
		"algorithm": _shots.append({"from": p.mouth.global_position, "s": p.words.text, "t": 0.0})
		"revolve":
			p.spin = PI / IN_DOOR
			_round = {"t": 0.0, "id": e.tool, "x": v.sim.x, "way": v._facing(v.sim.x).normalized()}

func let_go() -> void:
	for id in v._props: if v._props[id].has("lever"): v._props[id].since = 0.0

func stressed() -> void:
	_stress = 0.0
	v._courier.squash()

# --- Where he is while one of them has hold of him --------------------------------

## Going round in the door and out the way he came, or nothing. He goes round with it, walks out as if he
## meant to, and catches up with where he really is.
func turned(sim_dt: float) -> Dictionary:
	if _round.is_empty(): return {}
	if v.sim == null or v.sim.over or not v._props.has(_round.id):
		_round = {}
		return {}
	_round.t += sim_dt
	var door: Vector3 = v._props[_round.id].root.position
	if door.distance_to(v.spot(_round.x)) > 2.5: door = v.spot(_round.x)      # it's still on its way from another room
	if _round.t < IN_DOOR:
		var k: float = _round.t / IN_DOOR
		var middle: Vector3 = v.spot(_round.x).lerp(door, sin(PI * k) * 0.8)
		return {"at": middle, "face": (_round.way as Vector3).rotated(Vector3.UP, PI * k), "stroll": 40.0}
	_round.x -= OUT_AGAIN * sim_dt
	if _round.x <= v.sim.x:
		_round = {}
		return {}
	return {"at": v.spot(_round.x), "face": -v._facing(_round.x), "stroll": 110.0}

## Which way he faces while something in the room has his attention, or zero.
func looks_at() -> Vector3:
	var kind := "sale" if v.sim.buying > 0.0 else ("clock" if v.sim.held else "")
	if kind == "": return Vector3.ZERO
	for tool in v.sim.tools:
		if tool.kind == kind and tool.room == v.sim.cell: return (v._props[tool.id].home as Vector3) - v._courier.position
	return Vector3.ZERO

# --- Every frame ------------------------------------------------------------------

func advance(dt: float, sim_dt: float) -> void:
	_stress += dt
	_locked = move_toward(_locked, 1.0 if v.sim and v.sim.muted and not v.sim.over and not v.sim.theirs.is_empty() else 0.0, dt * 4.0)
	for list in [_flashes, _shots]:
		for i in range(list.size() - 1, -1, -1):
			list[i].t += maxf(sim_dt, dt * 0.35)
			if list[i].t > 0.5: list.remove_at(i)

## How strong it is from where he is now. Until he gets near it, how strong it'll be in its own room.
func _power(tool: Dictionary) -> float:
	var own := Defs.strength(tool.kind, tool.grade)
	if not tool.get("near", false): return own
	return tool.power * tool.grip * (1.0 + v.sim.owing()) * (2.0 if v.sim.has("rock_bottom") > 0 and v.sim.coins <= 20 else 1.0)

func prop(tool: Dictionary, p: Dictionary, on: bool, dt: float, sim_dt: float) -> void:
	p.since = p.get("since", 9.0) + (sim_dt if v.sim else dt)
	var t: float = v.time + tool.id * 1.7
	var s: float = p.since
	match tool.kind:
		"camera":
			var want := sin(t * 0.55) * 0.75
			if v.sim and not v.sim.over:
				var to: Vector3 = v._courier.position - (p.home as Vector3)
				want = wrapf(atan2(to.x, to.z) - p.root.rotation.y, -PI, PI)
			p.turret.rotation.y = lerp_angle(p.turret.rotation.y, want, 1.0 - exp(-dt * (6.0 if on else 2.0)))
			p.turret.rotation.x = lerpf(p.turret.rotation.x, 0.16 if on else 0.0, 1.0 - exp(-dt * 5.0)) - 0.10 * maxf(0.0, 1.0 - s * 8.0)
			p.ticket.visible = s < 1.9
			if p.ticket.visible:
				var out := clampf((s - 0.12) / 0.45, 0.001, 1.0)
				var go := smoothstep(1.3, 1.9, s)
				p.ticket.scale = Vector3(1, out, 1) * (1.0 - 0.7 * go)
				p.ticket.position = Vector3(0, 1.22 - 0.21 * out, 0.20)
				p.ticket.global_position = p.ticket.global_position.lerp(v._courier.hand(), go) + Vector3(0, 0.5 * sin(PI * go), 0)
		"tax":
			# Your side of it goes down with a bump, and stays down by however much it's had.
			var had: int = tool.get("taken", 0)
			var rest := 0.03 * sin(t * 1.3) - minf(0.20, had * 0.006)
			var tip := rest - 0.50 * exp(-s * 2.2) * cos(s * 9.0)
			p.beam.rotation.z = tip
			for i in 2:
				var end := Basis(Vector3.BACK, tip) * Vector3(TrapModels.PAN.x * (-1 if i == 0 else 1), 0, 0)
				p.pans[i].position = TrapModels.BEAM + end + Vector3(0, TrapModels.PAN.y, 0)
			p.heap = move_toward(p.get("heap", 0.0), minf(0.46, 0.05 + had * 0.009) if had > 0 else 0.0, dt * 0.9)
			p.pile.visible = p.heap > 0.01
			p.pile.scale.y = maxf(0.001, p.heap)
			p.pile.position.y = 0.03 + p.heap * 0.5
			_figure(p, mini(100, roundi(Defs.TAX_SHARE * _power(tool) * 100.0)), "%")
		"revolve": _door(tool, p, on, dt, sim_dt)
		"late":
			p.sand_f = p.get("sand_f", fmod(0.25 + tool.id * 0.21, 1.0))
			if s < 0.55:
				p.glass_node.rotation.z = PI * smoothstep(0.0, 1.0, s / 0.55)
				p.flipped = false
			else:
				if not p.get("flipped", true): p.sand_f = 1.0 - p.sand_f
				p.flipped = true
				p.glass_node.rotation.z = 0.0
				if p.sand_f < 1.0: p.sand_f = minf(1.0, p.sand_f + (sim_dt if v.sim else dt) / 42.0)
				elif v.sim == null: p.sand_f = 0.0
			var f: float = p.sand_f
			p.stream.visible = s >= 0.55 and f < 0.995
			_cone(p.sand[0], f, -1.0)
			_cone(p.sand[1], 1.0 - f, 1.0)
			_figure(p, int(v.sim.t / Defs.LATE_EVERY * _power(tool)) if v.sim else 0)
		"clock":
			var whole: float = Defs.SHIFT * Defs.strength(tool.kind, tool.grade)
			if v.sim: whole *= pow(2.0, v.sim.has("red_tape")) * (tool.grip if tool.near else 1.0)
			var left := maxf(0.0, whole - v.sim.room_time) if on else whole
			var n := ceili(left)
			if on and n != p.get("n", n) and n > 0 and on_tick.is_valid(): on_tick.call(v.sim.held)
			p.n = n
			_figure(p, n)
			p.words.modulate = Look.OXBLOOD if on and v.sim.held else Look.INK
			var a := -TAU * (1.0 - left / maxf(0.1, whole))
			p.hand.position = Vector3(0, 1.27, 0.285) + Vector3(-sin(a), cos(a), 0) * 0.215
			p.hand.rotation.z = a
			# The card goes in when he does, and again when he's allowed to go.
			var dip := maxf(sin(PI * clampf(s / 0.34, 0.0, 1.0)), sin(PI * clampf((v.sim.room_time if on else 9.0) / 0.4, 0.0, 1.0)))
			p.card.position = TrapModels.CARD + Vector3(0, -0.13 * dip, 0)
			p.lever.rotation.x = 0.9 * dip
		"records":
			var open := smoothstep(0.0, 0.10, s) * (1.0 - smoothstep(0.9, 1.5, s))
			p.drawer.position = TrapModels.DRAWER + Vector3(0, 0, 0.44 * open + (0.02 * absf(sin(t * 21.0)) if on and not tool.get("done", false) else 0.0))
			for i in p.pages.size():
				var k := clampf((s - 0.05 - i * 0.09) / 0.38, 0.0, 1.0)
				var page: MeshInstance3D = p.pages[i]
				page.visible = k > 0.0 and k < 1.0
				if not page.visible: continue
				page.global_position = p.drawer.global_position.lerp(v._courier.face_point(), k) + Vector3(0, 0.9 * sin(PI * k), 0)
				page.rotation = Vector3(-0.6 + k * 2.2, 0.5 * (i - 1), (i - 1) * 0.5 + k * 1.5)
			var bill := 0.0
			if v.sim: bill = float(v.sim.lost_all if tool.grade >= 3 else (v.sim.lost_last if tool.near and tool.room == v.sim.cell else v.sim.lost_here)) * Defs.RECORDS_SHARE * _power(tool)
			_figure(p, int(bill))
		"algorithm":
			for i in 2: p.reels[i].rotation.z -= dt * ((5.0 if on else 1.1) + 14.0 * exp(-s * 2.5)) * (1.0 if i == 0 else 0.8)
			p.bulbs.set_shader_parameter("pace", 2.5 if on else 0.7)
			_figure(p, int(v.sim.biggest * _power(tool)) if v.sim else 0)
			p.words.modulate = Look.PAPER_LIGHT if s > 0.6 or fmod(s, 0.14) < 0.07 else Look.GOLD
		"sale":
			var wanted: bool = v.sim != null and not v.sim.over and v.sim.looking() and not v.plan.blind and tool.off <= 0.0 and v.plan.ways(v.sim.cell).has(tool.room)
			p.call = move_toward(p.get("call", 0.0), 1.0 if wanted else 0.0, dt * 5.0)
			p.bulbs.set_shader_parameter("pace", 1.0 + 1.6 * maxf(p.call, 1.0 if on else 0.0))
			p.bulbs.set_shader_parameter("on", 0.0 if tool.off > 0.0 else 1.0)
			p.words.scale = Vector3.ONE * (1.0 + (0.10 + 0.08 * sin(v.time * 14.0)) * p.call + 0.12 * p.pulse)
			p.price.text = str(roundi(Defs.SALE_AMOUNT * _power(tool)))
			p.goods.position = Vector3(0, 0.86 + 0.03 * sin(t * 1.6), 0.10)
			p.goods.rotation = Vector3(0, t * 0.9, 0.35)
			# It's his now. There's always another one.
			var gone := smoothstep(Defs.SALE_STOP * 0.45, Defs.SALE_STOP * 0.85, s)
			var back := smoothstep(Defs.SALE_STOP + 0.9, Defs.SALE_STOP + 1.3, s)
			p.goods.scale = Vector3.ONE * maxf(0.001, maxf(back, (1.0 - 0.45 * gone) if gone < 1.0 else 0.0))
			if gone < 1.0: p.goods.global_position = (p.goods.global_position as Vector3).lerp(v._courier.hand(), gone) + Vector3(0, 0.4 * sin(PI * gone), 0)
		"contract":
			# The pen signs for him. All he does is stand there.
			var signing := smoothstep(0.0, 0.12, s) * (1.0 - smoothstep(1.0, 1.3, s))
			var along := clampf((s - 0.12) / 0.85, 0.0, 1.0)
			p.pen.position = TrapModels.PEN.lerp(Vector3(-0.17 + 0.34 * along, 1.045 + 0.012 * sin(s * 40.0), 0.29 + 0.025 * sin(s * 31.0)), signing)
			p.pen.rotation = Vector3(0.10, 0, -0.40 - 0.20 * sin(s * 23.0) * signing)
			p.seal.scale = Vector3.ONE * (1.0 + 0.6 * maxf(0.0, 1.0 - absf(s - 1.1) * 5.0))

## It slides out of its corner and stands across his way on, and when it's done with him it goes back.
func _door(tool: Dictionary, p: Dictionary, on: bool, dt: float, sim_dt: float) -> void:
	p.spin = lerpf(p.get("spin", 0.4), 0.9 if on else 0.25, 0.0 if p.since < IN_DOOR else 1.0 - exp(-dt * 2.2))
	p.wings.rotation.y += p.spin * (sim_dt if v.sim else dt)
	p.sign.visible = v.sim == null or p.root.position.distance_to(v._courier.position) > 2.0      # not across his face
	var want: Vector3 = p.home
	if on and v.sim.next_cell >= 0 or on and v.sim.room == Defs.ROOMS - 1:
		for other in v.sim.live:      # one at a time
			if other.kind != "revolve" or other.off > 0.0 or not v.sim.reaches(other): continue
			if (other.done or other.turns >= maxi(1, roundi(other.strength * other.grip))) and _round.get("id", -1) != other.id: continue
			if other.id == tool.id: want = v.center(v.sim.cell) + v._way_out(v.sim.room) * (OverheadView.SIZE * (Defs.SPRINGS.revolve - 0.5) + 0.25)
			break
	var root: Node3D = p.root
	if root.position.distance_to(want) > 4.5:      # from another room it's wheeled away and wheeled in again
		p.pop = maxf(0.0, p.get("pop", 1.0) - dt * 6.0)
		if p.pop <= 0.0: root.position = want
	else:
		p.pop = minf(1.0, p.get("pop", 1.0) + dt * 6.0)
		root.position = root.position.move_toward(want, (sim_dt if v.sim else dt) * 7.0)
	root.scale *= maxf(0.001, smoothstep(0.0, 1.0, p.pop))

## The sand in one end of the glass, heaped against its narrow end or lying in its wide one.
func _cone(sand: MeshInstance3D, full: float, end: float) -> void:
	sand.visible = full > 0.01
	var k := pow(maxf(0.001, full), 0.5)
	var h := 0.40 * k
	sand.scale = Vector3(k if end > 0.0 else lerpf(0.75, 1.0, k), h, k if end > 0.0 else lerpf(0.75, 1.0, k))
	sand.position.y = 0.03 + h * 0.5 if end > 0.0 else -0.465 + h * 0.5

func _figure(p: Dictionary, n: int, unit := "") -> void:
	var s := str(n) + unit
	if p.words.text != s: p.words.text = s
	p.words.scale = Vector3.ONE * (1.0 + 0.28 * p.pulse)

# --- Flat things over the picture ---------------------------------------------------

func draw(on: Node2D) -> void:
	if v.sim == null: return
	_draw_lure(on)
	for s in _shots:
		var k := clampf(s.t / 0.24, 0.0, 1.0)
		var at := v.on_screen((s.from as Vector3).lerp(v._courier.face_point(), k * k))
		var size := int(lerpf(30.0, 78.0, k))
		var a := 1.0 - smoothstep(0.24, 0.30, s.t)
		var w := Look.wide(Look.number, s.s, size)
		on.draw_string_outline(Look.number, at + Vector2(-w * 0.5, size * 0.35), s.s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 14, Color(Look.INK, a))
		Look.text(on, Look.number, at + Vector2(0, size * 0.35), s.s, size, Color(Look.PAPER_LIGHT, a), 1)
	if _locked > 0.01:
		var c := v.on_screen(v._courier.face_point()) + Vector2(-66, 4 - 40.0 * (1.0 - _locked))      # behind him, where he can't reach it
		var r := 21.0 * (1.0 + 0.5 * sin(PI * _locked))
		on.draw_circle(c + Vector2(2, 3), r + 2.0, Color(Look.INK, 0.5 * _locked), true, -1.0, true)
		on.draw_circle(c, r + 2.0, Color(Look.INK, _locked), true, -1.0, true)
		on.draw_circle(c, r, Color(Look.PAPER_LIGHT, _locked), true, -1.0, true)
		Look.padlock(on, c + Vector2(0, -1), r * 1.25, Color(Look.INK, _locked))
	if v.sim.held and not v.sim.over: _draw_wait(on)
	if _stress < STRESSED: _draw_stress(on)
	for f in _flashes:
		var k: float = f.t / 0.32
		if k >= 1.0: continue
		var at := v.on_screen(f.at)
		on.draw_rect(Rect2(-20, -20, 1320, 760), Color(1, 1, 1, 0.55 * pow(1.0 - k, 3.0)))
		var star := PackedVector2Array()
		for i in 24: star.append(at + Vector2.from_angle(i * TAU / 24.0 + 0.2) * (lerpf(200.0, 90.0, k) * (1.0 if i % 6 == 0 else 0.55) if i % 2 == 0 else 26.0))
		on.draw_colored_polygon(star, Color(1, 1, 1, 1.0 - k * k))

## How much longer the Time Clock wants him for, by his head, because he's stood with his back to it.
func _draw_wait(on: Node2D) -> void:
	var left := maxf(0.0, v.sim.shift() - v.sim.room_time)
	var c := v.on_screen(v._courier.face_point()) + Vector2(-70, -4)
	var s := str(ceili(left))
	on.draw_circle(c + Vector2(2, 3), 31.0, Color(Look.INK, 0.5), true, -1.0, true)
	on.draw_circle(c, 31.0, Look.INK, true, -1.0, true)
	on.draw_circle(c, 28.0, Look.PAPER_LIGHT, true, -1.0, true)
	on.draw_arc(c, 24.5, -PI / 2 - TAU * minf(1.0, left / Defs.SHIFT), -PI / 2, 40, Look.OXBLOOD, 5.0, true)
	for i in 12: on.draw_line(c + Vector2.from_angle(i * TAU / 12.0) * 28.0, c + Vector2.from_angle(i * TAU / 12.0) * (23.0 if i % 3 else 20.0), Look.INK, 2.0, true)
	Look.text(on, Look.number, c + Vector2(0, 9), s, 26, Look.INK, 1)

## A Flash Sale next door: its sign's over the door, and the floor leads him to it.
func _draw_lure(on: Node2D) -> void:
	if not v.sim.looking() or v.plan.blind or v.sim.over: return
	for to in v.plan.ways(v.sim.cell):
		if not v.sim.tools.any(func(q): return q.kind == "sale" and q.room == to and q.off <= 0.0): continue
		var from := v.center(v.sim.cell) + Vector3(0, 0.03, 0)
		var way := (v.center(to) - v.center(v.sim.cell)).normalized()
		var side := Vector3(way.z, 0, -way.x)
		for i in 4:
			var glow := 0.25 + 0.75 * maxf(0.0, sin(v.time * 7.0 - i * 1.1))
			var tip := from + way * (1.15 + i * 0.5)
			on.draw_polyline(PackedVector2Array([v.on_screen(tip - way * 0.26 + side * 0.34), v.on_screen(tip), v.on_screen(tip - way * 0.26 - side * 0.34)]), Color(Look.INK, glow), 7.0, true)
		var at := v._door_top(v.sim.cell, to) - Vector2(0, 42)
		var flash := fmod(v.time, 0.5) < 0.25
		v._tag(at, "SALE", 26, Look.PAPER_LIGHT if flash else Look.INK, Look.INK if flash else Look.PAPER_LIGHT)

## What it feels like when it all goes at once: a knot in his head that won't come undone.
func _draw_stress(on: Node2D) -> void:
	var a := clampf(minf(_stress * 6.0, (STRESSED - _stress) * 3.0), 0.0, 1.0)
	var c := v.on_screen(v._courier.face_point()) + Vector2(-6, -70)
	_rng.seed = int(_stress * 14.0)
	var line := PackedVector2Array()
	var n := int(64 * clampf(_stress * 3.0, 0.15, 1.0))
	for i in n:
		var w := i * 0.83
		line.append(c + Vector2(cos(w * 1.31) * (30.0 + 8.0 * sin(w * 0.47)), sin(w * 1.07 + 0.6) * 21.0) + Vector2(_rng.randf_range(-3, 3), _rng.randf_range(-3, 3)))
	if line.size() > 1:
		on.draw_polyline(line, Color(Look.PAPER_LIGHT, 0.85 * a), 6.5, true)
		on.draw_polyline(line, Color(Look.INK, a), 2.6, true)
	var said := c + Vector2(0, -36)
	on.draw_string_outline(Look.head, said - Vector2(Look.wide(Look.head, "Financial stress", 24) * 0.5, 0), "Financial stress", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, 9, Color(Look.PAPER_LIGHT, a))
	Look.text(on, Look.head, said, "Financial stress", 24, Color(Look.INK, a), 1)
	for s in [-1.0, 1.0]:      # and the two sparks it gives off
		for i in 2:
			var out := Vector2(s * (48.0 + 6.0 * sin(_stress * 30.0)), -12.0 + i * 22.0)
			var bolt := PackedVector2Array([c + out, c + out + Vector2(s * 9, -5), c + out + Vector2(s * 10, 3), c + out + Vector2(s * 20, -3)])
			on.draw_polyline(bolt, Color(Look.PAPER_LIGHT, 0.85 * a), 6.0, true)
			on.draw_polyline(bolt, Color(Look.INK, a), 2.6, true)
