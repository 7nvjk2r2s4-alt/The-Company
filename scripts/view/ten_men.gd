class_name TenMen
extends RefCounted
## Ten paper men on a line that leads out of the building: five rooms, the gate, ten coins' worth of paying
## it, and a step up for the ones who get away. Each is a practice run from exactly where he's standing,
## played on a spare thread, and again whenever something happens to him. Each stands where he'd stop, and
## keeps his own luck, so when one shuffles along it's because of what just happened. The red ones don't
## get out. While you build, they stand for the practice runs (practice.gd).

const FALL := 0.055               # between one man and the next
const ROOMS_FROM := -114.0        # along the strip, from its middle
const ROOMS_TO := -10.0
const COINS_FROM := 12.0
const COINS_TO := 76.0
const STEP := 84.0

var open := 0.0                   # how much of their strip has rolled out
var _men: Array[Dictionary] = []
var _batch := 0
var _due := 0.0
var _found: Array = []
var _shown := 0
var _gap := 0.0
var _walked := 0.0                # how far along the line he really is
var _lock := Mutex.new()
var _slowly: Ghosts.Slowly        # only on a web page, which has no spare thread

func start() -> void:
	_men.clear()
	for i in 10: _men.append({"end": "", "out": {}, "right": false, "along": 0.0, "at": Vector2(ROOMS_FROM, 0), "to": Vector2(ROOMS_FROM, 0), "t": 9.0})
	open = 0.0
	_walked = 0.0
	_due = 0.0
	stop()

## Nothing to show, so they go, and their paper rolls up.
func leave() -> void: for m in _men: m.end = ""

func stop() -> void:
	_batch += 1
	_slowly = null
	_shown = 99

## Something happened to him, so ask again.
func stir() -> void: _due = minf(_due, 0.12)

func advance(dt: float, run: RunState, sim: FloorSim, sound: Sound) -> void:
	_due -= dt
	if _slowly and not _slowly.done():
		for out in _slowly.go(3000): _found.append([_batch, out])
	elif _due <= 0.0 and not sim.over:
		_due = INF
		_batch += 1
		_shown = 0
		_lock.lock(); _found.clear(); _lock.unlock()
		if Ghosts.alone(): _slowly = Ghosts.Slowly.new(run.ghosts_from(sim))
		else: WorkerThreadPool.add_task(_play.bind(run.ghosts_from(sim), _batch), false, "ten men")
	_gap -= dt
	_lock.lock()
	var ready: Dictionary = _found[_shown][1] if _shown < _found.size() and _found[_shown][0] == _batch else {}
	_lock.unlock()
	if not ready.is_empty() and _gap <= 0.0:
		var was: float = _men[_shown].along
		if take(_shown, ready):
			sound.man(_men[_shown].along > was, roundi(_men[_shown].along * 10.0))
			_gap = FALL
		_shown += 1
	settle(dt, not sim.over)
	_walked = move_toward(_walked, _along("short" if sim.at_gate() else "broke", sim.x, sim.paid - sim.paid_before, sim.toll - sim.paid_before), dt * 0.5)
	# The band leans in as the nearest of the red ones comes up to the mark he mustn't pass.
	var nearest: float = _men.reduce(func(best, m): return maxf(best, m.along) if m.right else best, 0.0)
	sound.lean = open * clampf(1.0 - (1.0 - nearest) / 0.3, 0.0, 1.0)

## Practice run `i` came out like this. True if it sent him somewhere new.
func take(i: int, out: Dictionary) -> bool:
	var m := _men[i]
	var along := _along(out.end, out.x, out.paid, out.paid + out.short)
	var moved: bool = absf(along - m.along) > 0.1 or m.end != out.end
	if moved: m.t = 0.0
	m.merge({"along": along, "end": out.end, "right": out.right, "out": out}, true)
	_stand()
	return moved

func settle(dt: float, wanted: bool) -> void:
	for m in _men:
		m.t += dt
		m.at = (m.at as Vector2).lerp(m.to, 1.0 - exp(-dt * 9.0))
	open = move_toward(open, 1.0 if wanted and _men.all(func(q): return q.end != "") else 0.0, dt * 4.0)

## 0 at the front door, a half at the gate, 1 when it's full.
static func _along(end: String, x: float, paid: float, wanted: float) -> float:
	if end == "through": return 1.0
	if end == "short": return 0.5 + 0.49 * clampf(paid / maxf(1.0, wanted), 0.0, 1.0)
	return 0.49 * clampf((x - Defs.START_X) / (Defs.ROOM_W * Defs.ROOMS), 0.0, 1.0)

static func _place(along: float) -> float:
	return lerpf(ROOMS_FROM, ROOMS_TO, along * 2.0) if along < 0.5 else lerpf(COINS_FROM, COINS_TO, along * 2.0 - 1.0)

## Finds everyone room to stand. Where they bunch up they stand three deep.
func _stand() -> void:
	var line := _men.filter(func(m): return m.end != "")
	line.sort_custom(func(a, b): return a.along < b.along)
	var last := [-999.0, -999.0, -999.0]
	for m in line:
		var out: bool = m.end == "through"
		var x := STEP + 4.0 if out else _place(m.along)
		var row := 0
		for r in 3: if last[r] < last[row] - 0.1: row = r
		for r in 3:
			if last[r] <= x - (8.5 if out else 10.0):
				row = r
				break
		x = maxf(x, last[row] + (8.5 if out else 10.0))
		last[row] = x
		m.to = Vector2(x, -5.0 * row - (7.0 if out else 0.0))

func _play(g: Ghosts, batch: int) -> void:
	for i in 10:
		if batch != _batch: return
		var out := g.play(i)
		_lock.lock()
		if batch == _batch: _found.append([batch, out])
		_lock.unlock()

## Drawn on a strip of till roll, with `at` in the middle of the line they stand on.
func draw(ci: CanvasItem, at: Vector2) -> void:
	var sheet := Look.Sheet.new()
	sheet.move = Transform2D(0.0, at)
	_ground(sheet)
	var back := _men.duplicate()
	back.sort_custom(func(a, b): return a.at.y < b.at.y)
	for m in back: _man(sheet, at + m.at, m)
	sheet.print_on(ci)
	Look.text(ci, Look.hand, at + Vector2(0, 27), Story.ten(_men.filter(func(m): return m.end != "").map(func(m): return m.out)), 17, Look.INK, 1)

func _ground(sheet: Look.Sheet) -> void:
	var pale := Color(Look.INK, 0.5)
	for i in 6:
		var x := lerpf(ROOMS_FROM, ROOMS_TO, i / 5.0)
		sheet.line(PackedVector2Array([Vector2(x, 1), Vector2(x, 7)]), pale, 1.2)
	sheet.line(PackedVector2Array([Vector2(ROOMS_FROM, 1), Vector2(ROOMS_TO, 1)]), pale, 1.2)
	sheet.line(PackedVector2Array([Vector2(ROOMS_FROM, 1), Vector2(_place(minf(_walked, 0.499)), 1)]), Look.INK, 3.4)
	# the gate
	for x in [-6.0, 0.0, 6.0]: sheet.line(PackedVector2Array([Vector2(x, 7), Vector2(x, -21)]), Look.INK, 2.4)
	sheet.poly(PackedVector2Array([Vector2(-10, -21), Vector2(10, -21), Vector2(0, -29)]), Look.INK)
	sheet.line(PackedVector2Array([Vector2(-10, 7), Vector2(10, 7)]), Look.INK, 2.0)
	for i in 10:
		var c := Vector2(lerpf(COINS_FROM, COINS_TO, (i + 0.5) / 10.0), 4)
		sheet.disc(c, Vector2(3.4, 3.4), Look.INK if _walked > 0.5 + 0.049 * (i + 0.5) else pale, 14)
		sheet.disc(c, Vector2(2.3, 2.3), Look.GOLD if _walked > 0.5 + 0.049 * (i + 0.5) else Look.PAPER_LIGHT, 14)
	# and the way out
	sheet.line(PackedVector2Array([Vector2(STEP - 4, 7), Vector2(STEP - 4, -6), Vector2(118, -6)]), Look.INK, 2.0)

const LEGS := [Vector2(5.4, -10), Vector2(6.6, 0), Vector2(1.7, 0), Vector2(0, -7), Vector2(-1.7, 0), Vector2(-6.6, 0), Vector2(-5.4, -10)]
const ARMS := [Vector2(-5.4, -10), Vector2(-4.9, -15.6), Vector2(-9.6, -11.4), Vector2(-10.6, -14.6), Vector2(-3.0, -21.4), Vector2(3.0, -21.4), Vector2(10.6, -14.6), Vector2(9.6, -11.4), Vector2(4.9, -15.6), Vector2(5.4, -10)]
const CHEER := [Vector2(-5.4, -10), Vector2(-4.9, -16.4), Vector2(-11.6, -25.4), Vector2(-8.4, -27.0), Vector2(-3.0, -21.4), Vector2(3.0, -21.4), Vector2(8.4, -27.0), Vector2(11.6, -25.4), Vector2(4.9, -16.4), Vector2(5.4, -10)]

func _man(sheet: Look.Sheet, at: Vector2, m: Dictionary) -> void:
	if m.end == "": return
	var paper := Look.COURIER if m.right else Look.PAPER_LIGHT
	# Small feet: he rocks and hops until he's where he's going.
	var going := clampf((m.at as Vector2).distance_to(m.to) / 8.0, 0.0, 1.0)
	at.y -= going * 3.5 * absf(sin(m.t * 16.0))
	sheet.move = Transform2D(going * 0.16 * sin(m.t * 16.0), Vector2.ONE * 0.76, 0.0, at)
	var body := PackedVector2Array(CHEER if m.end == "through" else ARMS)
	body.append_array(PackedVector2Array(LEGS))
	for part in [LEGS, CHEER if m.end == "through" else ARMS]: sheet.poly(PackedVector2Array(part), paper)
	sheet.line(body, Look.INK, 1.7)
	sheet.disc(Vector2(0, -25.2), Vector2(6.0, 6.0), Look.INK)
	sheet.disc(Vector2(0, -25.2), Vector2(4.2, 4.2), paper)
