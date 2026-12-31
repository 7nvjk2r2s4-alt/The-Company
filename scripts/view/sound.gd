class_name Sound
extends Node
## Everything you hear. The rule matches the picture: only the subject whistles. Everything else in
## the score is the Company's band, and it gains a player with every room the subject gets through.
##
## The parts of the score run side by side for the whole game and only their levels change, so
## nothing ever starts late or out of step. tools/make_audio.py writes every file.
##
## The view sets `whistle` (0 to 1), `band` (0 to 3), `age`, `tension` (0 to 1) and `scene()`,
## and calls play(), coin(), step(), year() and hush().

const MUSIC := "res://audio/music/"
const PARTS := ["harmonium", "pizzicato", "tuba", "full", "clock", "whistle_young", "whistle_middle", "whistle_old"]
const SILENT := -60.0
## How loud each part is in each scene. `watch` is worked out from the band instead.
const MIX := {
	"title": {"harmonium": -11.0, "whistle_young": -9.0},
	"build": {"harmonium": -17.0, "pizzicato": -13.0},
	"draft": {"harmonium": -21.0},
	"letter": {}, "end": {}, "off": {},
}
## Sounds that have several recordings, so the same one is never heard twice in a row.
const TAKES := {"coin": 6, "step": 6, "pay": 4, "ghost": 4, "tick": 3, "pen": 4, "press_1": 2}
## What to play until a sound exists.
const STAND_IN := {"press_1": "place", "press_2": "place", "press_3": "slam", "press_ready": "windup", "spoiled": "paper",
	"note_slide": "paper", "lamp_click": "click", "lamp_dim": "click", "pen": "tick", "envelope_pin": "place", "letter_open": "paper",
	"ghost": "tick", "year": "tick", "year_pop": "strike_broken", "step": "tick", "till": "pay", "gate_open": "door", "look": "click"}
const CLIMB := [0, 2, 4, 7, 9, 12, 14, 16]          # the coins ring in the same key as the waltz

var whistle := 0.0
var band := 0.0
var age := 22
var tension := 0.0
var muted := false
var volume_music := 1.0: set = _set_music
var volume_effects := 1.0: set = _set_effects

var _files := {}
var _last := {}
var _voices: Array[AudioStreamPlayer] = []
var _next := 0
var _music := AudioStreamPlayer.new()
var _solo := AudioStreamPlayer.new()             # the piano under a letter, and the endings
var _score := AudioStreamSynchronized.new()
var _level: Array[float] = []
var _scene := "title"
var _hush := 0.0
var _duck := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus in ["Music", "Effects"]:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	for i in 28:
		var p := AudioStreamPlayer.new()
		p.bus = "Effects"
		add_child(p)
		_voices.append(p)
	_score.stream_count = PARTS.size()
	for i in PARTS.size():
		_level.append(SILENT)
		var s := _open(MUSIC + PARTS[i])
		if s is AudioStreamOggVorbis: s.loop = true
		if s != null: _score.set_sync_stream(i, s)
		_score.set_sync_stream_volume(i, SILENT)
	for p in [_music, _solo]:
		p.bus = "Music"
		add_child(p)
	_music.stream = _score
	_music.play()

func _process(delta: float) -> void:
	_hush = maxf(0.0, _hush - delta)
	_duck = maxf(0.0, _duck - delta)
	var want := _wanted()
	for i in PARTS.size():
		var to: float = want.get(PARTS[i], SILENT)
		if _hush > 0.0 or _solo.playing and _scene in ["letter", "end"]: to = SILENT
		elif _duck > 0.0: to -= 7.0
		# Parts leave faster than they arrive: a hush is a slammed door, a new player walks in.
		var rate := 30.0 if _hush > 0.0 else (5.0 if to < _level[i] else 2.2)
		_level[i] = linear_to_db(maxf(0.001, lerpf(db_to_linear(_level[i]), db_to_linear(to), minf(1.0, delta * rate))))
		_score.set_sync_stream_volume(i, _level[i])

func _wanted() -> Dictionary:
	if _scene != "watch": return MIX.get(_scene, {})
	var calm := 1.0 - tension
	var out := {"harmonium": -13.0 - 5.0 * tension, "clock": linear_to_db(maxf(0.001, tension * 0.5))}
	var parts := ["pizzicato", "tuba", "full"]
	for i in 3: out[parts[i]] = linear_to_db(maxf(0.001, clampf(band - i + (1.0 if i == 0 else 0.0), 0.0, 1.0) * lerpf(0.12, 0.34, calm)))
	var who := "whistle_young" if age < 40 else ("whistle_middle" if age < 56 else "whistle_old")
	out[who] = linear_to_db(maxf(0.001, whistle * 0.4))
	return out

# --- What the view calls ----------------------------------------------------

## Which mix to use: title, build, watch, draft, letter, end or off.
func scene(name: String) -> void:
	if name == _scene: return
	_scene = name
	if name == "letter": _solo_play("letter")
	elif name != "end" and _solo.playing: _solo.stop()

## The last piece of the run: "held" to the end of a life, or "free" when they walk out.
func ending(free: bool) -> void:
	_scene = "end"
	_solo_play("ending_free" if free else "ending_held")

## Takes the music away for a moment. The loudest thing in the game is this silence.
func hush(seconds: float) -> void: _hush = maxf(_hush, seconds)

func play(sound: String, volume := 0.0, pitch := 1.0) -> void:
	var s := _take(sound)
	if s == null: return
	var p := _voices[_next]
	_next = (_next + 1) % _voices.size()
	p.stream = s
	p.volume_db = volume
	p.pitch_scale = pitch
	p.play()
	if sound in ["slam", "legendary", "epic", "held", "lost"]: _duck = 0.9 if sound == "slam" else 2.4

## A coin leaving them. The pitch climbs while a chain lasts.
func coin(chain: int) -> void:
	play("coin", -7.0 + randf_range(-1.5, 0.5), 0.8 * pow(2.0, CLIMB[mini(chain, CLIMB.size() - 1)] / 12.0))

func step() -> void: play("step", -17.0 + randf_range(-2.0, 1.0), randf_range(0.95, 1.05) * (1.0 - 0.0022 * (age - 22)))

## One more year on the counter at the gate. The nth one is higher and closer to the bell.
func year(n: int) -> void: play("year", -5.0 + minf(n, 10) * 0.3, pow(2.0, CLIMB[mini(maxi(n - 1, 0), CLIMB.size() - 1)] / 12.0))

func toggle_mute() -> void:
	muted = not muted
	AudioServer.set_bus_mute(0, muted)

# --- Inside -----------------------------------------------------------------

func _set_music(v: float) -> void:
	volume_music = v
	_bus("Music", v)

func _set_effects(v: float) -> void:
	volume_effects = v
	_bus("Effects", v)

func _bus(bus: String, v: float) -> void:
	var i := AudioServer.get_bus_index(bus)
	if i >= 0: AudioServer.set_bus_volume_db(i, linear_to_db(maxf(0.0001, v)))

func _solo_play(file: String) -> void:
	var s := _open(MUSIC + file)
	if s == null: return
	_solo.stream = s
	_solo.play()

func _open(path: String) -> AudioStream:
	if not _files.has(path):
		_files[path] = null
		for end in [".ogg", ".wav"]:
			if ResourceLoader.exists(path + end):
				_files[path] = load(path + end)
				break
	return _files[path]

func _take(sound: String) -> AudioStream:
	var name := sound
	if TAKES.has(sound):
		var n := randi_range(1, TAKES[sound])
		if n == _last.get(sound, 0): n = n % TAKES[sound] + 1
		_last[sound] = n
		name = "%s_%d" % [sound, n] if n > 1 else sound
	var s := _open("res://audio/" + name)
	if s == null and name != sound: s = _open("res://audio/" + sound)
	if s == null and STAND_IN.has(sound): s = _open("res://audio/" + STAND_IN[sound])
	return s
