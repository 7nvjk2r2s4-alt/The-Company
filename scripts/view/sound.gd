class_name Sound
extends Node
## Everything you hear. The rule matches the picture: only he whistles. Everything else in
## the score is the Company's band, and it gains a player with every room he gets through.
##
## The parts of the score run side by side for the whole game and only their levels change, so
## nothing ever starts late or out of step. tools/make_audio.py writes every file.
##
## The view sets `whistle` (0 to 1), `band` (0 to 3), `age`, `tension` (0 to 1), `floor_no`, `dept` and `scene()`,
## `lean` (0 to 1: how close the first of the ten little men is to the line you don't want crossed) and `scratching`, and calls play(), coin(),
## earned(), step(), tock(), year(), man(), scratch(), thing(), ahead(), deciding() and hush().

const MUSIC := "res://audio/music/"
const SILENT := -60.0
## Every part of the score, and how loud it is when it's fully in. The files are written hot, so
## these are the mix. Measured, they land between -26 and -31 LUFS each.
const PARTS := {"harmonium": -17.0, "pizzicato": -9.5, "press": -11.5, "winds": -19.0, "full": -11.5, "clock": -12.0,
	"whistle_young": -19.0, "whistle_middle": -18.5, "whistle_old": -15.0,
	"archive": -12.5, "servers": -13.0, "showroom": -10.5, "suite": -10.5}
## Somebody from the department sits in with the band while he's on their floor. The Office sends nobody.
const DESKS := ["", "archive", "servers", "showroom", "suite"]
## What plays outside an attempt, from 0 to 1. During one, the band and the whistle decide.
const MIX := {
	"title": {"harmonium": 1.0, "whistle_young": 0.9},
	"draft": {"harmonium": 0.35, "clock": 0.4},
	"letter": {}, "end": {}, "off": {},
}
## The band takes turns, so an hour in the building isn't an hour of the same six people. Each attempt
## the next line-up sits down. The desk from his department plays with whoever it is.
const TURNS := [{"harmonium": 1.0, "pizzicato": 1.0}, {"pizzicato": 1.0, "winds": 0.7}, {"harmonium": 1.0, "press": 0.45}, {"pizzicato": 0.8, "press": 0.6, "harmonium": 0.35}]
const SETTLE := 7.0               # a new floor is just its own room and its own player for this long
## The air on each floor, under everything.
const AIR := [-20.0, -17.0, -16.0, -22.0, -7.0]
## Sounds that have several recordings, so the same one is never heard twice in a row.
const TAKES := {"coin": 6, "step": 6, "pay": 4, "ghost": 4, "tick": 3, "pen": 4, "badge": 2, "press_1": 2,
	"zap": 3, "look": 3, "door": 2, "paper": 2, "pocket": 2, "tray": 4, "sign": 2, "nearer": 3, "further": 3,
	"chair": 3, "ladder": 2, "spring_box": 2, "heads": 2, "page": 2, "tongs": 3,
	"tube": 4, "ticket": 3, "channel": 3, "nag": 4, "box_wrap": 5, "box_cutout": 3, "box_knit": 3, "box_invoice": 3, "vault": 5, "pencil": 4, "pencil_tick": 3, "mark": 2}
## Some things can happen many times a second. They're only heard this often.
const GAP := {"chair": 0.22, "ladder": 0.9, "reels": 1.2, "reels_stop": 0.3, "spring_box": 0.4, "heads": 0.7, "tongs": 0.12, "nag": 0.7, "channel": 0.25, "phone": 0.8,
	"vault": 0.05, "parcel_works": 0.8, "sofa": 1.0, "box_wrap": 0.06, "box_cutout": 0.35, "box_knit": 0.6, "box_invoice": 0.14}
## Sounds with a chord of their own. The band stops for them, or the two would fight.
const STOPS := {"legendary": 9.0, "his_best": 4.4, "held": 2.4, "epic": 2.4, "scratch_card": 0.8, "scratch_match": 2.5, "final_slam": 1.3, "merger": 3.2, "box_heater": 2.2}
## And things worth hearing over it: the band drops back while they happen. Mostly him.
const OVER := {"slam": 0.9, "final_windup": 0.9, "look": 1.1, "mark": 0.5, "chat": 3.4, "sofa": 1.5, "snack": 1.8, "pocket": 1.2, "nap": 3.3, "knack": 0.6,
	"gift": 1.1, "year": 0.6, "shatter": 0.5, "closing_soon": 1.6, "cooling": 1.0, "bea": 1.5,
	"parcel_open": 1.0, "parcel_short": 1.0, "box_hat": 1.2, "box_cream": 2.0, "box_phones": 2.6, "box_pig_smash": 0.9}
## Two things sound different on one floor: nobody talks in the Reading Room, and the Help Desk is shut.
const HERE := {"table": {1: "shh"}, "hatch": {2: "shut"}}
## The drum roll, when one of them has a foot on the line.
const ROLL := -9.0
## The one chord that hangs in the air while he stands over a parcel.
const HOLD := -7.0
## The waltz one beat at a time, for the gate to play. Semitones above C; 100 more means the note
## is being held over, and 99 is a rest.
const TUNE := [
	0, 0, 0, 9, 109, 7, 5, 105, 4, 2, 102, 102, 2, 2, 2, 10, 110, 9, 7, 107, 5, 4, 104, 99,
	0, 0, 0, 12, 112, 9, 10, 110, 14, 13, 113, 10, 9, 109, 12, 10, 7, 4, 5, 105, 105, 99, 99, 99,
	9, 109, 109, 5, 105, 2, 7, 107, 107, 10, 110, 7, 4, 5, 7, 10, 110, 110, 9, 109, 109, 7, 107, 4,
	2, 2, 2, 9, 109, 7, 5, 105, 2, 1, 101, 5, 0, 100, 5, 9, 109, 7, 10, 7, 4, 7, 107, 99,
	2, 102, 102, 5, 105, 2, 7, 107, 107, 10, 110, 7, 9, 9, 9, 9, 109, 7, 5, 105, 105, 5, 105, 99,
	2, 102, 102, 7, 107, 5, 3, 103, 103, 7, 107, 3, 0, 0, 0, 9, 109, 5, 10, 110, 110, 10, 110, 99,
	12, 112, 112, 9, 109, 6, 10, 110, 110, 7, 107, 2, 6, 106, 106, 10, 110, 6, 5, 105, 105, 2, 102, 5,
	7, 7, 7, 10, 110, 7, 5, 105, 10, 14, 114, 114, 10, 110, 7, 4, 5, 7, 10, 110, 7, 4, 104, 99]
const BEAT := 0.07                 # the quickest it goes, so it's always a tune
const CLIMB := [0, 2, 4, 7, 9, 12, 14, 16]          # the coins ring in the same key as the waltz

var whistle := 0.0
var band := 0.0
var age := 22
var tension := 0.0
var lean := 0.0
var rush := 1.0                   # how fast the attempt is playing. Four times as many coins needn't be louder
var scratching := false           # everything holds its breath
var floor_no := 0                 # a year goes faster upstairs, and so does the waltz
var dept := -1                    # whose room you can hear: 0 to 4, or -1 for the floor's usual one
var muted := false
var away := false: set = _set_away               # nobody's listening
var volume_music := 1.0: set = _set_music
var volume_effects := 1.0: set = _set_effects

var _files := {}
var _last := {}
var _voices: Array[AudioStreamPlayer] = []
var _next := 0
var _music := AudioStreamPlayer.new()
var _solo := AudioStreamPlayer.new()             # the piano under a letter, and the endings
var _air := AudioStreamPlayer.new()
var _roll := AudioStreamPlayer.new()
var _rolling := 0.0
var _hold := AudioStreamPlayer.new()
var _holding := 0.0
var _deciding := false            # time has stopped, and all you can hear is somebody making up his mind
var _heard := {}
var _air_floor := -1
var _air_level := 0.0
var _score := AudioStreamSynchronized.new()
var _level: Array[float] = []
var _scene := "title"
var _hush := 0.0
var _breath := 0.0
var _feet: Array[Dictionary] = []
var _found: Array[Dictionary] = []               # coins on their way to his stack
var _doors: Array[Dictionary] = []               # what he can hear through them, and when
var _turn := -1
var _settle := 0.0
var _met := 0                     # the last floor he was heard on
var _duck := 0.0
var _coins_in := 0
var _paying := 0.0
var _rain := 0.0                  # coins in the air. Ten at once aren't ten times as loud
var _beat := 0
var _since := 1.0
var dark := false                 # the fuse has gone
var _plugged := false             # he's got his headphones on
var _wool := 0.0                  # how far the rest of the building has gone away

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus in ["Music", "Effects"]:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	if AudioServer.get_bus_effect_count(0) == 0:
		var limit := AudioEffectHardLimiter.new()          # a slam on top of the whole band can't crackle
		limit.ceiling_db = -0.6
		AudioServer.add_bus_effect(0, limit)
	for i in 28:
		var p := AudioStreamPlayer.new()
		p.bus = "Effects"
		add_child(p)
		_voices.append(p)
	_score.stream_count = PARTS.size()
	for i in PARTS.size():
		_level.append(0.0)
		var s := _open(MUSIC + PARTS.keys()[i])
		if s is AudioStreamOggVorbis: s.loop = true
		if s != null: _score.set_sync_stream(i, s)
		_score.set_sync_stream_volume(i, SILENT)
	for p in [_music, _solo, _roll, _hold]:
		p.bus = "Music"
		add_child(p)
	_air.bus = "Effects"
	add_child(_air)
	_music.stream = _score
	_music.play()
	_roll.stream = _open(MUSIC + "roll")
	if _roll.stream is AudioStreamOggVorbis: _roll.stream.loop = true
	_hold.stream = _open(MUSIC + "parcel_hold")
	if _hold.stream is AudioStreamOggVorbis: _hold.stream.loop = true

func _process(delta: float) -> void:
	_hush = maxf(0.0, _hush - delta)
	_duck = maxf(0.0, _duck - delta)
	_paying = maxf(0.0, _paying - delta)
	_since += delta
	_rain = maxf(0.0, _rain - delta * 14.0)
	_settle = maxf(0.0, _settle - delta)
	_breath = maxf(0.0, _breath - delta)
	rush = move_toward(rush, 1.0, delta * 6.0)                       # the view sets it every frame he's walking
	_music.pitch_scale = lerpf(_music.pitch_scale, _pace(), minf(1.0, delta * 1.5))
	_breathe(delta)
	_drum(delta)
	_reed(delta)
	_ears(delta)
	for f in _feet: f.t -= delta
	while _feet.size() > 0 and _feet[0].t <= 0.0:
		_put("nearer" if _feet.pop_front().up else "further", -5.0 + randf_range(-2.0, 0.5), randf_range(0.94, 1.06))
	for f in _found: f.t -= delta * maxf(1.0, rush * 0.5)
	while _found.size() > 0 and _found[0].t <= 0.0: _put("tick", -10.0, 1.3 + 0.07 * _found.pop_front().n)
	for d in _doors:
		d.t -= delta
		if d.t <= 0.0 and _scene == "watch" and not _still(): _put(d.name, -9.0, 0.94)
	_doors = _doors.filter(func(d): return d.t > 0.0)
	if _solo.playing and not _scene in ["letter", "end"]:          # whoever was playing takes their hands off slowly
		_solo.volume_db -= 32.0 * delta
		if _solo.volume_db < -48.0: _solo.stop()
	var want := _wanted()
	var i := 0
	for part in PARTS:
		var to: float = want.get(part, 0.0)
		if _still() or _solo.playing and _scene in ["letter", "end"]: to = 0.0
		elif _duck > 0.0: to *= 0.45
		# Parts leave faster than they arrive: a hush is a slammed door, a new player walks in.
		var rate := 30.0 if _still() else (9.0 if to < _level[i] else 2.2)
		_level[i] = lerpf(_level[i], to, minf(1.0, delta * rate))
		_score.set_sync_stream_volume(i, PARTS[part] + linear_to_db(maxf(0.001, _level[i])))
		i += 1

## The room tone fades out, changes floor while nobody can hear it, and fades back.
func _breathe(delta: float) -> void:
	var to := 0.0 if _still() or dark else float({"build": 1.0, "watch": 1.0, "draft": 0.3}.get(_scene, 0.0))
	var here := _here()
	if _air_floor != here:
		if _air_level < 0.02:
			var s := _open(MUSIC + "room_%d" % (here + 1))
			if s is AudioStreamOggVorbis: s.loop = true
			_air.stream = s
			if s != null: _air.play()
			_air_floor = here
		to = 0.0
	_air_level = lerpf(_air_level, to, minf(1.0, delta * (30.0 if _still() or dark else 2.0)))
	_air.volume_db = AIR[clampi(_air_floor, 0, AIR.size() - 1)] + linear_to_db(maxf(0.001, _air_level))

## Up quickly, and off with a knock: the moment they've all backed off there's nothing left to roll for.
func _drum(delta: float) -> void:
	var to := pow(lean, 3.0) if _scene == "watch" and _hush <= 0.0 and _paying <= 0.0 and not scratching and not _deciding else 0.0
	if _rolling > 0.3 and lean < 0.05 and not scratching and not _deciding:
		if _hush <= 0.0 and _scene == "watch": _put("settled", -5.0, 1.0)
		_rolling = 0.0
	_rolling = lerpf(_rolling, to, minf(1.0, delta * (3.0 if to > _rolling else 6.0)))
	if _rolling > 0.02 and not _roll.playing: _roll.play()
	elif _rolling <= 0.01 and _roll.playing: _roll.stop()
	_roll.volume_db = ROLL + linear_to_db(maxf(0.001, _rolling))

## It leans in while he thinks, and it's gone the moment he knows: the box gives the chord its answer.
func _reed(delta: float) -> void:
	if not _scene == "watch": _deciding = false
	_holding = move_toward(_holding, 1.0 if _deciding and _hush <= 0.0 else 0.0, delta * (2.4 if _deciding else 9.0))
	if _holding > 0.0 and not _hold.playing: _hold.play()
	elif _holding <= 0.0 and _hold.playing: _hold.stop()
	_hold.pitch_scale = _pace()
	_hold.volume_db = HOLD + linear_to_db(maxf(0.001, _holding))

func _still() -> bool: return _hush > 0.0 or scratching or _deciding

## Every floor up plays 3.5% faster. The coins and the bells follow, so they stay in key.
func _pace() -> float: return 1.0 + 0.035 * floor_no if _scene in ["build", "watch", "draft"] else 1.0

func _here() -> int: return dept if dept >= 0 else floor_no

func _wanted() -> Dictionary:
	var desk: String = DESKS[clampi(_here(), 0, DESKS.size() - 1)]
	var band_in: Dictionary = TURNS[maxi(_turn, 0) % TURNS.size()]
	if _scene == "build":
		var out := {desk: 0.8} if desk != "" else {}
		if _settle <= 0.0: for part in band_in: out[part] = 0.75 * band_in[part]
		return out
	if _scene != "watch": return MIX.get(_scene, {})
	if _paying > 0.0: return {"clock": 0.25 + 0.75 * tension}
	var out := {"clock": tension}
	var joins := {"harmonium": 0.5, "press": 0.5, "winds": 1.2, "pizzicato": 1.2, "full": 1.9}
	for part in joins: out[part] = maxf(band_in.get(part, 0.0), clampf((band - joins[part]) * 5.0, 0.0, 1.0)) * (1.0 - 0.6 * tension)
	if desk != "": out[desk] = 1.0 - tension
	for part in out: out[part] *= (0.84 + 0.4 * _wool) * (1.0 - 0.35 * pow(lean, 3.0))            # the band watches too
	out["whistle_young" if age < 40 else ("whistle_middle" if age < 56 else "whistle_old")] = whistle
	return out

# --- What the view calls ----------------------------------------------------

## Which mix to use: title, build, watch, draft, letter, end or off.
func scene(name: String) -> void:
	if name == _scene: return
	if name == "build":
		_turn += 1
		if floor_no != _met: _settle = SETTLE
		_met = floor_no
	elif name == "title": _turn = -1
	_scene = name
	if name == "letter": _solo_play("letter")

## The last piece of the run: "held" to the end of a life, or "free" when he walks out.
func ending(free: bool) -> void:
	_scene = "end"
	_solo_play("ending_free" if free else "ending_held")

## Time has stopped, or it hasn't: true every frame he's standing over a parcel, or once when he starts and once when he's done.
func deciding(on: bool) -> void:
	if _deciding and not on:                  # at four times the speed he's made up his mind before he's breathed in
		var breath := _open("res://audio/parcel")
		for v in _voices: if v.playing and v.stream == breath: v.stop()
	_deciding = on

## The fuse has gone, or it's back. The rooms hum when the lights are on, and only then.
func blackout(on: bool, over: bool) -> void:
	if dark and not on and not over: play("lights_back", -2.0)
	dark = on

## With his new headphones on, you hear what he hears: the building through a wall, and the band right up close.
func _ears(delta: float) -> void:
	if _scene != "watch": _plugged = false
	_wool = move_toward(_wool, 1.0 if _plugged else 0.0, delta * 2.2)
	var i := AudioServer.get_bus_index("Effects")
	if AudioServer.get_bus_effect_count(i) == 0: AudioServer.add_bus_effect(i, AudioEffectLowPassFilter.new())
	AudioServer.set_bus_effect_enabled(i, 0, _wool > 0.0)
	(AudioServer.get_bus_effect(i, 0) as AudioEffectFilter).cutoff_hz = 15000.0 * pow(1100.0 / 15000.0, _wool)

## Takes the music away for a moment. The loudest thing in the game is this silence.
func hush(seconds: float) -> void: _hush = maxf(_hush, seconds)

func play(sound: String, volume := 0.0, pitch := 1.0) -> void:
	if sound == "pay":
		pay(_coins_in + 1)
		return
	if sound == "heart" and scratching:          # all you can hear is him, and then not even that
		if _breath > 0.0: return
		volume -= 9.0
	if sound == "scratch_same": _breath = 2.2
	_put(sound, volume, pitch)

func _put(sound: String, volume: float, pitch: float) -> void:
	if GAP.has(sound):
		var now := Time.get_ticks_msec() / 1000.0
		if now - float(_heard.get(sound, -9.0)) < GAP[sound]: return
		_heard[sound] = now
	var s := _take(sound)
	if s == null: return
	var p := _voices[_next]
	_next = (_next + 1) % _voices.size()
	p.stream = s
	if sound == "box_phones": _plugged = true
	p.bus = "Music" if sound == "box_phones" else "Effects"
	p.volume_db = volume - (2.6 * log(rush) if _scene == "watch" else 0.0)
	p.pitch_scale = pitch
	p.play()
	_duck = maxf(_duck, OVER.get(sound, 0.0))
	if STOPS.has(sound) and volume > -9.0: hush(STOPS[sound])

## A coin leaving him. The pitch climbs while a chain lasts.
func coin(chain: int) -> void:
	_rain = minf(_rain + 1.0, 9.0)
	play("coin", -7.0 - 1.1 * maxf(0.0, _rain - 3.0) + randf_range(-1.5, 0.5), 0.8 * _pace() * pow(2.0, CLIMB[mini(chain, CLIMB.size() - 1)] / 12.0))

## The nth coin in this floor's gate. The gate is a coin-operated music box: coins play the waltz a
## beat at a time, the band goes quiet for it, and it stops wherever his money does. Next time it
## carries on from the same note.
func pay(n: int) -> void:
	if n < _coins_in: _beat = 0              # another gate, or this one asked for it all again
	_coins_in = n
	_paying = 0.8
	if _since < BEAT: return                 # he's feeding them in by the handful, and it still only plays so fast
	_since = 0.0
	var beat: int = TUNE[_beat % TUNE.size()]
	_beat += 1
	var held := beat >= 100
	if beat == 99: _put("tick", -12.0, 0.8)
	else: _put("pay", (-16.0 if held else -7.0) + randf_range(-1.0, 0.5), _pace() * pow(2.0, (beat - 100 if held else beat) / 12.0))

## A coin he's come by. They turn up ten at a time, and land on his stack one after another, each a little higher.
func earned() -> void:
	var first := 0.62 if Time.get_ticks_msec() / 1000.0 - float(_heard.get("sofa", -9.0)) < 0.3 else 0.0      # his hand's still down the back of the chair
	if _found.size() < 12: _found.append({"t": first + 0.05 * _found.size(), "n": _found.size()})

## A step, and what he's carrying shifts with it: you can hear how much he has left.
func step(coins := 0) -> void:
	play("step", -17.0 + randf_range(-2.0, 1.0), randf_range(0.95, 1.05) * (1.0 - 0.0022 * (age - 22)))
	if coins > 4: play("tray", minf(-15.0, -34.0 + 8.0 * log(coins / 5.0) / log(3.0)) + randf_range(-3.0, 0.0), randf_range(0.96, 1.05))

## One of the ten little men has moved along the line to the gate. A crowd of them goes one after another.
func man(up: bool, _standing := 0) -> void:
	if _feet.size() < 6: _feet.append({"t": 0.045 * _feet.size(), "up": up})

## The room he's walked into, by the big thing in it. Every one of them is the noise of somebody using it.
func thing(what: String) -> void:
	if what != "": play(_noise(what), -3.0, randf_range(0.97, 1.03))

## The rooms he could go into next, one after the other, through the door. He stands there and listens, and so do you.
func ahead(things: Array) -> void:
	if rush > 2.0: return
	for i in things.size():
		if things[i] != "": _doors.append({"t": 0.28 + 0.36 * i, "name": _noise(things[i])})

func _noise(what: String) -> String: return "thing_" + HERE.get(what, {}).get(_here(), what)

## The nth panel of the scratch card, 0 to 2. They take longer as they go.
func scratch(n: int) -> void: _put(["scratch", "scratch_2", "scratch_3"][clampi(n, 0, 2)], -1.0, 1.0)

## The clock on the wall, one month at a time: tick, then tock. `late` goes from 0 to 1 over his last four years.
func tock(low: bool, late: float) -> void:
	play("tick", lerpf(-21.0, -8.0, clampf(late, 0.0, 1.0)), 0.52 if low else 0.62)

## Another year gone by. The nth one of a visit is higher and closer to the bell.
func year(n: int) -> void: play("year", -5.0 + minf(n, 10) * 0.3, _pace() * pow(2.0, CLIMB[mini(maxi(n - 1, 0), CLIMB.size() - 1)] / 12.0))

## The year he's kept to. The count stops, and so does everything else for a moment.
func retire() -> void:
	hush(1.6)
	play("retire", -5.0, _pace())

func toggle_mute() -> void:
	muted = not muted
	AudioServer.set_bus_mute(0, muted or away)

func _set_away(v: bool) -> void:
	away = v
	AudioServer.set_bus_mute(0, muted or away)

# --- Inside -----------------------------------------------------------------

func _set_music(v: float) -> void:
	volume_music = v
	_bus("Music", v)

func _set_effects(v: float) -> void:
	volume_effects = v
	_bus("Effects", v)

func _bus(bus: String, v: float) -> void:
	if muted: toggle_mute()                  # turning a dial means you want to hear something
	var i := AudioServer.get_bus_index(bus)
	if i >= 0: AudioServer.set_bus_volume_db(i, linear_to_db(maxf(0.0001, v)))

func _solo_play(file: String) -> void:
	var s := _open(MUSIC + file)
	if s == null: return
	_solo.stream = s
	_solo.volume_db = -9.0 if file == "letter" else -4.5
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
	return s
