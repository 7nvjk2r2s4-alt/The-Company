class_name Vignettes
extends RefCounted
## The picture on every card, one drawing each. Yours are engraved: bare paper, hatching and a dark outline.
## His are painted: flat shapes, no lines. Coordinates run from -0.5 to 0.5 across the picture.

class Pen:
	var sheet := Look.Sheet.new()
	var words: Array[Dictionary] = []
	var s: float
	var ink: Color
	var paper: Color
	var fine: bool                # false when it's too small for hatching, so shade becomes solid

	func _init(size: float, color: Color) -> void:
		s = size
		ink = color
		paper = Look.PAPER_LIGHT if color == Look.INK else Look.NIGHT
		fine = size > 50.0

	func at(x: float, y: float) -> Vector2: return Vector2(x, y) * s

	func many(xy: Array) -> PackedVector2Array:
		var out := PackedVector2Array()
		for i in range(0, xy.size(), 2): out.append(at(xy[i], xy[i + 1]))
		return out

	## A filled shape. `tone` is how dark it is.
	func shape(pts: PackedVector2Array, tone := 0.0, slant := -0.6) -> void:
		sheet.poly(pts, paper if fine or tone < 0.5 else ink)
		if fine and tone > 0.01: sheet.ruled(Look.rule(pts, 3.2, slant), ink, 3.2 * tone * 0.85)
		path(pts, ink, maxf(1.4, s * 0.028), true)

	func poly(xy: Array, tone := 0.0, slant := -0.6) -> void: shape(many(xy), tone, slant)
	func box(x: float, y: float, w: float, h: float, tone := 0.0) -> void: poly([x, y, x + w, y, x + w, y + h, x, y + h], tone)
	func oval(x: float, y: float, rx: float, ry: float, tone := 0.0, slant := -0.6) -> void: shape(Look.round_shape(at(x, y), Vector2(rx, ry) * s, 26), tone, slant)
	func path(pts: PackedVector2Array, color: Color, wide: float, closed := false) -> void: sheet.path(pts, color, wide, closed)
	func line(xy: Array, w := 0.03) -> void: path(many(xy), ink, maxf(1.2, w * s))
	func ring(c: Vector2, r: float, from: float, to: float, color: Color, wide: float) -> void: path(Look.round_shape(c, Vector2(r, r), 28, from, to), color, wide, to - from >= TAU)
	func arc(x: float, y: float, r: float, from: float, to: float, w := 0.03) -> void: ring(at(x, y), r * s, from, to, ink, maxf(1.2, w * s))
	func fill(xy: Array, color := ink) -> void: sheet.poly(many(xy), color)
	func dot(x: float, y: float, r: float, color := ink) -> void: sheet.dot(at(x, y), r * s, color)
	func coin(x: float, y: float, r := 0.09, turn := 1.0) -> void: sheet.coin(at(x, y), r * s, turn)
	func say(what: String, where: Vector2, size: int, color: Color) -> void: words.append({"says": what, "at": where, "size": size, "color": color})
	func word(t: String, x: float, y: float, size: float) -> void: say(t, at(x, y), maxi(6, int(size * s)), ink)

	func stamp(x: float, y: float, k: float, tone := 0.55) -> void:
		oval(x, y - 0.27 * k, 0.11 * k, 0.11 * k, tone)
		poly([x - 0.05 * k, y - 0.17 * k, x + 0.05 * k, y - 0.17 * k, x + 0.08 * k, y, x - 0.08 * k, y], tone)
		box(x - 0.26 * k, y, 0.52 * k, 0.16 * k)
		box(x - 0.23 * k, y + 0.16 * k, 0.46 * k, 0.05 * k, 0.8)

	func meter(x: float, y: float, k: float) -> void:
		box(x - 0.03 * k, y + 0.1 * k, 0.06 * k, 0.40 * k, 0.6)
		var head := PackedVector2Array()
		for i in 13: head.append(at(x + cos(PI + PI * i / 12.0) * 0.2 * k, y - 0.12 * k + sin(PI + PI * i / 12.0) * 0.2 * k))
		head.append(at(x + 0.2 * k, y + 0.12 * k)); head.append(at(x - 0.2 * k, y + 0.12 * k))
		shape(head, 0.25)
		oval(x, y - 0.12 * k, 0.13 * k, 0.13 * k)
		line([x, y - 0.12 * k, x + 0.07 * k, y - 0.2 * k], 0.025)
		line([x - 0.06 * k, y + 0.06 * k, x + 0.06 * k, y + 0.06 * k], 0.03)

static var _printed := {}

static func small(ci: CanvasItem, id: String, c: Vector2, s: float) -> void: _print(ci, id, c, s, Look.INK, _engrave)
static func his(ci: CanvasItem, id: String, c: Vector2, s: float) -> void: _print(ci, id, c, s, SNOW, _paint)

static func big(ci: CanvasItem, id: String, c: Vector2, s: float, ink := Look.INK, shrunk := 1.0) -> void: _print(ci, id, c, s, ink, _engrave, shrunk)

## Each picture is drawn once at each size and kept, words and all. If the whole page is being drawn
## `shrunk`, it's drawn for the size it'll come out, so the lines don't break up.
static func _print(ci: CanvasItem, id: String, c: Vector2, s: float, ink: Color, how: Callable, shrunk := 1.0) -> void:
	var solid := Color(ink, 1.0)
	var key := [id, s * shrunk, solid]
	if not _printed.has(key):
		var p := Pen.new(s * shrunk, solid)
		how.call(p, id)
		_printed[key] = {"mesh": p.sheet.mesh(), "words": p.words}
	ci.draw_mesh(_printed[key].mesh, null, Transform2D(0.0, Vector2.ONE / shrunk, 0.0, c), Color(1, 1, 1, ink.a))
	for w in _printed[key].words: Look.text(ci, Look.number, c + w.at / shrunk, w.says, int(w.size / shrunk), Color(w.color, ink.a), 1)

static func _engrave(p: Pen, id: String) -> void:
	match id:
		"sticky":           # a door handle with his change stuck to it
			p.box(-0.34, -0.42, 0.24, 0.84, 0.35)
			p.poly([-0.22, -0.16, 0.36, -0.14, 0.40, -0.06, 0.34, 0.0, -0.22, 0.0], 0.1)
			p.oval(-0.22, -0.08, 0.09, 0.09, 0.6)
			for d in [[-0.02, 0.20], [0.14, 0.34], [0.28, 0.24]]: p.line([d[0], 0.0, d[0], d[1] - 0.05], 0.035)
			p.coin(-0.02, 0.22, 0.075); p.coin(0.14, 0.36, 0.075); p.coin(0.28, 0.26, 0.075)
		"franchise":        # the same little shop twice, sharing a wall
			for x in [-0.44, 0.0]:
				p.box(x, -0.18, 0.44, 0.54, 0.0)
				p.box(x + 0.05, 0.02, 0.13, 0.34, 0.8)
				p.box(x + 0.23, 0.02, 0.17, 0.18, 0.2)
				p.dot(x + 0.155, 0.20, 0.014, p.paper)
				for q in 4: p.poly([x + q * 0.11, -0.18, x + 0.11 + q * 0.11, -0.18, x + 0.11 + q * 0.11, -0.03, x + 0.055 + q * 0.11, 0.0, x + q * 0.11, -0.03], 0.9 if q % 2 else 0.0)
				p.box(x + 0.02, -0.34, 0.40, 0.15, 0.0)
				p.line([x + 0.08, -0.265, x + 0.36, -0.265], 0.05)
			p.line([-0.50, 0.36, 0.50, 0.36], 0.035)
		"important":        # off the hook, and the cord has had time to curl
			p.poly([-0.44, -0.24, -0.34, -0.38, -0.18, -0.30, -0.16, -0.16, 0.14, -0.14, 0.20, -0.28, 0.36, -0.32, 0.46, -0.16, 0.36, 0.0, -0.34, -0.04], 0.75)
			p.oval(-0.32, -0.12, 0.10, 0.06, 0.3)
			p.oval(0.34, -0.09, 0.10, 0.06, 0.3)
			var cord := PackedVector2Array()
			for i in 90: cord.append(p.at(-0.34 + 0.0075 * i + 0.055 * cos(i * 0.62), 0.22 + 0.10 * sin(i * 0.035) + 0.07 * sin(i * 0.62)))
			cord.insert(0, p.at(-0.36, -0.05))
			p.path(cord, p.ink, maxf(1.2, p.s * 0.028))
			for q in [[-0.08, -0.36], [0.06, -0.42]]:
				p.dot(q[0], q[1], 0.035)
				p.line([q[0] + 0.03, q[1], q[0] + 0.03, q[1] - 0.12], 0.02)
			p.line([-0.05, -0.48, 0.09, -0.54], 0.035)
		"consolidation":    # a small fish, and a bigger fish
			var fish := func(x: float, y: float, k: float, tone: float, gape: float) -> void:
				p.poly([x + 0.30 * k, y, x + 0.52 * k, y - 0.20 * k, x + 0.47 * k, y, x + 0.52 * k, y + 0.20 * k], tone)
				var body := PackedVector2Array([p.at(x - 0.30 * k, y)])
				for i in 11: body.append(p.at(x + (-0.40 + 0.078 * i) * k, y - sin(PI * (0.12 + 0.088 * i)) * 0.27 * k - gape * maxf(0.0, 1.0 - i * 0.3)))
				for i in 11: body.append(p.at(x + (0.38 - 0.078 * i) * k, y + sin(PI * (0.12 + 0.088 * (10 - i))) * 0.27 * k + gape * maxf(0.0, 1.0 - (10 - i) * 0.3)))
				p.shape(body, tone)
				p.dot(x - 0.20 * k, y - 0.13 * k, 0.042 * k, p.paper)
				p.dot(x - 0.21 * k, y - 0.13 * k, 0.022 * k)
				p.arc(x - 0.06 * k, y, 0.17 * k, -0.9, 0.9, 0.022)
			fish.call(0.08, 0.0, 0.92, 0.45, 0.10)
			fish.call(-0.36, 0.0, 0.26, 0.0, 0.0)
		"shrinkflation":    # a balloon with the price on it, on its way up
			p.line([0.02, 0.20, -0.06, 0.30, 0.05, 0.38, -0.02, 0.50], 0.02)
			p.oval(0.02, -0.14, 0.31, 0.34, 0.45)
			p.poly([-0.04, 0.26, 0.02, 0.18, 0.08, 0.26], 0.75)
			p.oval(0.02, -0.12, 0.20, 0.15, 0.0)
			p.word("+15", 0.02, -0.05, 0.19)
			p.arc(0.02, -0.14, 0.24, PI * 1.05, PI * 1.35, 0.03)
			for x in [-0.40, 0.42]: p.line([x, 0.20, x, -0.08], 0.03); p.line([x - 0.06, 0.0, x, -0.09, x + 0.06, 0.0], 0.03)
		"parking":          # a ticket under the wiper
			p.poly([-0.46, 0.36, -0.34, -0.30, 0.34, -0.30, 0.46, 0.36], 0.12, 0.5)
			p.line([-0.50, 0.38, 0.50, 0.38], 0.07)
			p.poly([-0.22, -0.20, 0.13, -0.26, 0.21, 0.18, -0.14, 0.24], 0.0)
			p.word("P", -0.01, 0.04, 0.25)
			for i in 3: p.line([-0.12 + i * 0.008, 0.105 + i * 0.045, 0.13 + i * 0.008 - 0.06 * (i % 2), 0.065 + i * 0.045], 0.016)
			p.line([0.34, 0.36, -0.30, -0.14], 0.05)
			p.line([0.10, 0.32, -0.38, -0.06], 0.025)
		"wet_floor":        # the folding sign, and what it's about
			p.poly([0.12, -0.44, 0.36, 0.34, 0.24, 0.36, 0.04, -0.40], 0.75)
			p.poly([-0.10, -0.44, 0.12, -0.44, 0.24, 0.36, -0.32, 0.36], 0.0)
			p.dot(-0.04, -0.20, 0.05)
			p.line([-0.06, -0.12, -0.02, 0.05, 0.10, 0.10], 0.05)
			p.line([-0.02, 0.05, -0.13, 0.16], 0.045)
			p.line([-0.15, -0.02, -0.05, -0.08, 0.06, -0.14], 0.035)
			for i in 3: p.line([-0.18 + i * 0.12, 0.25, -0.13 + i * 0.12, 0.22, -0.08 + i * 0.12, 0.25], 0.02)
			p.line([-0.48, 0.44, -0.10, 0.44], 0.025)
			p.line([0.10, 0.46, 0.46, 0.46], 0.025)
		"cover":            # a velvet rope
			var rope := PackedVector2Array()
			for i in 15: rope.append(p.at(-0.28 + 0.04 * i, -0.16 + 0.30 * sin(PI * i / 14.0)))
			p.path(rope, p.ink, 0.15 * p.s)
			p.path(rope, p.paper, 0.09 * p.s)
			for i in 14: p.path(PackedVector2Array([rope[i] + Vector2(-0.03, 0.04) * p.s, rope[i + 1] + Vector2(0.0, -0.04) * p.s]), p.ink, maxf(1.0, 0.022 * p.s))
			for x in [-0.32, 0.32]:
				p.box(x - 0.035, -0.26, 0.07, 0.60, 0.5)
				p.oval(x, -0.33, 0.085, 0.085, 0.3)
				p.oval(x, 0.37, 0.16, 0.055, 0.7)
		"loyalty":          # nine stamps, and then the one that costs him
			p.poly([-0.46, -0.24, 0.42, -0.34, 0.47, 0.24, -0.41, 0.34], 0.0)
			for i in 10:
				@warning_ignore("integer_division")
				var at := Vector2(-0.32 + (i % 5) * 0.165 + (i / 5) * 0.02, -0.10 - (i % 5) * 0.019 + (i / 5) * 0.22)
				if i < 9:
					p.arc(at.x, at.y, 0.062, 0, TAU, 0.02)
					p.line([at.x - 0.03, at.y + 0.005, at.x - 0.005, at.y + 0.03, at.x + 0.035, at.y - 0.03], 0.028)
				else: p.oval(at.x, at.y, 0.085, 0.085, 0.95)
			p.dot(0.36, 0.044, 0.02, p.paper)
		"survey":           # how was it for you?
			p.poly([-0.34, -0.36, 0.34, -0.36, 0.34, 0.46, -0.34, 0.46], 0.65)
			p.box(-0.28, -0.28, 0.56, 0.68)
			p.box(-0.13, -0.46, 0.26, 0.14, 0.35)
			for i in 3:
				var y: float = -0.14 + i * 0.19
				p.oval(-0.14, y, 0.078, 0.078)
				for e in [-0.028, 0.028]: p.dot(-0.14 + e, y - 0.018, 0.012)
				if i == 1: p.line([-0.17, y + 0.034, -0.11, y + 0.034], 0.018)
				else: p.arc(-0.14, y + (0.012 if i == 0 else 0.058), 0.036, 0.4 if i == 0 else PI + 0.4, PI - 0.4 if i == 0 else TAU - 0.4, 0.018)
				p.box(0.06, y - 0.05, 0.10, 0.10)
			p.line([0.07, -0.15, 0.11, -0.11, 0.20, -0.24], 0.035)
		"discount":         # a price gun
			p.poly([-0.40, -0.26, 0.20, -0.34, 0.34, -0.22, 0.32, -0.04, -0.36, 0.02], 0.55)
			p.poly([0.02, -0.02, 0.26, -0.04, 0.38, 0.40, 0.16, 0.44], 0.3)
			p.line([-0.10, 0.02, -0.02, 0.22, 0.12, 0.26], 0.04)
			p.oval(0.02, -0.34, 0.11, 0.11, 0.1)
			p.poly([-0.50, 0.08, -0.20, 0.04, -0.17, 0.24, -0.47, 0.28], 0.0)
			p.word("-1", -0.335, 0.215, 0.17)
			p.line([-0.40, -0.10, -0.40, 0.06], 0.03)
		"compound":         # the same ball, three times
			p.line([-0.44, 0.24, 0.40, -0.02], 0.03)
			p.oval(-0.36, 0.22, 0.08, 0.08, 0.5)
			p.oval(-0.13, 0.12, 0.14, 0.14, 0.6)
			p.oval(0.23, -0.06, 0.25, 0.25, 0.75)
			p.coin(0.13, -0.17, 0.05)
		"toll":             # yesterday's price, crossed out
			p.poly([-0.44, 0.0, -0.22, -0.32, 0.44, -0.32, 0.44, 0.32, -0.22, 0.32], 0.0)
			p.oval(-0.28, 0.0, 0.045, 0.045, 0.9)
			p.word("75", 0.10, -0.05, 0.24)
			p.line([-0.08, -0.13, 0.28, -0.13], 0.04)
			p.word("95", 0.12, 0.25, 0.34)
			p.line([-0.28, 0.0, -0.46, -0.24, -0.38, -0.42], 0.022)
		"service":          # tweezers, going back for a coin
			p.box(-0.42, 0.14, 0.84, 0.28, 0.45)
			p.line([-0.14, 0.26, 0.14, 0.26], 0.07)
			p.coin(0.0, 0.10, 0.12)
			p.poly([-0.12, 0.02, -0.07, 0.0, 0.02, -0.46, -0.10, -0.46], 0.15)
			p.poly([0.12, 0.02, 0.07, 0.0, 0.02, -0.46, 0.14, -0.46], 0.55)
		"rounding":         # nearly the hour is the hour
			p.oval(0, 0.02, 0.42, 0.42)
			var wedge := PackedVector2Array([p.at(0, 0.02)])
			for i in 9: wedge.append(p.at(0, 0.02) + Vector2.from_angle(-PI * 0.5 - 0.7 * i / 8.0) * 0.40 * p.s)
			p.shape(wedge, 0.85)
			for i in 12: p.path(PackedVector2Array([p.at(0, 0.02) + Vector2.from_angle(i * TAU / 12) * 0.36 * p.s, p.at(0, 0.02) + Vector2.from_angle(i * TAU / 12) * 0.41 * p.s]), p.ink, maxf(1.0, p.s * 0.02))
			p.line([0, 0.02, -0.22, -0.24], 0.04)
			p.line([0, 0.02, 0, -0.18], 0.055)
			p.box(-0.06, -0.50, 0.12, 0.08, 0.6)
		"bundle":           # three things tied up as one
			p.box(-0.40, 0.02, 0.38, 0.36, 0.3)
			p.box(0.0, 0.02, 0.38, 0.36, 0.55)
			p.box(-0.24, -0.32, 0.44, 0.34, 0.1)
			p.line([-0.42, 0.20, 0.40, 0.20], 0.035)
			p.line([-0.01, -0.34, -0.01, 0.40], 0.035)
			for s in [-1.0, 1.0]: p.line([-0.01, -0.34, 0.16 * s, -0.48, 0.18 * s, -0.36, -0.01, -0.34], 0.03)
		"renew":            # a meter that goes round again
			p.meter(0.0, 0.0, 0.82)
			p.arc(0, 0, 0.44, -0.4, PI * 1.25, 0.05)
			p.fill([0.32, -0.24, 0.50, -0.22, 0.42, -0.06])
		"cross_sell":       # one stamp lands and two more follow it down
			p.stamp(0.0, -0.10, 0.98)
			p.stamp(-0.30, 0.24, 0.56, 0.3)
			p.stamp(0.30, 0.24, 0.56, 0.3)
		"branch":           # head office and its branches
			for q in [[-0.36, -0.30], [0.36, -0.30], [-0.36, 0.34], [0.36, 0.34]]:
				p.line([0, 0.02, q[0], q[1]], 0.03)
				p.box(q[0] - 0.09, q[1] - 0.07, 0.18, 0.14, 0.5)
			p.box(-0.18, -0.10, 0.36, 0.30, 0.15)
			p.poly([-0.23, -0.10, 0.0, -0.27, 0.23, -0.10], 0.6)
			for i in 3: p.line([-0.11 + i * 0.11, -0.05, -0.11 + i * 0.11, 0.16], 0.04)
		"sunk":             # a steamer that kept going
			p.poly([-0.34, 0.12, 0.26, -0.24, 0.40, -0.04, 0.10, 0.30, -0.22, 0.32], 0.6)
			p.poly([-0.12, -0.10, 0.10, -0.23, 0.02, -0.40, -0.20, -0.28], 0.1)
			p.poly([-0.16, -0.30, -0.02, -0.38, -0.08, -0.48, -0.22, -0.40], 0.8)
			for i in 3:
				var w := []
				for k in 9: w.append_array([-0.46 + k * 0.115, 0.20 + i * 0.11 + (0.035 if k % 2 else -0.02)])
				p.line(w, 0.04)
		"red_tape":         # an hourglass nobody can turn over, tied up in it
			p.box(-0.26, -0.46, 0.52, 0.09, 0.7)
			p.box(-0.26, 0.37, 0.52, 0.09, 0.7)
			p.poly([-0.21, -0.37, 0.21, -0.37, 0.19, -0.18, 0.03, 0.0, 0.19, 0.18, 0.21, 0.37, -0.21, 0.37, -0.19, 0.18, -0.03, 0.0, -0.19, -0.18], 0.12)
			p.poly([-0.13, -0.20, 0.13, -0.20, 0.0, -0.03], 0.8)
			for i in 4:
				var y := -0.27 + i * 0.17
				p.poly([-0.42, y + 0.07, 0.40, y - 0.06, 0.42, y + 0.02, -0.40, y + 0.15], 0.0)
			p.poly([0.36, 0.22, 0.48, 0.30, 0.38, 0.46, 0.30, 0.40, 0.38, 0.32, 0.30, 0.27], 0.0)
			for s in [-1.0, 1.0]: p.oval(0.13 * s, -0.10, 0.12, 0.07, 0.0)
			p.oval(0, -0.10, 0.045, 0.05, 0.9)
		"admin":            # a collection tin with a drawer in the bottom
			p.poly([-0.30, -0.26, 0.30, -0.26, 0.34, 0.18, -0.34, 0.18], 0.12)
			p.oval(0, -0.26, 0.30, 0.09, 0.3)
			p.line([-0.11, -0.27, 0.11, -0.27], 0.05)
			p.coin(-0.02, -0.42, 0.09)
			p.box(-0.40, 0.18, 0.80, 0.24, 0.55)
			p.poly([-0.02, 0.24, 0.36, 0.24, 0.48, 0.36, 0.10, 0.36], 0.0)
			for q in [[0.12, 0.29], [0.24, 0.30], [0.34, 0.31]]: p.coin(q[0], q[1], 0.06)
			p.line([-0.30, 0.30, -0.14, 0.30], 0.05)
			p.say("50%", p.at(0, 0.09), maxi(6, int(0.24 * p.s)), p.ink)
		"deferred":         # the moon's out, and so is he: wide awake
			var moon := PackedVector2Array()
			for i in 15: moon.append(p.at(0.36, -0.36) + Vector2.from_angle(-PI * 0.75 + PI * 1.5 * i / 14.0 - 0.3) * 0.15 * p.s)
			for i in 11: moon.append(p.at(0.31, -0.39) + Vector2.from_angle(PI * 0.42 - PI * 1.05 * i / 10.0 - 0.3) * 0.11 * p.s)
			p.shape(moon, 0.75)
			for x in [-0.22, 0.16]:
				p.oval(x, 0.12, 0.17, 0.15, 0.0)
				p.dot(x + 0.03, 0.12, 0.07)
				p.arc(x, 0.16, 0.21, PI * 0.2, PI * 0.8, 0.02)
				p.arc(x, 0.20, 0.23, PI * 0.25, PI * 0.75, 0.02)
				for k in 3: p.line([x - 0.10 + k * 0.10, -0.04 - 0.02 * (k % 2), x - 0.12 + k * 0.12, -0.12 - 0.02 * (k % 2)], 0.02)
			for q in [[-0.34, -0.34], [-0.06, -0.40]]: p.dot(q[0], q[1], 0.022)
		"goodwill":         # the last eight, under glass
			for i in 4: p.coin(-0.07 + 0.14 * (i % 2), 0.22 - 0.09 * (i / 2), 0.085)
			var dome := PackedVector2Array()
			for i in 15: dome.append(p.at(cos(PI + PI * i / 14.0) * 0.32, -0.06 + sin(PI + PI * i / 14.0) * 0.32))
			dome.append(p.at(0.32, 0.32)); dome.append(p.at(-0.32, 0.32))
			p.path(dome, p.ink, maxf(1.4, p.s * 0.03), true)
			p.arc(-0.02, -0.06, 0.24, PI * 1.05, PI * 1.4, 0.025)
			p.box(-0.42, 0.32, 0.84, 0.10, 0.6)
			p.oval(0, -0.43, 0.05, 0.05, 0.5)
		"lock":             # a door nobody is coming to fix
			p.box(-0.26, -0.44, 0.52, 0.90, 0.35)
			p.poly([-0.40, -0.26, 0.36, 0.06, 0.40, -0.06, -0.36, -0.38])
			p.poly([-0.40, 0.30, 0.36, -0.02, 0.40, 0.10, -0.36, 0.42])
			p.oval(0.16, 0.24, 0.04, 0.04, 0.9)
		"double_bill":
			p.stamp(-0.13, -0.06, 0.92, 0.75)
			p.stamp(0.13, 0.14, 0.92, 0.45)
		"rock_bottom":      # an open purse, and what lives in it
			p.poly([-0.36, 0.02, 0.36, 0.02, 0.42, 0.30, 0.26, 0.44, -0.26, 0.44, -0.42, 0.30], 0.5)
			p.line([-0.38, 0.0, -0.20, -0.10, 0.20, -0.10, 0.38, 0.0], 0.05)
			for s in [-1.0, 1.0]: p.poly([0.02, -0.28, 0.02 + 0.20 * s, -0.44, 0.02 + 0.24 * s, -0.26, 0.02 + 0.10 * s, -0.20], 0.25)
			p.line([0.02, -0.34, 0.02, -0.17], 0.045)
			p.line([0.02, -0.14, -0.05, -0.06, 0.03, 0.0], 0.018)
		"postage":          # his pile, and yours beside it
			for i in 5: p.coin(-0.22, 0.32 - i * 0.12, 0.17)
			for i in 5: p.coin(0.24, 0.32 - i * 0.12, 0.17)
			p.line([-0.02, -0.34, 0.24, -0.34], 0.035)
			p.line([0.15, -0.43, 0.25, -0.34, 0.15, -0.25], 0.035)
			p.line([-0.40, 0.46, 0.44, 0.46], 0.04)
		"terms":            # and one asterisk
			p.poly([-0.30, -0.46, 0.30, -0.46, 0.30, 0.40, 0.18, 0.46, 0.06, 0.40, -0.06, 0.46, -0.18, 0.40, -0.30, 0.46])
			for i in 8: p.line([-0.22, -0.36 + i * 0.095, 0.22 - 0.06 * (i % 3), -0.36 + i * 0.095], 0.018)
			p.oval(0.16, 0.10, 0.25, 0.25)
			for i in 3: p.path(PackedVector2Array([p.at(0.16, 0.10) + Vector2.from_angle(i * PI / 3.0 + PI / 2) * 0.17 * p.s, p.at(0.16, 0.10) - Vector2.from_angle(i * PI / 3.0 + PI / 2) * 0.17 * p.s]), p.ink, maxf(1.5, 0.07 * p.s))
		"everything":       # even the kettle
			p.arc(0, -0.12, 0.28, PI * 1.1, PI * 1.9, 0.05)
			p.poly([0.24, 0.02, 0.46, -0.18, 0.48, -0.08, 0.30, 0.22], 0.4)
			p.poly([-0.20, -0.18, 0.20, -0.18, 0.32, 0.34, -0.32, 0.34], 0.25)
			p.box(-0.35, 0.34, 0.70, 0.08, 0.8)
			p.oval(0, -0.21, 0.05, 0.04, 0.8)
			p.line([-0.08, 0.10, 0.08, 0.10], 0.06)
			p.coin(0.0, 0.0, 0.10)
		"global":           # the world, with a handle on it
			p.oval(0, -0.40, 0.09, 0.09, 0.7)
			p.box(-0.04, -0.33, 0.08, 0.12, 0.7)
			p.oval(0, 0.10, 0.34, 0.34, 0.12)
			p.shape(Look.round_shape(p.at(0, 0.10), Vector2(0.14, 0.34) * p.s, 26), 0.35)
			p.line([-0.34, 0.10, 0.34, 0.10], 0.025)
			for y in [-0.08, 0.28]: p.line([-0.28, y, 0.28, y], 0.02)
			p.box(-0.34, 0.42, 0.68, 0.06, 0.9)
		"queue":            # a door that opens onto a door
			for i in 4:
				var k := 1.0 - i * 0.24
				var o := Vector2(0.055 * i, 0.035 * i)
				p.box(-0.32 * k + o.x, -0.45 * k + o.y, 0.64 * k, 0.90 * k, 0.0 if i % 2 else 0.45)
				p.dot(-0.22 * k + o.x, 0.04 * k + o.y, 0.03 * k + 0.008)
		"time":             # an hourglass with his money in it
			p.box(-0.30, -0.46, 0.60, 0.08, 0.7)
			p.box(-0.30, 0.38, 0.60, 0.08, 0.7)
			p.poly([-0.24, -0.38, 0.24, -0.38, 0.22, -0.18, 0.03, 0.0, 0.22, 0.18, 0.24, 0.38, -0.24, 0.38, -0.22, 0.18, -0.03, 0.0, -0.22, -0.18])
			for q in [[-0.10, -0.22], [0.04, -0.24], [0.0, -0.13], [0.0, 0.08], [-0.11, 0.30], [0.02, 0.30], [0.13, 0.30], [-0.04, 0.21], [0.07, 0.21]]: p.coin(q[0], q[1], 0.055)

		"rent_rise":        # his flat, on its way up on a pile of his money
			for i in 4: p.coin(0.0, 0.42 - i * 0.085, 0.20)
			p.box(-0.24, -0.20, 0.48, 0.30, 0.0)
			p.poly([-0.32, -0.20, 0.0, -0.46, 0.32, -0.20], 0.6)
			p.box(0.10, -0.44, 0.08, 0.14, 0.7)
			p.box(-0.05, -0.06, 0.11, 0.16, 0.85)
			for x in [-0.19, 0.11]: p.box(x, -0.12, 0.09, 0.10, 0.25)
			for x in [-0.42, 0.42]: p.line([x, 0.34, x, 0.02], 0.035); p.line([x - 0.07, 0.11, x, 0.01, x + 0.07, 0.11], 0.035)
		"doomscroll":       # one thumb, and no bottom to the page
			p.poly([-0.26, 0.50, -0.34, 0.16, -0.24, 0.06, -0.14, 0.14, 0.34, 0.10, 0.36, 0.30, 0.22, 0.50], 0.2)
			p.poly([-0.20, -0.46, 0.20, -0.46, 0.24, -0.42, 0.24, 0.32, 0.20, 0.36, -0.20, 0.36, -0.24, 0.32, -0.24, -0.42], 0.9)
			p.box(-0.185, -0.37, 0.37, 0.62)
			for i in 4:
				p.box(-0.15, -0.33 + i * 0.15, 0.10, 0.10, 0.5 if i % 2 else 0.2)
				p.line([-0.01, -0.305 + i * 0.15, 0.14, -0.305 + i * 0.15], 0.025)
				p.line([-0.01, -0.26 + i * 0.15, 0.09, -0.26 + i * 0.15], 0.018)
			p.poly([-0.40, 0.30, -0.36, 0.12, -0.10, 0.00, 0.02, -0.02, 0.05, 0.06, -0.06, 0.14, -0.20, 0.34], 0.15)
			p.line([0.38, -0.34, 0.38, 0.02], 0.03)
			p.line([0.31, -0.07, 0.38, 0.03, 0.45, -0.07], 0.03)
		"inflation":        # it takes this much of it to buy a loaf
			p.oval(-0.30, 0.34, 0.13, 0.13, 0.15)
			p.dot(-0.30, 0.34, 0.03)
			p.line([0.12, 0.14, 0.18, 0.46], 0.045)
			p.line([-0.30, 0.34, 0.02, 0.10, 0.50, 0.02], 0.05)
			for q in [[-0.34, -0.20, 0.16], [-0.10, -0.26, -0.10], [0.10, -0.16, 0.22], [-0.24, -0.34, -0.06], [0.00, -0.40, 0.14], [-0.30, -0.08, -0.12], [-0.04, -0.10, 0.08]]:
				var at := Vector2(q[0], q[1])
				var note := []
				for c in [Vector2(-0.13, -0.07), Vector2(0.13, -0.07), Vector2(0.13, 0.07), Vector2(-0.13, 0.07)]:
					var d: Vector2 = at + c.rotated(q[2])
					note.append_array([d.x, d.y])
				p.poly(note, 0.0)
				p.oval(at.x, at.y, 0.035, 0.045, 0.7)
			p.poly([-0.48, -0.06, 0.24, -0.06, 0.12, 0.20, -0.30, 0.20], 0.55)
		"wage_freeze":      # his pay, with plenty of time to look at it
			p.poly([-0.36, -0.20, 0.0, -0.38, 0.36, -0.20, 0.0, -0.02], 0.0)
			p.poly([-0.36, -0.20, 0.0, -0.02, 0.0, 0.40, -0.36, 0.22], 0.14, 0.5)
			p.poly([0.36, -0.20, 0.0, -0.02, 0.0, 0.40, 0.36, 0.22], 0.34, -0.5)
			p.coin(-0.17, 0.10, 0.12, 0.75)
			p.coin(0.18, 0.09, 0.10, 0.75)
			p.line([-0.30, -0.08, -0.30, 0.10], 0.02)
			p.line([-0.22, -0.20, -0.02, -0.30], 0.02)
			p.poly([-0.48, 0.34, -0.30, 0.28, 0.0, 0.44, 0.34, 0.27, 0.48, 0.36, 0.26, 0.48, -0.24, 0.49], 0.0)
			for q in [[-0.36, -0.40], [0.36, -0.42]]:
				for i in 3: p.path(PackedVector2Array([p.at(q[0], q[1]) + Vector2.from_angle(i * PI / 3.0) * 0.08 * p.s, p.at(q[0], q[1]) - Vector2.from_angle(i * PI / 3.0) * 0.08 * p.s]), p.ink, maxf(1.0, p.s * 0.022))
		"inheritance":      # grandfather, and what's owed on him
			p.box(-0.34, -0.46, 0.68, 0.80, 0.65)
			p.box(-0.27, -0.39, 0.54, 0.66)
			p.poly([-0.24, 0.27, -0.20, 0.10, -0.07, 0.04, 0.07, 0.04, 0.20, 0.10, 0.24, 0.27], 0.8)
			p.oval(0.0, -0.08, 0.11, 0.14)
			p.poly([-0.11, -0.16, -0.10, -0.33, 0.10, -0.33, 0.11, -0.16], 0.9)
			p.line([-0.18, -0.16, 0.18, -0.16], 0.04)
			p.line([-0.09, -0.02, -0.03, -0.04, 0.0, -0.02, 0.03, -0.04, 0.09, -0.02], 0.035)
			for x in [-0.04, 0.04]: p.dot(x, -0.10, 0.014)
			p.line([0.34, 0.20, 0.30, 0.28], 0.02)
			p.poly([0.06, 0.34, 0.14, 0.24, 0.44, 0.28, 0.42, 0.50, 0.12, 0.46], 0.0)
			p.word("40%", 0.285, 0.42, 0.12)
		"burnout":          # at both ends
			p.poly([-0.30, -0.02, 0.30, -0.02, 0.30, 0.16, 0.24, 0.16, 0.22, 0.30, 0.17, 0.30, 0.16, 0.16, -0.10, 0.16, -0.12, 0.24, -0.17, 0.24, -0.18, 0.16, -0.24, 0.16, -0.25, 0.36, -0.30, 0.36], 0.12)
			for s in [-1.0, 1.0]:
				p.line([0.30 * s, 0.05, 0.37 * s, 0.01], 0.035)
				p.poly([0.37 * s, 0.05, 0.31 * s, -0.08, 0.37 * s, -0.24, 0.36 * s, -0.38, 0.46 * s, -0.20, 0.47 * s, -0.04, 0.42 * s, 0.05], 0.0)
				p.fill([0.385 * s, 0.03, 0.365 * s, -0.06, 0.40 * s, -0.15, 0.43 * s, -0.03])
				p.line([0.30 * s, -0.30, 0.24 * s, -0.38], 0.02)
			p.box(-0.07, 0.16, 0.14, 0.16, 0.6)
			p.poly([-0.24, 0.42, -0.16, 0.32, 0.16, 0.32, 0.24, 0.42], 0.6)

const SNOW := Color("fffaf0")
const SUN := Color("f3c64b")
const SKY := Color("9cc7d8")
const DARK := Color("2b2230")

static func _paint(p: Pen, id: String) -> void:
	var s := p.s
	match id:
		"raise":            # cake
			p.fill([-0.40, 0.36, -0.40, 0.04, 0.40, 0.04, 0.40, 0.36])
			p.fill([-0.40, 0.04, -0.40, -0.08, 0.40, -0.08, 0.40, 0.04, 0.28, 0.14, 0.14, 0.05, 0.0, 0.15, -0.14, 0.05, -0.28, 0.13], SUN)
			for x in [-0.2, 0.0, 0.2]:
				p.fill([x - 0.03, -0.08, x - 0.03, -0.28, x + 0.03, -0.28, x + 0.03, -0.08], SKY)
				p.dot(x, -0.35, 0.05, SUN)
		"glasses":
			for x: float in [-0.24, 0.24]:
				p.dot(x, 0.04, 0.17, SKY)
				p.ring(p.at(x, 0.04), 0.19 * s, 0, TAU, SNOW, maxf(2.0, 0.07 * s))
			p.line([-0.07, 0.0, 0.0, -0.05, 0.07, 0.0], 0.05)
			p.line([-0.43, 0.0, -0.48, -0.22], 0.05)
			p.line([0.43, 0.0, 0.48, -0.22], 0.05)
		"bea":              # the sign she puts out where nobody's to walk
			p.fill([0.10, -0.40, 0.20, -0.40, 0.44, 0.34, 0.32, 0.38], SNOW)
			p.fill([-0.17, -0.42, 0.15, -0.42, 0.30, 0.40, -0.34, 0.40], SUN)
			p.fill([-0.06, -0.34, 0.05, -0.34, 0.06, -0.28, -0.07, -0.28], DARK)
			p.fill([-0.07, -0.18, 0.06, -0.18, 0.03, 0.12, -0.04, 0.12], DARK)
			p.dot(-0.005, 0.24, 0.062, DARK)
		"credit":           # a book, open
			p.fill([-0.46, -0.24, -0.04, -0.16, -0.04, 0.30, -0.46, 0.22])
			p.fill([0.46, -0.24, 0.04, -0.16, 0.04, 0.30, 0.46, 0.22])
			for i in 3:
				p.path(PackedVector2Array([p.at(-0.38, -0.10 + i * 0.1), p.at(-0.12, -0.05 + i * 0.1)]), DARK, maxf(1.0, 0.03 * s))
				p.path(PackedVector2Array([p.at(0.38, -0.10 + i * 0.1), p.at(0.12, -0.05 + i * 0.1)]), DARK, maxf(1.0, 0.03 * s))
		"reflexes":         # the back of a bus
			p.fill([-0.38, -0.34, 0.38, -0.34, 0.38, 0.28, -0.38, 0.28], SUN)
			p.fill([-0.30, -0.24, 0.30, -0.24, 0.30, 0.0, -0.30, 0.0], SKY)
			p.dot(-0.22, 0.30, 0.10, DARK); p.dot(0.22, 0.30, 0.10, DARK)
			p.say("14", p.at(0, 0.19), int(0.2 * s), DARK)
		"insurance":
			var top := PackedVector2Array()
			for i in 15: top.append(p.at(cos(PI + PI * i / 14.0) * 0.46, 0.02 + sin(PI + PI * i / 14.0) * 0.42))
			p.sheet.poly(top, SNOW)
			p.line([0, 0.0, 0, 0.36, 0.08, 0.42, 0.14, 0.34], 0.06)
			p.dot(0, -0.42, 0.04)
		"hustle":           # a laptop, open, with a coin on it
			p.fill([-0.34, -0.34, 0.34, -0.34, 0.34, 0.14, -0.34, 0.14], DARK)
			p.fill([-0.28, -0.28, 0.28, -0.28, 0.28, 0.08, -0.28, 0.08], SKY)
			p.fill([-0.46, 0.16, 0.46, 0.16, 0.40, 0.30, -0.40, 0.30])
			p.coin(0.0, -0.10, 0.13)
		"strike", "walkout":
			var spots := [0.0] if id == "strike" else [-0.28, 0.0, 0.28]
			for x: float in spots:
				var k := 1.0 if id == "strike" else 0.62
				p.line([x, 0.0, x, 0.46], 0.06)
				p.fill([x - 0.38 * k, -0.40 * k, x + 0.38 * k, -0.40 * k, x + 0.38 * k, 0.10 * k, x - 0.38 * k, 0.10 * k], SNOW if x == 0.0 else SUN)
				p.path(PackedVector2Array([p.at(x - 0.24 * k, -0.15 * k), p.at(x + 0.24 * k, -0.15 * k)]), DARK, maxf(1.5, 0.08 * s * k))
		"limit":            # he said it out loud
			p.fill([-0.44, -0.36, 0.44, -0.36, 0.44, 0.16, 0.0, 0.16, -0.20, 0.40, -0.18, 0.16, -0.44, 0.16])
			p.say("No", p.at(0, 0.03), int(0.40 * s), DARK)
		"smarts":
			p.ring(p.at(-0.08, -0.08), 0.26 * s, 0, TAU, SNOW, maxf(2.0, 0.10 * s))
			p.line([0.12, 0.12, 0.38, 0.38], 0.13)
			p.dot(-0.08, -0.08, 0.10, SUN)
		"cards":            # one of them, two boxes rubbed off and the coin on the third
			p.fill([-0.44, -0.30, 0.36, -0.42, 0.46, 0.26, -0.34, 0.38], SUN)
			p.fill([-0.44, -0.30, 0.36, -0.42, 0.385, -0.25, -0.415, -0.13], Color("ef4d8a"))
			for i in 3:
				p.dot(-0.20 + i * 0.235, 0.13 - i * 0.035, 0.105, SNOW if i < 2 else Color("9aa2a8"))
				if i < 2: p.dot(-0.20 + i * 0.235, 0.13 - i * 0.035, 0.045, Color("ef4d8a"))
			p.coin(0.36, 0.20, 0.17)
		"cash_back":        # a biscuit tin
			p.fill([-0.30, -0.38, -0.14, -0.44, -0.08, -0.10, -0.26, -0.08])
			p.fill([0.0, -0.44, 0.18, -0.40, 0.16, -0.08, 0.0, -0.10], SUN)
			p.fill([-0.42, -0.10, 0.42, -0.10, 0.38, 0.38, -0.38, 0.38], SKY)
			p.fill([-0.42, -0.10, 0.42, -0.10, 0.41, 0.0, -0.41, 0.0])
		"fund":             # a sock
			p.fill([-0.20, -0.44, 0.14, -0.44, 0.16, 0.06, 0.38, 0.24, 0.34, 0.42, 0.06, 0.42, -0.18, 0.18])
			p.fill([-0.20, -0.44, 0.14, -0.44, 0.14, -0.30, -0.20, -0.30], SUN)
			p.coin(0.20, 0.27, 0.10)
		"autopay":          # the first of the month
			p.fill([-0.36, -0.32, 0.36, -0.32, 0.36, 0.40, -0.36, 0.40])
			p.fill([-0.36, -0.40, 0.36, -0.40, 0.36, -0.20, -0.36, -0.20], SUN)
			p.say("1", p.at(0, 0.30), int(0.48 * s), DARK)
		"master_key":
			p.ring(p.at(0, -0.26), 0.18 * s, 0, TAU, SNOW, maxf(1.5, 0.05 * s))
			for a in [-0.55, 0.0, 0.55]:
				var d := Vector2.from_angle(PI / 2 + a) * s
				var root := p.at(0, -0.12)
				p.path(PackedVector2Array([root, root + d * 0.50]), SUN if a == 0.0 else SNOW, maxf(1.5, 0.08 * s))
				p.path(PackedVector2Array([root + d * 0.40, root + d * 0.40 + d.orthogonal() * 0.13]), SUN if a == 0.0 else SNOW, maxf(1.5, 0.07 * s))
		"loophole":         # a cup of tea with someone who can help
			p.fill([-0.36, -0.10, 0.24, -0.10, 0.18, 0.30, -0.28, 0.30])
			p.ring(p.at(0.24, 0.06), 0.12 * s, -PI / 2, PI / 2, SNOW, maxf(1.5, 0.07 * s))
			p.fill([-0.44, 0.32, 0.34, 0.32, 0.28, 0.40, -0.38, 0.40], SUN)
			for x in [-0.18, 0.04]: p.path(p.many([x, -0.18, x + 0.06, -0.26, x, -0.34, x + 0.06, -0.42]), SNOW, maxf(1.2, 0.045 * s))
		"dash":
			for x in [-0.36, -0.08, 0.20]: p.line([x - 0.12, -0.32, x + 0.14, 0.0, x - 0.12, 0.32], 0.1)
