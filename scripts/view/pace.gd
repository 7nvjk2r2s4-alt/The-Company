class_name Pace
extends Node
## If this machine can't keep up, quietly ask it for less, and get there while the title's still up: fewer pixels behind
## the same sharp words and paper, then no smoothing and no beams in the air, then fewer pixels again, then no fine lines. It never says
## anything about it. Each launch starts one step better than the last one ended, in case it was only having a bad day.

const LATE := 1.0 / 44.0          # a frame longer than this is one you can feel
const AWFUL := 1.0 / 25.0         # and at this, take two steps
const LOOK := 0.5                 # seconds it watches before it makes up its mind
const SETTLE := 0.4               # and how long it gives a change to sink in
const UNPACK := 1.0               # and how long when the building's only just come up, and everything's being unpacked
## How many lines tall the building is drawn, however sharp the screen, and how smooth its edges are. What's printed on
## top of it is always as sharp as the screen.
const STEPS := [[1600, Viewport.MSAA_4X], [1300, Viewport.MSAA_2X], [1000, Viewport.MSAA_2X], [900, Viewport.MSAA_DISABLED], [720, Viewport.MSAA_DISABLED], [720, Viewport.MSAA_DISABLED]]
const CLEAR := 3                  # no beams of light from this step on
const PLAIN := 5                  # and no fine line drawn round everything from this one. Any fewer pixels than that and his face goes
const WEB_START := 2              # a browser is slower at everything, so it begins here

static var clear_air := false      # no beams of light to see
static var plain := false          # and no fine lines
var step := 0
var _times: Array[float] = []
var _watched := -UNPACK
var _last := 0
var _slow := 0                    # how many looks in a row have been bad

func _ready() -> void:
	get_viewport().size_changed.connect(func(): ease_to(step))
	var file := ConfigFile.new()
	var was := 0
	if Records.path != "" and file.load("user://settings.cfg") == OK: was = int(file.get_value("screen", "ease", 0)) - 1
	ease_to(clampi(was, WEB_START if OS.has_feature("web") else 0, STEPS.size() - 1))

func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()          # the engine never owns up to a frame longer than an eighth of a second
	var delta := (now - _last) / 1000000.0
	_last = now
	# A window nobody's looking at gets less time from the system, and a page with no building behind it isn't slow because of the building.
	if delta > 1.0 or not get_window().has_focus() or get_viewport().disable_3d:
		_rest()
		if get_viewport().disable_3d: _watched = -UNPACK
		return
	_watched += delta
	if _watched < 0.0: return
	_times.append(delta)
	if _watched < LOOK or _times.size() < 4: return
	_times.sort()
	_times.pop_back()             # a hitch is only a hitch
	var usual: float = _times.reduce(func(a, b): return a + b) / _times.size()
	_slow = _slow + 1 if usual > LATE else 0
	_watched = 0.0
	_times.clear()
	if _slow < 2 and usual < AWFUL or _slow < 1 or step >= STEPS.size() - 1: return
	ease_to(mini(step + (2 if usual > AWFUL else 1), STEPS.size() - 1))
	_keep()
	_rest()

func _rest() -> void:
	_slow = 0
	_watched = -SETTLE
	_times.clear()

func ease_to(n: int) -> void:
	step = n
	var port := get_viewport()
	port.msaa_3d = STEPS[n][1]
	port.scaling_3d_scale = minf(1.0, STEPS[n][0] / float(maxi(1, get_window().size.y)))
	clear_air = n >= CLEAR
	plain = n >= PLAIN
	if is_inside_tree():
		get_tree().call_group("haze", "set_visible", not clear_air)
		get_tree().call_group("fine lines", "set_visible", not plain)

## For a beam of light: this machine may have to do without it.
static func haze(n: Node3D) -> void:
	n.add_to_group("haze")
	n.visible = not clear_air

func _keep() -> void:
	if Records.path == "": return
	var file := ConfigFile.new()
	file.load("user://settings.cfg")
	file.set_value("screen", "ease", step)
	file.save("user://settings.cfg")
