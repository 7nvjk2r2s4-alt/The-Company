class_name DraftCard
extends Control
## One reel on the power-up screen. It spins past other power-ups and lands on its own.

signal landed(card: DraftCard)
signal ticked

const SPIN := 9                   # power-ups it passes on the way

var id := ""
var owned := 0
var big := true                   # your cards are bigger than theirs
var start_at := 0.0
var time := 0.0
var length := 0.9                 # seconds of spinning; rarer cards spin longer
var done := false
var chosen := false
var faded := false
var _strip: Array[String] = []
var _last := -1
var _glow := 0.0

func _init(what: String, copies: int, pool: Dictionary, at: float, is_big: bool) -> void:
	id = what
	owned = copies
	big = is_big
	start_at = at
	clip_contents = true
	var all := pool.keys()
	for i in SPIN: _strip.append(all[randi() % all.size()])
	_strip.append(id)
	length = [0.8, 0.95, 1.5, 2.3][rarity()] * (1.0 if big else 0.7)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func rarity() -> int: return PowerUps.info(id).rarity
func lands_at() -> float: return start_at + length

func advance(dt: float) -> void:
	time += dt
	_glow = maxf(0.0, _glow - dt * 1.6)
	if not done:
		var at := int(_scroll())
		if at != _last and time > start_at:
			_last = at
			ticked.emit()
		if time >= lands_at():
			done = true
			_glow = 1.0
			landed.emit(self)
	queue_redraw()

func finish() -> void: time = maxf(time, lands_at())

func _scroll() -> float:
	var k := clampf((time - start_at) / length, 0.0, 1.0)
	return SPIN * (1.0 - pow(1.0 - k, 3.0))

func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	var a := 0.3 if faded else 1.0
	draw_rect(r, Color(Look.PANEL, 1.0))
	if not done:
		if time < start_at:
			Look.text(self, Look.head, size * 0.5 + Vector2(0, 14), "?", 46, Look.EDGE, 1)
		else:
			var at := _scroll()
			for i in [int(at), int(at) + 1]:
				if i < _strip.size(): _draw_face(_strip[i], Vector2(0, (i - at) * size.y), 0.75, false)
		draw_rect(r, Look.EDGE, false, 2.0)
		return
	var col := Look.RARITY[rarity()]
	draw_rect(r, Color(col, 0.10 * a))
	_draw_face(id, Vector2.ZERO, a, true)
	if _glow > 0.0: draw_rect(r, Color(col.lightened(0.4), _glow * 0.6))
	draw_rect(r, Color(col, a), false, 6.0 if chosen else (4.0 if is_hot() else 2.0))

func is_hot() -> bool: return big and done and not faded and get_global_rect().has_point(get_global_mouse_position())

func _draw_face(what: String, o: Vector2, a: float, full: bool) -> void:
	var info := PowerUps.info(what)
	var col := Look.RARITY[info.rarity]
	var mid := size.x * 0.5
	draw_rect(Rect2(o, Vector2(size.x, 26 if big else 22)), Color(col, 0.9 * a))
	Look.text(self, Look.head, o + Vector2(mid, 19 if big else 16), PowerUps.RARITY[info.rarity].name, 17 if big else 15, Color(Look.INK, a), 1)
	Look.power_icon(self, info.icon, o + Vector2(mid, 72 if big else 46), 56 if big else 32, Color(col, a))
	Look.text(self, Look.head, o + Vector2(mid, 132 if big else 84), info.name, 24 if big else 19, Color(Look.TEXT, a), 1)
	if not full: return
	draw_multiline_string(Look.body, o + Vector2(16, 160 if big else 105), PowerUps.words(what, owned), HORIZONTAL_ALIGNMENT_CENTER, size.x - 32, 18 if big else 15, 4, Color(Look.TEXT.darkened(0.1), a))
	if owned > 0: Look.text(self, Look.head, o + Vector2(mid, size.y - 12), "You have %d already. They stack." % owned if big else "Copy %d" % (owned + 1), 15, Color(col, a), 1)
