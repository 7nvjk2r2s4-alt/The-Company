class_name Payslip
extends RefCounted
## What he's been paid for this try, and why. It prints a line at a time before anything else happens, the
## big number under his face counts up with it, and then it stays where it is so you can always read it.
## RunState.payslip() decides every line of it. Nothing here adds anything up that isn't on the paper.

const AT := Vector2(252, 86)
const WIDE := 232.0
const FIRST := 0.45               # seconds before the first line...
const EVERY := 0.30               # ...and between one and the next
const STEP := 21.0
const READS := 4.0                # seconds a long one is left down for before it rolls up
const DOWN_TO := 252.0            # however much there is on it, it stops short of what's in the back corner of the first room

var _run: RunState
var _attempt := 0
var _t := 99.0
var _lines: Array = []            # {text, n, small}: what's on it, top to bottom. n is null on a line that's only words
var _out := 0                     # how many have printed
var _up := 0.0                    # 1 = a long one has rolled up to what it comes to, because there's something of yours behind it
var _read := 0.0                  # seconds it has been there to read since it finished, or since you last pointed at it
var _prices := false              # this is the one that tells you about the prices

## A new try: print him a new one. Coming back to the same try leaves it as it was.
func start(run: RunState) -> void:
	_lines = _written(run)
	if _run == run and _attempt == run.attempt: return
	_prices = run.attempt > 1 and not run.staged and not Records.told.has("prices")
	if _prices: Records.told.append("prices")
	_run = run
	_attempt = run.attempt
	_t = 0.0
	_out = 0

func done() -> bool: return _out > _lines.size()
func finish() -> void:
	if not done(): _t = maxf(_t, FIRST + EVERY * _lines.size())

## `behind` is whether there's a trap in the back corner of the first room, or one in your hand that could go there.
func advance(dt: float, sound: Sound, behind := false, mouse := Vector2.ZERO) -> void:
	_t += dt
	_read = _read + dt if done() and not Rect2(AT, Vector2(WIDE, lerpf(DOWN_TO - AT.y, 60.0, _up))).has_point(mouse) else 0.0
	_up = move_toward(_up, float(behind and _lines.size() > 4 and _read > READS), dt * 4.0)
	while _out <= _lines.size() and _t >= FIRST + EVERY * _out:
		_out += 1
		if done(): sound.play("ticket", -7.0)
		else: sound.play("tick", -7.0, 1.0 if _lines[_out - 1].n == null or _lines[_out - 1].n >= 0 else 0.7)

## What the lines that have printed come to.
func so_far() -> int:
	if done(): return _run.coins() if _run else 0
	var sum := 0
	for i in _out: if _lines[i].n != null: sum += _lines[i].n
	return maxi(0, sum)

static func _written(run: RunState) -> Array:
	var out := []
	for line in run.payslip():
		out.append({"text": line.text, "n": line.n, "small": _why(run, line) if line.id == "pay" else ""})
	if run.wealth_now() < run.wealth: out.append({"text": Story.UI.slip_taxed, "n": null, "small": ""})
	return out

## Where his pay came from: the raise, called out, or that he hasn't had one.
static func _why(run: RunState, pay: Dictionary) -> String:
	if run.attempt == 1: return Story.UI.slip_first
	return Story.UI.slip_up % (pay.n - pay.up) if pay.up > 0 else Story.UI.slip_frozen

func draw(ci: CanvasItem) -> void:
	if _run == null or _t < FIRST * 0.3: return
	var close := _lines.size() > 4           # a long one closes up, so it never reaches down over the rooms
	var step := minf(STEP - 2.0, (DOWN_TO - AT.y - 61.0) / _lines.size()) if close else STEP
	var most := int(clampf(step - 1.0, 12.0, 16.0))
	step *= 1.0 - smoothstep(0.0, 1.0, _up)
	var tall := [30.0]                       # where each line ends, so the paper only comes out as far as it's printed
	for line in _lines: tall.append(tall[-1] + step + (17.0 if line.small != "" and not close else 0.0))
	tall.append(tall[-1] + 31.0 + (20.0 * (1.0 - _up) if _prices else 0.0))
	var at := clampf((_t - FIRST) / EVERY, 0.0, tall.size() - 1.0)
	var high := lerpf(tall[int(at)], tall[mini(int(at) + 1, tall.size() - 1)], minf(1.0, fmod(at, 1.0) * 3.0)) + 4.0
	if _t < FIRST: high = 34.0 * smoothstep(FIRST * 0.3, FIRST, _t)
	var r := Rect2(AT, Vector2(WIDE, high))
	Look.hatch(ci, Look.shape_of(Rect2(r.position + Vector2(4, 5), r.size)), 0.5, Color(Look.INK, 0.7), 3.0, -0.5)
	var paper := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y)])
	var teeth := int(WIDE / 9.0)
	for i in teeth + 1: paper.append(Vector2(r.end.x - WIDE * i / teeth, r.end.y + (5.0 if i % 2 else 0.0)))
	Look.fill(ci, paper, Color("fffaf0"))
	Look.outline(ci, paper, Look.INK, 1.3)
	if high < 28.0: return
	var x := r.position.x + 12.0
	var right := r.end.x - 12.0
	Look.text(ci, Look.head, Vector2(x, r.position.y + 20), Story.UI.slip, 15, Look.INK)
	Look.text(ci, Look.hand, Vector2(right, r.position.y + 20), Story.UI.slip_try % _attempt, 15, Look.INK, 2)
	ci.draw_line(Vector2(x, r.position.y + 26), Vector2(right, r.position.y + 26), Color(Look.INK, 0.6), 1.0)
	for i in mini(_out, _lines.size()) if _up < 0.25 else 0:
		var line: Dictionary = _lines[i]
		var y: float = r.position.y + tall[i] + (15.0 if most > 15 else 13.0)
		var down: bool = line.n == null or line.n < 0
		var ink := Look.OXBLOOD if down else Look.INK
		var size := most
		var n := "" if line.n == null else (str(line.n) if i == 0 else "%+d" % line.n)
		var room := right - x - Look.wide(Look.number, n, 17) - 8.0
		var font := Look.hand if line.n == null else Look.body
		while Look.wide(font, line.text, size) > room and size > 12: size -= 1
		Look.text(ci, font, Vector2(x, y), line.text, size, ink)
		Look.text(ci, Look.number, Vector2(right, y), n, most + 1, ink, 2)
		var beside := Vector2(Look.wide(font, line.text, size) + 8.0, 0) if close else Vector2(0, 16)
		size = 14
		while Look.wide(Look.hand, line.small, size) + beside.x > room and size > 11: size -= 1
		if line.small != "": Look.text(ci, Look.hand, Vector2(x, y) + beside, line.small, size, Look.OXBLOOD if line.small == Story.UI.slip_frozen else Look.COURIER.darkened(0.15))
	if not done(): return
	var y: float = r.position.y + tall[-2] + 24.0
	ci.draw_line(Vector2(x, y - 20), Vector2(right, y - 20), Look.INK, 1.5)
	var sum := str(_run.coins())
	Look.text(ci, Look.head, Vector2(x, y), Story.UI.slip_total, 15, Look.INK)
	Look.text(ci, Look.number, Vector2(right, y + 1), sum, 21, Look.INK, 2)
	Look.coin(ci, Vector2(right - Look.wide(Look.number, sum, 21) - 12, y - 6), 7)
	if not _prices or _up > 0.25: return
	var fit := 14
	while Look.wide(Look.hand, Story.UI.slip_prices, fit) > right - x: fit -= 1
	Look.text(ci, Look.hand, Vector2(x, y + 21), Story.UI.slip_prices, fit, Look.INK)
