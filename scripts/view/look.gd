class_name Look
extends RefCounted
## Colors, fonts and the tool and move icons, shared by the floor and the panels.

const INK := Color("0b1014")
const PANEL := Color("121d23")
const WALL := Color("17262d")
const WALL_LIT := Color("1f343b")
const EDGE := Color("38545a")
const TEXT := Color("dbe8df")
const MUTED := Color("86a09c")
const GOLD := Color("f2b632")
const GOLD_DARK := Color("a86f12")
const GOLD_LIGHT := Color("ffe08a")
const ALERT := Color("ff6b57")
const PAPER := Color("e9e2cf")

const TOOL_COLOR := {
	"subscription": Color("5ad7e6"), "bill": Color("ff6b57"), "collector": Color("a892ff"),
	"paperwork": Color("e9e2cf"), "loan": Color("63d794"),
}

## Common, Rare, Epic, Legendary
const RARITY: Array[Color] = [Color("9db7b4"), Color("5aa9ff"), Color("c58bff"), Color("ffc53d")]

static var head: Font = preload("res://fonts/BarlowSemiCondensed-SemiBold.ttf")
static var body: Font = preload("res://fonts/BarlowSemiCondensed-Medium.ttf")
static var mono: Font = preload("res://fonts/B612Mono-Bold.ttf")

static func text(ci: CanvasItem, font: Font, pos: Vector2, s: String, size: int, color: Color, align := 0) -> void:
	## align: 0 = pos is the left end, 1 = the middle, 2 = the right end
	var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	ci.draw_string(font, pos - Vector2(w * align * 0.5, 0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

static func coin(ci: CanvasItem, p: Vector2, r: float, turn := 1.0) -> void:
	var w := maxf(0.18, absf(turn))
	ci.draw_set_transform(p, 0.0, Vector2(w, 1.0))
	ci.draw_circle(Vector2.ZERO, r, GOLD_DARK, true, -1.0, true)
	ci.draw_circle(Vector2(0, -r * 0.08), r * 0.84, GOLD, true, -1.0, true)
	ci.draw_circle(Vector2(-r * 0.2, -r * 0.28), r * 0.3, GOLD_LIGHT, true, -1.0, true)
	ci.draw_set_transform(Vector2.ZERO)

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
			ci.draw_circle(c + Vector2(0.08, 0.02) * s, 0.15 * s, INK, true, -1.0, true)
			ci.draw_circle(c + Vector2(0.11, 0.0) * s, 0.06 * s, Color.WHITE, true, -1.0, true)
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
			ci.draw_circle(c + Vector2(0, 0.16) * s, 0.09 * s, INK, true, -1.0, true)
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
