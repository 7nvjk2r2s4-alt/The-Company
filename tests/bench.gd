extends Node
## How fast is the game on this machine? Open tests/bench.tscn, press F6 (Cmd+R on a Mac) and leave it alone
## for half a minute. It plays by itself with no sound, writes res://bench.txt and quits.
## Nothing here reads or writes the player's run, records or settings.

const REPORT := "res://bench.txt"
const WARM_UP := 1.0              # seconds of each part that don't count, while shaders are being built
const LONGEST := 60.0             # whatever happens, it's gone after this
const ENOUGH := 30                # fewer frames than this and another program having a busy second would change the answer
const LAYOUT := [["loan", 0, 0], ["bill", 4, 0], ["paperwork", 4, 1], ["collector", 1, 0], ["subscription", 8, 0], ["bill", 5, 0],
	["paperwork", 7, 1], ["subscription", 3, 1], ["collector", 3, 2], ["bill", 1, 1], ["loan", 6, 0], ["subscription", 2, 0]]
const YOURS := ["branch", "bundle", "sticky", "red_tape", "sunk", "toll", "cover", "loyalty"]
const HIS := ["glasses", "raise", "strike", "insurance", "hustle", "limit", "cards"]

var _game: Node
var _lines: Array[String] = []
var _times: Array[float] = []     # milliseconds a frame, for the part being measured
var _calls := 0
var _gpu := 0.0
var _cpu := 0.0                  # milliseconds spent telling the graphics card what to draw
var _part_t := 0.0
var _hitch := 0.0
var _last := 0
var _began := 0

func _ready() -> void:
	Records.path = ""                # "" is "don't touch the disk" everywhere, settings included
	Records.clear()
	AudioServer.set_bus_mute(0, true)
	_began = Time.get_ticks_usec()
	_game = load("res://scenes/main.tscn").instantiate()
	add_child(_game)
	_game.pace.set_process(false)    # it would ease the picture while we're timing it
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	await _play()
	_write()
	get_tree().quit()

func _play() -> void:
	await get_tree().create_timer(0.5).timeout
	_busy_floor()
	await _measure("Build screen", 6.0)
	_game.press_play()
	_game.sim.coins = 900             # so he lasts
	await _measure("Watching, floor 4", 12.0)
	# The same still picture with one thing off at a time, to see what costs what.
	_game.paused = true
	var port := get_viewport()
	await _measure("Held still, as it ships", 1.4, 0.4)
	port.msaa_3d = Viewport.MSAA_DISABLED
	await _measure("  no edge smoothing", 1.4, 0.4)
	port.msaa_3d = Viewport.MSAA_4X
	_game.view.sun.set_process(false)
	await _measure("  nothing moving in the sun", 1.4, 0.4)
	_game.view.sun.set_process(true)
	port.scaling_3d_scale = 0.66
	await _measure("  a third fewer pixels each way", 1.4, 0.4)

func _busy_floor() -> void:
	_game.new_run()
	var run: RunState = _game.run
	run.rng.seed = 4
	_game._rng.seed = 4
	run.floor_no = 2
	run._climb()
	run.attempt = 12
	run.years = 26
	run.money = 100000
	for id in YOURS: run.take(id)
	for id in HIS: run.take(id)
	_game._open_floor()
	for t in LAYOUT: run.buy(t[0], Vector2i(t[1], t[2]))
	run.money = 160
	run.in_gate = 40
	_game.panels.portrait.jump(run.age())
	_game._to_build()
	_game.panels.gen.rest()

func _process(_dt: float) -> void:
	var now := Time.get_ticks_usec()
	var ms := (now - _last) / 1000.0
	_last = now
	_part_t += ms / 1000.0
	if now - _began > LONGEST * 1e6:
		_lines.append("Stopped early: it took longer than %d seconds." % int(LONGEST))
		_write()
		get_tree().quit()
	_times.append(ms)
	_calls = maxi(_calls, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	_gpu += RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
	_cpu += RenderingServer.viewport_get_measured_render_time_cpu(get_viewport().get_viewport_rid()) + RenderingServer.get_frame_setup_time_cpu()

func _measure(part: String, seconds: float, warm_up := WARM_UP) -> void:
	_start()
	while _part_t < warm_up: await get_tree().process_frame
	_hitch = _times.max()
	_start()
	while _part_t < seconds - warm_up: await get_tree().process_frame
	_times.sort()
	var mean: float = _times.reduce(func(a, b): return a + b, 0.0) / _times.size()
	var late := _times.filter(func(t): return t > 1000.0 / 60.0 + 0.5).size()
	_lines.append("%-32s %6.1f ms  %5.0f fps   95%% under %6.1f   worst %6.1f   late %3d of %-5d  gpu %5.1f   asking it %5.1f   draw calls %4d   settling in %6.1f%s" % [
		part, mean, 1000.0 / mean, _times[int(_times.size() * 0.95)], _times[-1], late, _times.size(), _gpu / _times.size(), _cpu / _times.size(), _calls, _hitch, "   TOO FEW FRAMES TO GO BY" if _times.size() < ENOUGH else ""])

func _start() -> void:
	_times.clear()
	_calls = 0
	_gpu = 0.0
	_cpu = 0.0
	_part_t = 0.0

func _write() -> void:
	var win := get_window()
	var head := [
		"The Company, on this machine. %s" % Time.get_datetime_string_from_system(true, true),
		"%s, %s, %s" % [OS.get_name(), OS.get_version(), OS.get_processor_name()],
		"%s (%s), %s %s" % [RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_vendor(), RenderingServer.get_current_rendering_driver_name(), RenderingServer.get_video_adapter_api_version()],
		"Godot %s. Window %d x %d, screen %d x %d at %.1fx and %d Hz. %s. Vsync %s." % [
			Engine.get_version_info().string, win.size.x, win.size.y, DisplayServer.screen_get_size().x, DisplayServer.screen_get_size().y,
			DisplayServer.screen_get_scale(), maxi(0, roundi(DisplayServer.screen_get_refresh_rate())),
			"Inside the editor's Game tab" if Engine.is_embedded_in_editor() else "Its own window",
			"off" if DisplayServer.window_get_vsync_mode() == DisplayServer.VSYNC_DISABLED else "still ON, so these stop at the screen's own rate"],
		"\"Late\" is a frame that missed 60 a second. \"gpu\" is 0 where the driver won't say, and \"asking it\" is the time spent telling it what to draw. \"Settling in\" is the worst frame of the first second.",
		""]
	var words := "\n".join(PackedStringArray(head + _lines)) + "\n"
	print(words)
	var file := FileAccess.open(REPORT, FileAccess.WRITE)
	if file: file.store_string(words)
	else: push_error("Couldn't write %s" % REPORT)
