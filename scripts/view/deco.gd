class_name Deco
## Picture-house ornament built out of banknote parts: stepped frames, sunbursts, a skyline with its lights on,
## searchlights, stars, chasing bulbs. Anything that holds still is worked out once and kept as one mesh.

static var _kept := {}

## The shape of a sheet with its corners cut in steps.
static func stepped(r: Rect2, step := 6.0, steps := 2) -> PackedVector2Array:
	var out := PackedVector2Array()
	var corners := [[r.position, Vector2(1, 0), Vector2(0, 1)], [Vector2(r.end.x, r.position.y), Vector2(0, 1), Vector2(-1, 0)], [r.end, Vector2(-1, 0), Vector2(0, -1)], [Vector2(r.position.x, r.end.y), Vector2(0, -1), Vector2(1, 0)]]
	for c in corners:
		for i in steps + 1:
			if i > 0: out.append(c[0] + c[1] * step * i + c[2] * step * (steps - i + 1))
			out.append(c[0] + c[1] * step * i + c[2] * step * (steps - i))
	return out

## The border of a page: a heavy line and two fine ones, stepped at the corners, with fins where they turn.
static func frame(ci: CanvasItem, r: Rect2, ink: Color, step := 9.0, weight := 1.0) -> void:
	_draw(ci, ["frame", r, step, weight], func(s: Look.Sheet):
		for i in 3:
			s.path(stepped(r.grow(-i * 4.5 * weight), step, 3), Color(1, 1, 1, [1.0, 0.4, 0.7][i]), [2.4, 1.0, 1.3][i] * weight, true)
		for c in 4:
			var to := Vector2(1 if c % 3 == 0 else -1, 1 if c < 2 else -1)
			var at := Vector2(r.position.x if c % 3 == 0 else r.end.x, r.position.y if c < 2 else r.end.y)
			for k in 3:
				var a := at + to * (step * (1.2 + k * 0.45) + 13.0 * weight)
				s.line(PackedVector2Array([a + to * Vector2(step * (3.2 - k), 0), a, a + to * Vector2(0, step * (3.2 - k))]), Color(1, 1, 1, 0.7), 1.2 * weight), Vector2.ZERO, ink)

## Covers whatever runs out past the frame.
static func margin(ci: CanvasItem, r: Rect2, color: Color) -> void:
	for side in [Rect2(0, 0, 1280, r.position.y), Rect2(0, r.end.y, 1280, 720 - r.end.y), Rect2(0, 0, r.position.x, 720), Rect2(r.end.x, 0, 1280 - r.end.x, 720)]: ci.draw_rect(side, color)

## Rays, every other one filled. Half of it behind a sign is a sunrise.
static func burst(ci: CanvasItem, c: Vector2, r0: float, r1: float, rays: int, color: Color, from := 0.0, to := TAU) -> void:
	_draw(ci, ["burst", r0, r1, rays, from, to], func(s: Look.Sheet):
		var one := (to - from) / rays
		for i in rays:
			var a := from + one * (i + 0.5)
			var long := r1 * (1.0 if i % 2 == 0 else 0.86)
			var w := one * (0.30 if i % 2 == 0 else 0.10)
			s.poly(PackedVector2Array([Vector2.from_angle(a - w) * r0, Vector2.from_angle(a - w) * long, Vector2.from_angle(a + w) * long, Vector2.from_angle(a + w) * r0]), Color.WHITE)
			if i % 2 == 0: s.line(PackedVector2Array([Vector2.from_angle(a + one * 0.5) * r0, Vector2.from_angle(a + one * 0.5) * long * 0.94]), Color(1, 1, 1, 0.6), 1.0), c, color)

## The town across the bottom of a page. `low` is a stretch of it kept down out of the way of the words.
static func skyline(ci: CanvasItem, r: Rect2, floor_no: int, low := Vector2.ZERO, least := 0.2) -> void:
	_draw(ci, ["skyline", r, floor_no, low, least], func(s: Look.Sheet):
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		for row in 3:                     # the far ones first
			var x := r.position.x - rng.randf() * 40.0
			while x < r.end.x:
				var w := rng.randf_range(46.0, 96.0) * (0.7 + row * 0.18)
				var high: float = r.size.y * rng.randf_range(0.40, 1.0) * [1.0, 0.72, 0.42][row]
				var mid := x + w * 0.5
				if low != Vector2.ZERO:
					high = minf(high, lerpf(r.size.y * least * rng.randf_range(0.5, 1.0), r.size.y, smoothstep(0.0, 120.0, maxf(low.x - mid, mid - low.y))))
				if high > 12.0: _tower(s, rng, Rect2(x, r.end.y - high, w, high), floor_no, row, r)
				x += w * rng.randf_range(0.82, 1.25))

static func _tower(s: Look.Sheet, rng: RandomNumberGenerator, t: Rect2, floor_no: int, row: int, all: Rect2) -> void:
	var ink := Color(Look.pale(floor_no), [0.26, 0.42, 0.62][row])
	var body := Look.dark(floor_no).lerp(Look.NOTES[floor_no].ink, [0.16, 0.09, 0.02][row])
	var steps: int = [1, 2, 3, 3][rng.randi() % 4] if t.size.y > 50.0 else 1
	var y := all.end.y
	var w := t.size.x
	for i in steps:
		var h := t.size.y * ([[1.0], [0.66, 0.34], [0.52, 0.30, 0.18]][steps - 1][i] as float)
		var box := Rect2(t.get_center().x - w * 0.5, y - h, w, h)
		box = box.intersection(all)
		if box.size.x < 4.0: return
		s.poly(Look.shape_of(box), body)
		s.path(PackedVector2Array([Vector2(box.position.x, box.end.y), box.position, Vector2(box.end.x, box.position.y), Vector2(box.end.x, box.end.y)]), ink, 1.3)
		s.line(PackedVector2Array([box.position + Vector2(2, 4), box.position + Vector2(box.size.x - 2, 4)]), ink, 1.0)
		# engraved down one side, and windows
		var side := box.position.x + box.size.x * 0.66
		while side < box.end.x - 2.0:
			s.line(PackedVector2Array([Vector2(side, box.position.y + 7), Vector2(side, box.end.y)]), Color(ink, ink.a * 0.7), 1.0)
			side += 3.0
		var wy := box.position.y + 11.0
		while wy < box.end.y - 6.0:
			var wx := box.position.x + 6.0
			while wx < box.position.x + box.size.x * 0.66 - 4.0:
				var on := rng.randf()
				if on < 0.30: s.poly(Look.shape_of(Rect2(wx, wy, 3.0, 5.0)), Color(Look.neon(floor_no) if on < 0.05 else Look.pale(floor_no), [0.35, 0.55, 0.85][row]))
				wx += 7.0
			wy += 11.0
		y -= h
		w *= 0.62
	# A crown, a spire, a mast with a light on it, or nothing.
	var top := Vector2(t.get_center().x, y)
	if t.size.y < 70.0 or top.y - 40.0 < all.position.y - 40.0: return
	w /= 0.62
	match rng.randi() % 4:
		0:
			for i in 7: s.line(PackedVector2Array([top, top + Vector2.from_angle(-PI * (i + 1) / 8.0) * w * 0.5]), ink, 1.1)
			s.path(Look.round_shape(top, Vector2.ONE * w * 0.5, 14, PI, TAU), ink, 1.3)
		1:
			s.poly(PackedVector2Array([top + Vector2(-w * 0.3, 0), top + Vector2(0, -w * 1.1), top + Vector2(w * 0.3, 0)]), body)
			s.path(PackedVector2Array([top + Vector2(-w * 0.3, 0), top + Vector2(0, -w * 1.1), top + Vector2(w * 0.3, 0)]), ink, 1.3)
			s.line(PackedVector2Array([top, top + Vector2(0, -w * 1.1 - 9.0)]), ink, 1.1)
		2:
			s.line(PackedVector2Array([top, top + Vector2(0, -24)]), ink, 1.3)
			s.disc(top + Vector2(0, -25), Vector2(2.0, 2.0), Color(Look.neon(floor_no), 0.9), 8)

static func stars(ci: CanvasItem, r: Rect2, count: int, color: Color) -> void:
	_draw(ci, ["stars", r, count, color], func(s: Look.Sheet):
		var rng := RandomNumberGenerator.new()
		rng.seed = 4
		for i in count:
			var at := r.position + Vector2(rng.randf(), rng.randf()) * r.size
			var big := rng.randf()
			if big > 0.86:                # a few have points on them
				var long := 5.0 + 4.0 * rng.randf()
				for k in 2: s.poly(PackedVector2Array([at + Vector2.from_angle(k * PI / 2) * long, at + Vector2.from_angle(k * PI / 2 + PI / 2) * 1.1, at - Vector2.from_angle(k * PI / 2) * long, at - Vector2.from_angle(k * PI / 2 + PI / 2) * 1.1]), color)
			else: s.disc(at, Vector2.ONE * (0.6 + big * 0.7), Color(color, color.a * (0.4 + 0.6 * big)), 6))

## Two or three searchlights from behind the town, going back and forth all night.
static func searchlights(ci: CanvasItem, from: Array, long: float, t: float, color: Color) -> void:
	for i in from.size():
		var a := -PI / 2 + 0.55 * sin(t * (0.13 + 0.03 * i) + i * 2.1) + (0.18 if i % 2 == 0 else -0.18)
		var at: Vector2 = from[i]
		for w: float in [0.062, 0.040]:       # a hard edge, and a brighter middle with one too
			ci.draw_primitive(PackedVector2Array([at, at + Vector2.from_angle(a - w) * long, at + Vector2.from_angle(a + w) * long]), PackedColorArray([color, Color(color, color.a * 0.18), Color(color, color.a * 0.18)]), PackedVector2Array())

## Bulbs along a line, lit one after another.
static func bulbs(ci: CanvasItem, a: Vector2, b: Vector2, count: int, t: float, r := 2.4, on := Color("fff4d6"), off := Color(1, 1, 1, 0.16)) -> void:
	var lit := posmod(int(t * 2.6), 3)
	for third in 3:
		_draw(ci, ["bulbs", b - a, count, r, third], func(s: Look.Sheet):
			for i in range(third, count, 3): s.dot((b - a) * i / maxf(1.0, count - 1.0), r, Color.WHITE), a, on if third == lit else off)

## Fins on both sides of something round: a clock, a dial.
static func fins(ci: CanvasItem, r: float, ink: Color, light: Color) -> void:
	for side: float in [-1.0, 1.0]:
		for i in 3:
			var long: float = [15.0, 11.0, 7.0][absi(i - 1) * (2 if i == 2 else 1)] + 4.0
			var bar := Rect2(side * r - (long if side < 0.0 else 0.0), -12.0 + i * 9.0, long, 6.0)
			ci.draw_rect(bar.grow(1.5), ink)
			ci.draw_rect(Rect2(bar.position, Vector2(long, 2.5)), light)

## An airship a long way off, with the name of the firm on it.
static func airship(ci: CanvasItem, at: Vector2, k: float, floor_no: int) -> void:
	var ink := Look.pale(floor_no)
	_draw(ci, ["airship", k, floor_no], func(s: Look.Sheet):
		var body := Look.dark(floor_no).lerp(Look.NOTES[floor_no].ink, 0.35)
		var hull := PackedVector2Array()
		for i in 40:
			var a := TAU * i / 40.0
			hull.append(Vector2(cos(a) * 78.0, sin(a) * 19.0 * (1.0 - 0.18 * cos(a))) * k)
		for v: float in [-1.0, 1.0]: s.poly(PackedVector2Array([Vector2(56, v * 8) * k, Vector2(84, v * 23) * k, Vector2(92, v * 23) * k, Vector2(82, v * 3) * k]), body.lerp(ink, 0.3))
		s.poly(PackedVector2Array([Vector2(-16, 18) * k, Vector2(14, 18) * k, Vector2(10, 26) * k, Vector2(-12, 26) * k]), body.lerp(ink, 0.3))
		s.poly(hull, body)
		for i in 4: s.path(Look.round_shape(Vector2(0, 0), Vector2(76.0, 16.0 - i * 5.0) * k, 24, 0.1, PI - 0.1), Color(ink, 0.35), 0.9)
		s.path(hull, Color(ink, 0.8), 1.2, true), at)
	Look.text(ci, Look.number, at + Vector2(0, 4.5) * k, "THE COMPANY", int(13 * k), Color(ink, 0.95), 1)

static func _draw(ci: CanvasItem, key: Array, make: Callable, at := Vector2.ZERO, tint := Color.WHITE) -> void:
	var h := hash(key)
	if not _kept.has(h):
		if _kept.size() > 120: _kept.clear()
		var s := Look.Sheet.new()
		make.call(s)
		_kept[h] = s.mesh()
	ci.draw_mesh(_kept[h], null, Transform2D(0.0, at), tint)
