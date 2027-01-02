class_name Look
extends RefCounted
## The game's one look: the world is an engraving on a banknote.
##
## Three ways to print, and each one means something. Keep it that way.
##   Underprint   the building. Pale, thin lines in the floor's own color.
##   Intaglio     anything the Company uses to take money. Near-black, heavy, outlined.
##   Solid paint  the person, what belongs to them, and the money. Nothing else is ever solid color.
## Vermilion is the Courier's alone. Outside the room he's in it's always dim, and outside his building it's dark,
## but the lights go right out only for a legendary, and the only bright page in the game is the day he makes it.

const PAPER := Color("efe4cb")
const PAPER_LIGHT := Color("f9f3e3")
const PAPER_DARK := Color("ddcda9")
const INK := Color("16201f")
const FADED := Color("6a6a58")          # ink that matters less
const COURIER := Color("e2472b")
const OXBLOOD := Color("7a1522")        # the Company's red, for final demands. Nothing like his
const GOLD := Color("f0ae1c")
const GOLD_DARK := Color("a86a10")
const GOLD_LIGHT := Color("ffdf86")
const NIGHT := Color("0b0a12")          # the room under a blacklight

## Outside his building it's always dark. Inside, the paper is as grubby as the floor is poor: dim at the
## bottom, and nearly clean by the top. The room he's in is always lit.
static func dark(floor_no: int) -> Color: return Color("0c1413").lerp(NOTES[floor_no].ink.darkened(0.55), 0.38)
## Its neon: the one bright color on the floor that isn't him or money. Signs, a few windows, the light behind the blinds.
static func neon(floor_no: int) -> Color: return NOTES[floor_no].hidden.lerp(NOTES[floor_no].ink.lightened(0.3), 0.25)
static func night(floor_no: int) -> Color: return dark(floor_no).darkened(0.35)      # the ink in a room with nobody in it
static func pale(floor_no: int) -> Color: return PAPER.lerp(NOTES[floor_no].ink.lightened(0.25), 0.22)      # ink for the dark
static func dim(floor_no: int, paper := PAPER) -> Color:
	var clean := floor_no / 4.0
	var c := paper.lerp(NOTES[floor_no].ink, lerpf(0.13, 0.06, clean))
	return c.darkened(lerpf(0.27, 0.08, clean))

## One note per floor: what it is worth, and the color it is printed in.
const NOTES := [
	{"worth": "1", "ink": Color("2f6b52"), "hidden": Color("27e0a0")},
	{"worth": "5", "ink": Color("8a4b25"), "hidden": Color("ff9a3d")},
	{"worth": "20", "ink": Color("3d4a8c"), "hidden": Color("5a8cff")},
	{"worth": "50", "ink": Color("a83a62"), "hidden": Color("ff4fa0")},
	{"worth": "100", "ink": Color("6b5a1e"), "hidden": Color("e8e04a")},
]

static var title: Font = preload("res://fonts/DiplomataSC-Regular.ttf")
## Names over doors: an old picture-house sign. Only for headings, 22 and up.
static var sign: Font = preload("res://fonts/Limelight-Regular.ttf")
static var head: Font = _cut("res://fonts/Besley.ttf", 700)
static var body: Font = _cut("res://fonts/Besley.ttf", 480)
static var number: Font = _cut("res://fonts/Besley.ttf", 850)
static var close: Font = _cut("res://fonts/Besley.ttf", 480, -7)      # the same as body with the lines set closer, for notes
static var hand: Font = preload("res://fonts/Besley-Italic.ttf")

static func _cut(path: String, weight: int, lead := 0) -> Font:
	var f := FontVariation.new()
	f.base_font = load(path)
	f.spacing_bottom = lead
	f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
	return f

## Set this above 0 while drawing words much bigger than their font size, or they come out soft.
static var sharp := 0.0

static func text(ci: CanvasItem, font: Font, pos: Vector2, s: String, size: int, color: Color, align := 0) -> void:
	## align: 0 = pos is the left end, 1 = the middle, 2 = the right end
	var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	ci.draw_string(font, pos - Vector2(w * align * 0.5, 0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color, 3, 0, 0, sharp)

static func wide(font: Font, s: String, size: int) -> float: return font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x

## A sentence in lines of much the same length, so nothing's left on its own at the end.
static func lines(font: Font, words: String, size: int, wide: float) -> PackedStringArray:
	var n := ceili(Look.wide(font, words, size) / wide)
	if n < 2: return [words]
	var out := PackedStringArray([""])
	for w in words.split(" "):
		var longer := (out[-1] + " " + w).strip_edges()
		if out.size() < n and Look.wide(font, longer, size) > Look.wide(font, words, size) / n * 1.06: out.append(w)
		else: out[-1] = longer
	return out

## Words over several lines. Returns how far down they reach.
static func block(ci: CanvasItem, font: Font, pos: Vector2, s: String, width: float, size: int, color: Color, middle := false) -> float:
	var align := HORIZONTAL_ALIGNMENT_CENTER if middle else HORIZONTAL_ALIGNMENT_LEFT
	ci.draw_multiline_string(font, pos, s, align, width, size, -1, color, 3, 3, 0, 0, sharp)
	return pos.y + font.get_multiline_string_size(s, align, width, size).y

static var _coins := {}

## Coins are all over the place, so each size and turn of one is made once and kept.
static func coin(ci: CanvasItem, p: Vector2, r: float, turn := 1.0) -> void:
	var w := maxf(0.18, absf(turn))
	var key := Vector2i(roundi(r * 4.0), roundi(w * 24.0))
	if not _coins.has(key):
		var s := Sheet.new()
		s.coin(Vector2.ZERO, r, w)
		_coins[key] = s.mesh()
	ci.draw_mesh(_coins[key], null, Transform2D(0.0, p))

static var _blocks := {}
static var _worn_out := {}         # the blocks before these, kept because something on the screen may still be printed with one

## Nearly everything drawn on paper is the same as it was last frame, and the engine would make each round or ruled
## thing again for the graphics card every time. So it's cut once, like a printer's block, and stamped after that.
static func _stamp(ci: CanvasItem, key: int, cut: Callable, color: Color, at := Vector2.ZERO, turn := 0.0) -> void:
	if not _blocks.has(key):
		if _blocks.size() > 1600:
			_worn_out = _blocks
			_blocks = {}
			(Engine.get_main_loop() as SceneTree).root.propagate_call("queue_redraw")
		var s: Sheet = cut.call()
		_blocks[key] = null if s.order.is_empty() else s.mesh()
	if _blocks[key] != null: ci.draw_mesh(_blocks[key], null, Transform2D(turn, at), color)

## For shapes that may be moving: it gets a block once it's been the same for a few frames.
static func _seen_before(key: int) -> bool:
	if _blocks.has(key): return true
	if _seen.size() > 4000: _seen.clear()
	_seen[key] = _seen.get(key, 0) + 1
	return _seen[key] > 6
static var _seen := {}

static func disc(ci: CanvasItem, c: Vector2, r: float, color: Color) -> void:
	var round_to := maxf(0.25, roundf(r * 8.0) / 8.0)
	_stamp(ci, hash(["disc", round_to]), func() -> Sheet:
		var s := Sheet.new()
		s.soft_disc(round_to)
		return s, color, c)

static func arc(ci: CanvasItem, c: Vector2, r: float, from: float, to: float, color: Color, w: float) -> void:
	var key := hash([r, from, to, w])
	var points := clampi(int(absf(to - from) * (4.0 + r * 0.16)), 6, 96)
	if not _seen_before(key):
		ci.draw_arc(c, r, from, to, points, color, w, true)
		return
	_stamp(ci, key, func() -> Sheet:
		var s := Sheet.new()
		var whole := absf(to - from) >= TAU - 0.001
		s.path(round_shape(Vector2.ZERO, Vector2(r, r), points, from, to), Color.WHITE, w, whole)
		return s, color, c)

static func thread(ci: CanvasItem, pts: PackedVector2Array, color: Color, w: float) -> void:
	var key := hash([pts, w])
	if pts.size() < 2: return
	if not _seen_before(key):
		ci.draw_polyline(pts, color, w, true)
		return
	_stamp(ci, key, func() -> Sheet:
		var s := Sheet.new()
		var whole := pts.size() > 3 and pts[0].is_equal_approx(pts[-1])
		s.path(pts.slice(0, -1) if whole else pts, Color.WHITE, w, whole)
		return s, color)

static func fill(ci: CanvasItem, shape: PackedVector2Array, color: Color) -> void:
	var key := hash([shape, "fill"])
	if not _seen_before(key):
		ci.draw_colored_polygon(shape, color)
		return
	_stamp(ci, key, func() -> Sheet:
		var s := Sheet.new()
		s.poly(shape, Color.WHITE)
		return s, color)

## Many small shapes printed in one go. The graphics card would sooner be asked once than eighty times.
class Sheet:
	var at := PackedVector2Array()
	var ink := PackedColorArray()
	var order := PackedInt32Array()
	var move := Transform2D.IDENTITY

	func poly(shape: PackedVector2Array, color: Color) -> void:
		var first := at.size()
		at.append_array(move * shape)
		for i in shape.size(): ink.append(color)
		for i in Geometry2D.triangulate_polygon(shape): order.append(first + i)

	func disc(c: Vector2, r: Vector2, color: Color, points := 24) -> void:
		var first := at.size()
		at.append_array(move * Look.round_shape(c, r, points))
		for i in points: ink.append(color)
		for i in points - 2: order.append_array([first, first + i + 1, first + i + 2])

	## A line with a soft edge a pixel wide on each side of it.
	func line(path: PackedVector2Array, color: Color, width: float) -> void:
		var clear := Color(color, 0.0)
		for i in path.size() - 1:
			var a := move * path[i]
			var b := move * path[i + 1]
			var out := (b - a).normalized().orthogonal()
			var first := at.size()
			for side: float in [-width * 0.5 - 0.7, -width * 0.5 + 0.3, width * 0.5 - 0.3, width * 0.5 + 0.7]:
				at.append_array([a + out * side, b + out * side])
			ink.append_array([clear, clear, color, color, color, color, clear, clear])
			for k in [0, 2, 4]: order.append_array([first + k, first + k + 1, first + k + 3, first + k, first + k + 3, first + k + 2])

	## The same, joined up properly at the corners. Use it for anything thicker than a hair.
	func path(pts: PackedVector2Array, color: Color, width: float, closed := false) -> void:
		var clear := Color(color, 0.0)
		var first := at.size()
		var n := pts.size()
		for i in n:
			var before := (pts[i] - pts[(i + n - 1) % n]).normalized() if closed or i > 0 else Vector2.ZERO
			var after := (pts[(i + 1) % n] - pts[i]).normalized() if closed or i < n - 1 else Vector2.ZERO
			var out := (before + after).normalized().orthogonal()
			out /= maxf(0.5, absf(out.dot((after if after != Vector2.ZERO else before).orthogonal())))
			for side: float in [-width * 0.5 - 0.7, -width * 0.5 + 0.3, width * 0.5 - 0.3, width * 0.5 + 0.7]: at.append(move * (pts[i] + out * side))
			ink.append_array([clear, color, color, clear])
		for i in n if closed else n - 1:
			var a := first + i * 4
			var b := first + (i + 1) % n * 4
			for k in 3: order.append_array([a + k, a + k + 1, b + k + 1, a + k, b + k + 1, b + k])

	## Pairs of points, a line for each. See Look.rule.
	func ruled(pairs: PackedVector2Array, color: Color, width: float) -> void:
		for i in range(0, pairs.size(), 2): line(PackedVector2Array([pairs[i], pairs[i + 1]]), color, width)

	## White, with an edge a pixel wide.
	func soft_disc(r: float) -> void:
		var n := clampi(int(r * 1.5) + 14, 16, 90)
		for ring in [[maxf(0.0, r - 0.5), 1.0], [r + 0.6, 0.0]]:
			for p in Look.round_shape(Vector2.ZERO, Vector2.ONE * ring[0], n):
				at.append(p)
				ink.append(Color(1, 1, 1, ring[1]))
		for i in n - 2: order.append_array([0, i + 1, i + 2])
		for i in n: order.append_array([i, n + i, n + (i + 1) % n, i, n + (i + 1) % n, (i + 1) % n])

	func dot(c: Vector2, r: float, color: Color) -> void:
		disc(c, Vector2(r, r), color)
		path(Look.round_shape(c, Vector2(r, r), 24), color, 0.6, true)

	func coin(c: Vector2, r: float, turn := 1.0) -> void:
		var w := maxf(0.18, absf(turn))
		disc(c, Vector2(r + 1.5, r + 1.5) * Vector2(w, 1) + Vector2(0.6, 0), INK)
		disc(c, Vector2(r * w, r), GOLD_DARK)
		disc(c + Vector2(0, -r * 0.1), Vector2(r * w * 0.9, r * 0.88), GOLD)
		if w > 0.4: line(Look.round_shape(c + Vector2(0, -r * 0.1), Vector2(r * w, r) * 0.6, 12, PI * 0.9, PI * 1.75), GOLD_LIGHT, maxf(1.2, r * 0.15))

	func print_on(ci: CanvasItem) -> void:
		if not order.is_empty(): RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), order, at, ink)

	func mesh() -> ArrayMesh:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = at
		arrays[Mesh.ARRAY_COLOR] = ink
		arrays[Mesh.ARRAY_INDEX] = order
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		return m

# --- Printing -------------------------------------------------------------------

## Fills a shape with engraved lines. `tone` 0 is bare paper, 1 is nearly solid.
static func hatch(ci: CanvasItem, shape: PackedVector2Array, tone: float, color := INK, gap := 4.0, slant := -0.6) -> void:
	if tone <= 0.01: return
	var key := hash([shape, gap, slant, tone])
	if not _seen_before(key):
		var lines := rule(shape, gap, slant)
		if lines.size() > 1: ci.draw_multiline(lines, color, gap * tone * 0.85, true)
		return
	_stamp(ci, key, func() -> Sheet:
		var s := Sheet.new()
		s.ruled(rule(shape, gap, slant), Color.WHITE, gap * tone * 0.85)
		return s, color)

## The lines that fill a shape, as pairs of points.
static func rule(shape: PackedVector2Array, gap: float, slant: float) -> PackedVector2Array:
	var along := Vector2.from_angle(slant)
	var across := along.orthogonal()
	var lo := INF
	var hi := -INF
	for p in shape:
		lo = minf(lo, p.dot(across))
		hi = maxf(hi, p.dot(across))
	var all := PackedVector2Array()
	var v := ceilf(lo / gap) * gap
	while v < hi:
		var a := across * v - along * 2000.0
		for piece in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([a, a + along * 4000.0]), shape):
			if piece.size() > 1: all.append_array([piece[0], piece[-1]])
		v += gap
	return all

static func shape_of(r: Rect2) -> PackedVector2Array:
	return PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])

static func round_shape(c: Vector2, r: Vector2, points := 28, from := 0.0, to := TAU) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in points: out.append(c + Vector2.from_angle(lerpf(from, to, i / float(points if to - from >= TAU else points - 1))) * r)
	return out

static func outline(ci: CanvasItem, shape: PackedVector2Array, color := INK, width := 2.0) -> void:
	var closed := shape.duplicate()
	closed.append(shape[0])
	thread(ci, closed, color, width)

## A slip of note paper: pale sheet, printed frame, and an engraved shadow where it lies on the page.
static func slip(ci: CanvasItem, r: Rect2, color := INK, paper := PAPER_LIGHT, lift := 5.0) -> void:
	if lift > 0.0: hatch(ci, shape_of(Rect2(r.position + Vector2(lift, lift), r.size)), 0.5, Color(INK, 0.75), 3.0, -0.5)
	# The corners are cut square, the way a sign's are.
	var cut := clampf(r.size.y * 0.11, 3.0, 7.0)
	ci.draw_rect(r.grow_individual(-cut, 0, -cut, 0), paper)
	ci.draw_rect(r.grow_individual(0, -cut, 0, -cut), paper)
	cut_line(ci, r, cut, color, 2.0)
	cut_line(ci, r.grow(-3.5), cut, Color(color, 0.55), 1.0)

## A line round a sheet with its corners cut square. All plain rectangles, which the graphics card takes in one go.
static func cut_line(ci: CanvasItem, r: Rect2, cut: float, color: Color, w: float) -> void:
	var a := r.position
	var b := r.end - Vector2(w, w)
	for y: float in [a.y, b.y]: ci.draw_rect(Rect2(a.x + cut, y, r.size.x - cut * 2.0, w), color)
	for x: float in [a.x, b.x]: ci.draw_rect(Rect2(x, a.y + cut, w, r.size.y - cut * 2.0), color)
	for x: float in [a.x, b.x - cut]:
		for y: float in [a.y + cut, b.y - cut]: ci.draw_rect(Rect2(x + (w if x == a.x else 0.0), y, cut, w), color)
	for x: float in [a.x + cut, b.x - cut]:
		for y: float in [a.y + w, b.y - cut]: ci.draw_rect(Rect2(x, y, w, cut - (w if y < b.y - cut else 0.0)), color)

## The wave pattern on real money: two or three threads weaving round a ring.
static func rosette(ci: CanvasItem, c: Vector2, r0: float, r1: float, petals: int, color: Color, turn := 0.0, threads := 3, width := 1.0) -> void:
	var mid := (r0 + r1) * 0.5
	var swing := (r1 - r0) * 0.5
	var key := hash([r0, r1, petals, threads, width])
	if _seen_before(key):
		_stamp(ci, key, func() -> Sheet:
			var s := Sheet.new()
			for t in threads:
				var line := PackedVector2Array()
				var n := petals * (10 if r1 < 130.0 else 22)
				for i in n: line.append(Vector2.from_angle(TAU * i / n) * (mid + swing * sin(TAU * i / n * petals + t * TAU / threads)))
				s.path(line, Color.WHITE, width, true)
			return s, color, c, turn)
		return
	for t in threads:
		var line := PackedVector2Array()
		var n := petals * (10 if r1 < 130.0 else 22)
		for i in n + 1:
			var a := TAU * i / n
			line.append(c + Vector2.from_angle(a + turn) * (mid + swing * sin(a * petals + t * TAU / threads)))
		thread(ci, line, color, width)

## A border strip of the same weave, for the edges of notes and panels.
static func weave(ci: CanvasItem, a: Vector2, b: Vector2, high: float, color: Color, turn := 0.0) -> void:
	var along := (b - a).normalized()
	var out := along.orthogonal()
	var length := a.distance_to(b)
	var waves := maxf(1.0, roundf(length / (high * 2.2)))
	for t in 3:
		var line := PackedVector2Array()
		var n := int(waves * 8)
		for i in n + 1:
			var k := float(i) / n
			line.append(a + along * length * k + out * high * 0.5 * sin(k * waves * TAU + t * TAU / 3.0 + turn))
		thread(ci, line, color, 1.0)

static func tool_icon(ci: CanvasItem, kind: String, c: Vector2, s: float, color: Color) -> void:
	var dark := color.darkened(0.55)
	var hole := PAPER_LIGHT if color.get_luminance() < 0.5 else INK      # what shows through the gaps in one
	match kind:
		"subscription":
			# a television with its aerial up
			ci.draw_rect(Rect2(c + Vector2(-0.46, -0.20) * s, Vector2(0.92, 0.62) * s), color, false, 0.09 * s)
			ci.draw_rect(Rect2(c + Vector2(-0.34, -0.08) * s, Vector2(0.48, 0.38) * s), color)
			for y in [0.0, 0.2]: disc(ci, c + Vector2(0.29, y) * s, 0.055 * s, color)
			for x in [-0.27, 0.27]: ci.draw_line(c + Vector2(0, -0.2) * s, c + Vector2(x, -0.52) * s, color, 0.07 * s, true)
		"bill":
			ci.draw_rect(Rect2(c + Vector2(-0.09, -0.52) * s, Vector2(0.18, 0.5) * s), dark)
			ci.draw_rect(Rect2(c + Vector2(-0.44, -0.08) * s, Vector2(0.88, 0.32) * s), color)
			ci.draw_rect(Rect2(c + Vector2(-0.36, 0.34) * s, Vector2(0.72, 0.1) * s), dark)
		"collector":
			# a telephone with a dial
			arc(ci, c + Vector2(0, 0.10) * s, 0.47 * s, PI * 1.16, PI * 1.84, color, 0.15 * s)
			for x in [-0.40, 0.40]: disc(ci, c + Vector2(x, -0.12) * s, 0.12 * s, color)
			fill(ci, PackedVector2Array([c + Vector2(-0.17, -0.18) * s, c + Vector2(0.17, -0.18) * s, c + Vector2(0.42, 0.46) * s, c + Vector2(-0.42, 0.46) * s]), color)
			arc(ci, c + Vector2(0, 0.17) * s, 0.13 * s, 0, TAU, PAPER if color.get_luminance() < 0.5 else INK, 0.06 * s)
		"paperwork":
			# a desk with a form on it, and a pen
			ci.draw_rect(Rect2(c + Vector2(-0.50, 0.02) * s, Vector2(1.0, 0.11) * s), color)
			for x in [-0.44, 0.20]: ci.draw_rect(Rect2(c + Vector2(x, 0.13) * s, Vector2(0.24, 0.34) * s), color)
			fill(ci, PackedVector2Array([c + Vector2(-0.30, -0.04) * s, c + Vector2(-0.18, -0.36) * s, c + Vector2(0.14, -0.36) * s, c + Vector2(0.02, -0.04) * s]), color)
			ci.draw_line(c + Vector2(0.16, -0.05) * s, c + Vector2(0.38, -0.46) * s, color, 0.08 * s, true)
		"loan":
			ci.draw_rect(Rect2(c + Vector2(-0.48, -0.36) * s, Vector2(0.96, 0.72) * s), color, false, 0.08 * s)
			Look.text(ci, head, c + Vector2(0, 0.17 * s), "+%", int(0.48 * s), color, 1)
		"camera":
			# on a post, with its flash out to one side
			ci.draw_rect(Rect2(c + Vector2(-0.40, -0.40) * s, Vector2(0.60, 0.46) * s), color)
			disc(ci, c + Vector2(-0.10, -0.17) * s, 0.17 * s, hole)
			disc(ci, c + Vector2(-0.10, -0.17) * s, 0.08 * s, color)
			ci.draw_rect(Rect2(c + Vector2(-0.16, 0.06) * s, Vector2(0.12, 0.42) * s), color)
			ci.draw_rect(Rect2(c + Vector2(-0.34, 0.42) * s, Vector2(0.48, 0.09) * s), color)
			for a in [-0.6, 0.0, 0.6]: ci.draw_line(c + Vector2(0.26, -0.18) * s + Vector2.from_angle(a) * 0.04 * s, c + Vector2(0.26, -0.18) * s + Vector2.from_angle(a) * 0.25 * s, color, 0.07 * s, true)
		"tax":
			# a pair of scales, and one side's had more
			ci.draw_line(c + Vector2(0, -0.44) * s, c + Vector2(0, 0.42) * s, color, 0.10 * s, true)
			ci.draw_rect(Rect2(c + Vector2(-0.26, 0.38) * s, Vector2(0.52, 0.10) * s), color)
			ci.draw_line(c + Vector2(-0.42, -0.38) * s, c + Vector2(0.42, -0.22) * s, color, 0.08 * s, true)
			for side in [[-0.40, -0.36, -0.02], [0.40, -0.22, 0.14]]:
				var pan := c + Vector2(side[0], side[2]) * s
				thread(ci, PackedVector2Array([pan + Vector2(-0.16, 0) * s, c + Vector2(side[0], side[1]) * s, pan + Vector2(0.16, 0) * s]), color, 0.045 * s)
				fill(ci, round_shape(pan, Vector2(0.21, 0.17) * s, 12, 0.0, PI), color)
		"revolve":
			# the door from above, and which way it goes
			arc(ci, c, 0.43 * s, 0.35, PI - 0.35, color, 0.09 * s)
			arc(ci, c, 0.43 * s, PI + 0.35, TAU - 0.35, color, 0.09 * s)
			for i in 4: ci.draw_line(c, c + Vector2.from_angle(i * PI / 2 + PI / 4) * 0.36 * s, color, 0.09 * s, true)
			disc(ci, c, 0.09 * s, color)
		"late":
			# an hourglass
			for y in [-0.46, 0.38]: ci.draw_rect(Rect2(c + Vector2(-0.34, y) * s, Vector2(0.68, 0.09) * s), color)
			thread(ci, PackedVector2Array([c + Vector2(-0.27, -0.36) * s, c + Vector2(-0.04, 0.0) * s, c + Vector2(-0.27, 0.38) * s]), color, 0.07 * s)
			thread(ci, PackedVector2Array([c + Vector2(0.27, -0.36) * s, c + Vector2(0.04, 0.0) * s, c + Vector2(0.27, 0.38) * s]), color, 0.07 * s)
			fill(ci, PackedVector2Array([c + Vector2(-0.22, 0.38) * s, c + Vector2(0, 0.10) * s, c + Vector2(0.22, 0.38) * s]), color)
		"clock":
			# a clock with a card under it
			disc(ci, c + Vector2(0, -0.16) * s, 0.36 * s, color)
			disc(ci, c + Vector2(0, -0.16) * s, 0.25 * s, hole)
			thread(ci, PackedVector2Array([c + Vector2(0, -0.35) * s, c + Vector2(0, -0.16) * s, c + Vector2(0.13, -0.08) * s]), color, 0.07 * s)
			ci.draw_rect(Rect2(c + Vector2(-0.38, 0.20) * s, Vector2(0.76, 0.10) * s), color)
			ci.draw_rect(Rect2(c + Vector2(-0.17, 0.30) * s, Vector2(0.34, 0.22) * s), color, false, 0.06 * s)
		"records":
			# a filing cabinet with a drawer out
			ci.draw_rect(Rect2(c + Vector2(-0.30, -0.48) * s, Vector2(0.60, 0.96) * s), color, false, 0.08 * s)
			for y in [-0.13, 0.18]: ci.draw_line(c + Vector2(-0.30, y) * s, c + Vector2(0.30, y) * s, color, 0.07 * s, true)
			ci.draw_rect(Rect2(c + Vector2(-0.44, -0.46) * s, Vector2(0.88, 0.25) * s), color)
			ci.draw_rect(Rect2(c + Vector2(-0.10, -0.38) * s, Vector2(0.20, 0.08) * s), hole)
			for y in [0.01, 0.32]: ci.draw_rect(Rect2(c + Vector2(-0.10, y) * s, Vector2(0.20, 0.06) * s), color)
		"algorithm":
			# a machine with two reels, and a number on its screen
			ci.draw_rect(Rect2(c + Vector2(-0.44, -0.46) * s, Vector2(0.88, 0.94) * s), color)
			for x in [-0.20, 0.20]:
				disc(ci, c + Vector2(x, -0.23) * s, 0.15 * s, hole)
				disc(ci, c + Vector2(x, -0.23) * s, 0.055 * s, color)
			ci.draw_rect(Rect2(c + Vector2(-0.33, 0.02) * s, Vector2(0.66, 0.34) * s), hole)
			for i in 3: ci.draw_rect(Rect2(c + Vector2(-0.24 + i * 0.18, 0.24 - i * 0.07) * s, Vector2(0.11, 0.09 + i * 0.07) * s), color)
		"sale":
			# a price ticket on a string
			fill(ci, PackedVector2Array([c + Vector2(-0.48, -0.02) * s, c + Vector2(-0.22, -0.30) * s, c + Vector2(0.48, -0.30) * s, c + Vector2(0.48, 0.26) * s, c + Vector2(-0.22, 0.26) * s]), color)
			disc(ci, c + Vector2(-0.27, -0.02) * s, 0.065 * s, hole)
			ci.draw_line(c + Vector2(0.0, 0.15) * s, c + Vector2(0.28, -0.19) * s, hole, 0.07 * s, true)
			for q in [Vector2(0.0, -0.13), Vector2(0.28, 0.09)]: disc(ci, c + q * s, 0.07 * s, hole)
		"contract":
			# a form with a padlock on it
			ci.draw_rect(Rect2(c + Vector2(-0.42, -0.48) * s, Vector2(0.62, 0.90) * s), color, false, 0.07 * s)
			for y in [-0.30, -0.14, 0.02]: ci.draw_line(c + Vector2(-0.30, y) * s, c + Vector2(0.08, y) * s, color, 0.06 * s, true)
			ci.draw_rect(Rect2(c + Vector2(-0.08, 0.04) * s, Vector2(0.60, 0.50) * s), hole)
			arc(ci, c + Vector2(0.22, 0.14) * s, 0.13 * s, PI, TAU, color, 0.07 * s)
			ci.draw_rect(Rect2(c + Vector2(0.01, 0.14) * s, Vector2(0.42, 0.34) * s), color)

static func padlock(ci: CanvasItem, c: Vector2, s: float, color: Color) -> void:
	arc(ci, c + Vector2(0, -0.1) * s, 0.23 * s, PI, TAU, color, 0.1 * s)
	ci.draw_rect(Rect2(c + Vector2(-0.36, -0.08) * s, Vector2(0.72, 0.54) * s), color)
	disc(ci, c + Vector2(0, 0.16) * s, 0.09 * s, PAPER)
