class_name Pace
extends Node
## If this machine can't keep up, quietly ask it for less: softer edges first, then smaller shadows, then
## no beams in the air, then fewer pixels behind the same sharp words. It never says anything about it. Each launch starts one step
## better than the last one ended, in case it was only having a bad day.

const LATE := 1.0 / 44.0          # a frame longer than this is one you can feel
const PATIENCE := 3.0             # seconds of them in a row before anything changes
const STEPS := 5
const WEB_START := 2              # a browser is slower at everything, so it begins here
const WEB_LINES := 1080.0         # and never draws the building finer than this, however sharp the screen

static var clear_air := false      # no beams of light to see
var step := 0
var _slow := 0.0
var _usual := 1.0 / 60.0

func _ready() -> void:
	if OS.has_feature("web"):
		ease_to(WEB_START)
		get_viewport().size_changed.connect(func(): ease_to(step))
	var file := ConfigFile.new()
	if Records.path != "" and file.load("user://settings.cfg") == OK: ease_to(maxi(step, int(file.get_value("screen", "ease", 0)) - 1))

func _process(delta: float) -> void:
	# A window nobody's looking at gets less time from the system, and a hitch is only a hitch.
	if delta > 0.25 or not get_window().has_focus():
		_slow = 0.0
		return
	_usual = lerpf(_usual, delta, 0.05)
	_slow = _slow + delta if _usual > LATE else 0.0
	if _slow < PATIENCE or step >= STEPS: return
	_slow = 0.0
	_usual = 1.0 / 60.0
	ease_to(step + 1)
	_keep()

func ease_to(n: int) -> void:
	step = n
	var port := get_viewport()
	port.msaa_3d = Viewport.MSAA_4X if n < 1 else (Viewport.MSAA_2X if n < 3 else Viewport.MSAA_DISABLED)
	RenderingServer.directional_shadow_atlas_set_size(4096 if n < 2 else 2048, true)
	var fine := minf(1.0, WEB_LINES / get_window().size.y) if OS.has_feature("web") else 1.0
	clear_air = n >= 3
	if is_inside_tree(): get_tree().call_group("haze", "set_visible", not clear_air)
	port.scaling_3d_scale = fine * [1.0, 1.0, 1.0, 1.0, 0.8, 0.66][n]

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
