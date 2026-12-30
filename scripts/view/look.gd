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

static func _dome(c: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 15: pts.append(c + Vector2.from_angle(PI + PI * i / 14.0) * r)
	return pts
