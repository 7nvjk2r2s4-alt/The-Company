class_name TenMen
extends RefCounted
## Ten paper men under his coins, cut from one strip and holding hands. Each is a practice run from
## exactly where he's standing, played on a spare thread and played again whenever something happens to
## him. One who goes broke folds in half. One who gets away is torn off. The red ones make your call right.

const FALL := 0.055               # between one man and the next
const REST := 2.6                 # ask again at least this often, because he keeps walking

var open := 0.0                   # how much of their strip has rolled out
var _men: Array[Dictionary] = []
var _batch := 0
var _due := 0.0
var _found: Array = []
var _shown := 0
var _gap := 0.0
var _sure := 0.0                  # how long they've all agreed
var _lock := Mutex.new()

func start() -> void:
	_men.clear()
	for i in 10: _men.append({"end": "", "out": {}, "right": false, "t": 9.0})
	open = 0.0
	_sure = 0.0
	_due = 0.0
	stop()

func stop() -> void:
	_batch += 1
	_shown = 99

## Something happened to him, so ask again.
func stir() -> void: _due = minf(_due, 0.12)

func count() -> int: return _men.filter(func(m): return m.right).size()

func advance(dt: float, run: RunState, sim: FloorSim, sound: Sound) -> void:
	_due -= dt
	if _due <= 0.0 and not sim.over:
		_due = REST
		_batch += 1
		_shown = 0
		_lock.lock(); _found.clear(); _lock.unlock()
		WorkerThreadPool.add_task(_play.bind(run.ghosts_from(sim), _batch), false, "ten men")
	_gap -= dt
	for m in _men: m.t += dt
	_lock.lock()
	var ready: Dictionary = _found[_shown][1] if _shown < _found.size() and _found[_shown][0] == _batch else {}
	_lock.unlock()
	if not ready.is_empty() and _gap <= 0.0:
		var m := _men[_shown]
		_shown += 1
		if m.end != ready.end:
			var was: String = m.end
			m.end = ready.end
			if was != "": sound.man(m.end != "broke", _men.filter(func(q): return q.end != "broke").size())
			m.t = 0.0
			_gap = FALL
		m.right = ready.right
		m.out = ready
	# When all ten agree there's nothing to watch, so it rolls away until they don't.
	var asked := _men.all(func(q): return q.end != "")
	var middle := _middle() if sim.called == "bait" else 0
	_sure = _sure + dt if asked and count() in [0, 10] and not middle in range(1, 121) else 0.0
	open = move_toward(open, 1.0 if asked and _sure < 1.6 and not sim.over else 0.0, dt * 4.0)
	sound.lean = open * (1.0 - (absf(count() - 5) / 5.0 if sim.called == "hold" else clampf(middle / 60.0, 0.0, 1.0)))

## How far short the fifth best of them falls. 0 for up the stairs.
func _middle() -> int:
	var by: Array = _men.filter(func(m): return m.end != "").map(func(m): return 0 if m.end == "through" else int(m.out.short))
	by.sort()
	@warning_ignore("integer_division")
	return by[by.size() / 2] if not by.is_empty() else 0

func _play(g: Ghosts, batch: int) -> void:
	for i in 10:
		if batch != _batch: return
		var out := g.play(i)
		_lock.lock()
		if batch == _batch: _found.append([batch, out])
		_lock.unlock()

## Drawn on the till roll, with `at` in the middle of the ground they stand on.
func draw(ci: CanvasItem, at: Vector2, call: String) -> void:
	for i in _men.size(): _man(ci, at + Vector2((i - 4.5) * WIDE, 0), _men[i])
	ci.draw_set_transform(Vector2.ZERO)
	Look.text(ci, Look.hand, at + Vector2(0, 24), Story.ten(call, _men.filter(func(m): return m.end != "").map(func(m): return m.out)), 18, Look.INK, 1)

const WIDE := 23.6
const LEGS := [Vector2(5.4, -10), Vector2(6.6, 0), Vector2(1.7, 0), Vector2(0, -7), Vector2(-1.7, 0), Vector2(-6.6, 0), Vector2(-5.4, -10)]
const ARMS := [Vector2(-5.4, -10), Vector2(-4.9, -15.6), Vector2(-11.8, -12.8), Vector2(-11.8, -16.4), Vector2(-3.0, -21.4), Vector2(3.0, -21.4), Vector2(11.8, -16.4), Vector2(11.8, -12.8), Vector2(4.9, -15.6), Vector2(5.4, -10)]

func _man(ci: CanvasItem, at: Vector2, m: Dictionary) -> void:
	if m.end == "": return
	var k := clampf(m.t * 6.0, 0.0, 1.0)
	var paper := Look.COURIER if m.right else Look.PAPER_LIGHT
	if m.end == "through":
		# Gone: the hole he was cut from, and him, going up.
		ci.draw_set_transform(at)
		for path in [LEGS, ARMS.slice(3, 7)]:
			for i in path.size() - 1: ci.draw_dashed_line(path[i], path[i + 1], Color(Look.INK, 0.45), 1.0, 2.5)
		if m.t > 1.2: return
		paper.a = 1.0 - m.t / 1.2
		at -= Vector2(-10.0 * m.t, 26.0 * m.t)
	var line := Color(Look.INK, paper.a)
	ci.draw_set_transform(at)
	ci.draw_colored_polygon(PackedVector2Array(LEGS), paper)
	ci.draw_polyline(PackedVector2Array(LEGS), line, 1.4, true)
	if m.end == "broke": ci.draw_set_transform_matrix(Transform2D(0.0, at) * Transform2D(0.0, Vector2(0, -10)) * Transform2D(2.55 * k * (1.0 + 0.15 * sin(m.t * 14.0) * exp(-m.t * 4.0)), Vector2.ZERO) * Transform2D(0.0, Vector2(0, 10)))
	ci.draw_colored_polygon(PackedVector2Array(ARMS), paper)
	ci.draw_polyline(PackedVector2Array(ARMS.slice(0, 3)), line, 1.4, true)
	ci.draw_polyline(PackedVector2Array(ARMS.slice(3, 7)), line, 1.4, true)
	ci.draw_polyline(PackedVector2Array(ARMS.slice(7)), line, 1.4, true)
	ci.draw_circle(Vector2(0, -25.2), 5.6, line, true, -1.0, true)
	ci.draw_circle(Vector2(0, -25.2), 4.3, paper, true, -1.0, true)
