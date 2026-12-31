class_name TenMen
extends RefCounted
## Ten little men under his coins. Each is a practice run from exactly where he's standing, played on a
## spare thread and played again whenever something happens to him. The red ones make your call right.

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
	for i in 10: _men.append({"end": "", "right": false, "t": 9.0})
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
	# When all ten agree there's nothing to watch, so it rolls away until they don't.
	var asked := _men.all(func(q): return q.end != "")
	_sure = _sure + dt if asked and count() in [0, 10] else 0.0
	open = move_toward(open, 1.0 if asked and _sure < 1.6 and not sim.over else 0.0, dt * 4.0)
	sound.lean = open * (1.0 - absf(count() - 5) / 5.0)

func _play(g: Ghosts, batch: int) -> void:
	for i in 10:
		if batch != _batch: return
		var out := g.play(i)
		_lock.lock()
		if batch == _batch: _found.append([batch, out])
		_lock.unlock()

## Drawn on the till roll, with `at` in the middle of the ground they stand on.
func draw(ci: CanvasItem, at: Vector2, call: String) -> void:
	for i in _men.size(): _man(ci, at + Vector2((i - 4.5) * 24.0, 0), _men[i])
	Look.text(ci, Look.hand, at + Vector2(0, 23), Story.ten(call, count()), 18, Look.INK, 1)

func _man(ci: CanvasItem, at: Vector2, m: Dictionary) -> void:
	var c := Look.COURIER if m.right else Color(Look.INK, 0.42)
	var k := clampf(m.t * 7.0, 0.0, 1.0)
	var pop := 1.0 + 0.35 * maxf(0.0, 1.0 - m.t * 4.0)
	var lift := 0.0
	var turn := 0.0
	match m.end:
		"broke":
			turn = PI * 0.5 * k
			at.x -= 12.0 * k
		"through":
			# up the stairs and gone
			lift = 9.0 * k
			for s in 3: ci.draw_rect(Rect2(at.x - 8 + s * 5, at.y - 3.0 - s * 3.0, 14 - s * 5, 3.0 + s * 3.0), Color(Look.INK, 0.42))
	ci.draw_set_transform(at - Vector2(0, lift + (5.0 * k if m.end == "broke" else 0.0)), turn, Vector2.ONE * pop * (0.92 if m.end == "broke" else 1.0))
	ci.draw_circle(Vector2(0, -20), 4.4, c, true, -1.0, true)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(-4, -15), Vector2(4, -15), Vector2(4.6, -6.5), Vector2(-4.6, -6.5)]), c)
	ci.draw_rect(Rect2(-8, -14.5, 3.2, 6), c)
	ci.draw_line(Vector2(-2.6, -7), Vector2(-3.2, 0), c, 3.2)
	ci.draw_line(Vector2(2.6, -7), Vector2(3.2 if m.end != "through" else 4.6, 0 if m.end != "through" else -3), c, 3.2)
	if m.end == "short": ci.draw_line(Vector2(3.6, -13), Vector2(8.6, -15.5), c, 2.4, true)      # his hand's on the gate
	ci.draw_set_transform(Vector2.ZERO)
