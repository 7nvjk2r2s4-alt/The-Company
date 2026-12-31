class_name Look
extends RefCounted
## The game's one look: the world is an engraving on a banknote.
##
## Three ways to print, and each one means something. Keep it that way.
##   Underprint   the building. Pale, thin lines in the floor's own color.
##   Intaglio     anything the Company uses to take money. Near-black, heavy, outlined.
##   Solid paint  the person, what belongs to them, and the money. Nothing else is ever solid color.
## Vermilion is the Courier's alone. The lights go out only for a legendary.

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

## One note per floor: what it is worth, and the color it is printed in.
const NOTES := [
	{"worth": "1", "ink": Color("2f6b52"), "hidden": Color("27e0a0")},
	{"worth": "5", "ink": Color("8a4b25"), "hidden": Color("ff9a3d")},
	{"worth": "20", "ink": Color("3d4a8c"), "hidden": Color("5a8cff")},
	{"worth": "50", "ink": Color("a83a62"), "hidden": Color("ff4fa0")},
	{"worth": "100", "ink": Color("6b5a1e"), "hidden": Color("e8e04a")},
]

static var title: Font = preload("res://fonts/DiplomataSC-Regular.ttf")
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
		s.disc(Vector2.ZERO, Vector2(r + 1.5, r + 1.5) * Vector2(w, 1) + Vector2(0.6, 0), INK)
		s.disc(Vector2.ZERO, Vector2(r * w, r), GOLD_DARK)
		s.disc(Vector2(0, -r * 0.1), Vector2(r * w * 0.9, r * 0.88), GOLD)
		if w > 0.4: s.line(round_shape(Vector2(0, -r * 0.1), Vector2(r * w, r) * 0.6, 12, PI * 0.9, PI * 1.75), GOLD_LIGHT, maxf(1.2, r * 0.15))
		_coins[key] = s.mesh()
	ci.draw_mesh(_coins[key], null, Transform2D(0.0, p))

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
	var along := Vector2.from_angle(slant)
	var across := along.orthogonal()
	var lo := INF
	var hi := -INF
	for p in shape:
		lo = minf(lo, p.dot(across))
		hi = maxf(hi, p.dot(across))
	var all := PackedVector2Array()          # drawn in one go, because some screens have thousands of these
	var v := ceilf(lo / gap) * gap
	while v < hi:
		var a := across * v - along * 2000.0
		for piece in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([a, a + along * 4000.0]), shape):
			if piece.size() > 1: all.append_array([piece[0], piece[-1]])
		v += gap
	if all.size() > 1: ci.draw_multiline(all, color, gap * tone * 0.85, true)

static func shape_of(r: Rect2) -> PackedVector2Array:
	return PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])

static func round_shape(c: Vector2, r: Vector2, points := 28, from := 0.0, to := TAU) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in points: out.append(c + Vector2.from_angle(lerpf(from, to, i / float(points if to - from >= TAU else points - 1))) * r)
	return out

static func outline(ci: CanvasItem, shape: PackedVector2Array, color := INK, width := 2.0) -> void:
	var closed := shape.duplicate()
	closed.append(shape[0])
	ci.draw_polyline(closed, color, width, true)

## A slip of note paper: pale sheet, printed frame, and an engraved shadow where it lies on the page.
static func slip(ci: CanvasItem, r: Rect2, color := INK, paper := PAPER_LIGHT, lift := 5.0) -> void:
	if lift > 0.0: hatch(ci, shape_of(Rect2(r.position + Vector2(lift, lift), r.size)), 0.5, Color(INK, 0.75), 3.0, -0.5)
	ci.draw_rect(r, paper)
	ci.draw_rect(r, color, false, 2.0)
	ci.draw_rect(r.grow(-4.0), Color(color, 0.55), false, 1.0)

## The wave pattern on real money: two or three threads weaving round a ring.
static func rosette(ci: CanvasItem, c: Vector2, r0: float, r1: float, petals: int, color: Color, turn := 0.0, threads := 3, width := 1.0) -> void:
	var mid := (r0 + r1) * 0.5
	var swing := (r1 - r0) * 0.5
	for t in threads:
		var line := PackedVector2Array()
		var n := petals * (10 if r1 < 130.0 else 22)
		for i in n + 1:
			var a := TAU * i / n
			line.append(c + Vector2.from_angle(a + turn) * (mid + swing * sin(a * petals + t * TAU / threads)))
		ci.draw_polyline(line, color, width, true)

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
		ci.draw_polyline(line, color, 1.0, true)

static func tool_icon(ci: CanvasItem, kind: String, c: Vector2, s: float, color: Color) -> void:
	var dark := color.darkened(0.55)
	match kind:
		"subscription":
			ci.draw_rect(Rect2(c + Vector2(-0.42, -0.5) * s, Vector2(0.84, 0.16) * s), color)
			for i in 4:
				var bx := c.x + (-0.3 + i * 0.2) * s
				ci.draw_line(Vector2(bx, c.y - 0.34 * s), Vector2(bx, c.y + 0.5 * s), color, 0.07 * s, true)
		"bill":
			ci.draw_rect(Rect2(c + Vector2(-0.09, -0.52) * s, Vector2(0.18, 0.5) * s), dark)
			ci.draw_rect(Rect2(c + Vector2(-0.44, -0.08) * s, Vector2(0.88, 0.32) * s), color)
			ci.draw_rect(Rect2(c + Vector2(-0.36, 0.34) * s, Vector2(0.72, 0.1) * s), dark)
		"collector":
			ci.draw_circle(c, 0.32 * s, color, true, -1.0, true)
			ci.draw_circle(c + Vector2(0.08, 0.02) * s, 0.15 * s, PAPER, true, -1.0, true)
			ci.draw_circle(c + Vector2(0.11, 0.0) * s, 0.06 * s, INK, true, -1.0, true)
			ci.draw_line(c + Vector2(-0.5, -0.42) * s, c + Vector2(0.5, -0.42) * s, color, 0.07 * s, true)
			ci.draw_line(c + Vector2(0, -0.42) * s, c + Vector2(0, -0.3) * s, color, 0.07 * s, true)
		"paperwork":
			for i in 3:
				var o := Vector2(-0.38 + i * 0.13, -0.5 + i * 0.12) * s
				ci.draw_rect(Rect2(c + o, Vector2(0.5, 0.7) * s), color.darkened(0.45 - i * 0.2))
			for i in 4:
				ci.draw_line(c + Vector2(-0.02, -0.12 + i * 0.13) * s, c + Vector2(0.26, -0.12 + i * 0.13) * s, dark, 0.045 * s, true)
		"loan":
			ci.draw_rect(Rect2(c + Vector2(-0.48, -0.36) * s, Vector2(0.96, 0.72) * s), color, false, 0.08 * s)
			Look.text(ci, head, c + Vector2(0, 0.2 * s), "0%", int(0.58 * s), color, 1)

static func move_icon(ci: CanvasItem, move: String, c: Vector2, s: float, color: Color) -> void:
	match move:
		"dash":
			for i in 3:
				var o := Vector2(-0.36 + i * 0.28, 0) * s
				ci.draw_polyline([c + o + Vector2(-0.12, -0.32) * s, c + o + Vector2(0.14, 0) * s, c + o + Vector2(-0.12, 0.32) * s], color, 0.1 * s, true)
		"insurance":
			ci.draw_colored_polygon(_dome(c + Vector2(0, 0.05) * s, 0.46 * s), color)
			ci.draw_line(c + Vector2(0, 0) * s, c + Vector2(0, 0.42) * s, color, 0.07 * s, true)
			ci.draw_arc(c + Vector2(0.09, 0.42) * s, 0.09 * s, 0, PI, 8, color, 0.07 * s, true)
		"hustle":
			ci.draw_rect(Rect2(c + Vector2(-0.34, -0.36) * s, Vector2(0.68, 0.46) * s), color, false, 0.08 * s)
			ci.draw_line(c + Vector2(-0.48, 0.26) * s, c + Vector2(0.48, 0.26) * s, color, 0.12 * s, true)
		"strike":
			ci.draw_rect(Rect2(c + Vector2(-0.42, -0.48) * s, Vector2(0.84, 0.5) * s), color)
			ci.draw_line(c + Vector2(0, 0) * s, c + Vector2(0, 0.5) * s, color, 0.1 * s, true)
			ci.draw_line(c + Vector2(-0.26, -0.23) * s, c + Vector2(0.26, -0.23) * s, INK, 0.09 * s, true)

## Power-ups reuse the tool and move icons, plus these.
static func power_icon(ci: CanvasItem, icon: String, c: Vector2, s: float, color: Color) -> void:
	var dark := color.darkened(0.55)
	if Defs.TOOLS.has(icon): tool_icon(ci, icon, c, s, color)
	elif Defs.MOVES.has(icon): move_icon(ci, icon, c, s, color)
	else: match icon:
		"door":
			ci.draw_rect(Rect2(c + Vector2(-0.32, -0.48) * s, Vector2(0.64, 0.96) * s), color, false, 0.09 * s)
			ci.draw_rect(Rect2(c + Vector2(-0.2, -0.36) * s, Vector2(0.4, 0.84) * s), dark)
			ci.draw_circle(c + Vector2(0.1, 0.06) * s, 0.06 * s, color, true, -1.0, true)
		"gate":
			for i in 4: ci.draw_line(c + Vector2(-0.33 + i * 0.22, -0.18) * s, c + Vector2(-0.33 + i * 0.22, 0.5) * s, color, 0.08 * s, true)
			ci.draw_rect(Rect2(c + Vector2(-0.46, -0.48) * s, Vector2(0.92, 0.3) * s), color)
		"coin": coin(ci, c, 0.42 * s)
		"clock":
			ci.draw_arc(c, 0.42 * s, 0, TAU, 32, color, 0.09 * s, true)
			ci.draw_line(c, c + Vector2(0, -0.28) * s, color, 0.08 * s, true)
			ci.draw_line(c, c + Vector2(0.2, 0.1) * s, color, 0.08 * s, true)
		"shoe":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.45, -0.3) * s, c + Vector2(-0.12, -0.3) * s, c + Vector2(0.05, -0.02) * s, c + Vector2(0.46, 0.1) * s, c + Vector2(0.46, 0.26) * s, c + Vector2(-0.45, 0.26) * s]), color)
			ci.draw_line(c + Vector2(-0.48, 0.34) * s, c + Vector2(0.48, 0.34) * s, dark.lightened(0.2), 0.1 * s, true)
		"key":
			ci.draw_arc(c + Vector2(-0.24, 0) * s, 0.2 * s, 0, TAU, 20, color, 0.1 * s, true)
			ci.draw_line(c + Vector2(-0.04, 0) * s, c + Vector2(0.48, 0) * s, color, 0.1 * s, true)
			for x in [0.26, 0.42]: ci.draw_line(c + Vector2(x, 0) * s, c + Vector2(x, 0.2) * s, color, 0.09 * s, true)
		"lock":
			ci.draw_arc(c + Vector2(0, -0.1) * s, 0.23 * s, PI, TAU, 16, color, 0.1 * s, true)
			ci.draw_rect(Rect2(c + Vector2(-0.36, -0.08) * s, Vector2(0.72, 0.54) * s), color)
			ci.draw_circle(c + Vector2(0, 0.16) * s, 0.09 * s, PAPER, true, -1.0, true)
		"shield":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.38, -0.42) * s, c + Vector2(0.38, -0.42) * s, c + Vector2(0.38, 0.06) * s, c + Vector2(0, 0.5) * s, c + Vector2(-0.38, 0.06) * s]), color)
		"eye":
			ci.draw_arc(c + Vector2(0, 0.3) * s, 0.52 * s, PI * 1.2, PI * 1.8, 16, color, 0.08 * s, true)
			ci.draw_arc(c + Vector2(0, -0.3) * s, 0.52 * s, PI * 0.2, PI * 0.8, 16, color, 0.08 * s, true)
			ci.draw_circle(c, 0.15 * s, color, true, -1.0, true)
		"reach":
			ci.draw_rect(Rect2(c - Vector2(0.17, 0.17) * s, Vector2(0.34, 0.34) * s), color)
			for i in 4:
				var d := Vector2.from_angle(i * PI * 0.5)
				var n := d.orthogonal()
				ci.draw_colored_polygon(PackedVector2Array([c + d * 0.5 * s, c + (d * 0.27 + n * 0.17) * s, c + (d * 0.27 - n * 0.17) * s]), color)
		"globe":
			ci.draw_arc(c, 0.44 * s, 0, TAU, 32, color, 0.08 * s, true)
			ci.draw_line(c + Vector2(-0.44, 0) * s, c + Vector2(0.44, 0) * s, color, 0.07 * s, true)
			for flip in [-1.0, 1.0]:
				var side := PackedVector2Array()
				for i in 13: side.append(c + Vector2(cos(-PI * 0.5 + PI * i / 12.0) * 0.2 * flip, sin(-PI * 0.5 + PI * i / 12.0) * 0.44) * s)
				ci.draw_polyline(side, color, 0.07 * s, true)
		"bundle":
			for o in [Vector2(-0.24, 0.2), Vector2(0.24, 0.2), Vector2(0, -0.24)]:
				ci.draw_rect(Rect2(c + (o - Vector2(0.19, 0.19)) * s, Vector2(0.38, 0.38) * s), color)

static func _dome(c: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 15: pts.append(c + Vector2.from_angle(PI + PI * i / 14.0) * r)
	return pts
