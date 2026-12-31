class_name Sound
extends Node
## Plays the sounds in res://audio. Coin sounds climb in pitch while a chain lasts.

const NAMES := ["coin", "tick", "windup", "slam", "zap", "wake", "paper", "whoosh", "umbrella", "shatter",
	"strike", "strike_broken", "hustle", "door", "pay", "heart", "click", "place", "held", "lost", "reel", "rare", "epic", "legendary"]
const SCALE := [0, 2, 4, 7, 9, 12, 14, 16, 19, 21, 24]

var _streams := {}
var _voices: Array[AudioStreamPlayer] = []
var _next := 0
var _base := AudioStreamPlayer.new()
var _tense := AudioStreamPlayer.new()
var tension := 0.0
var muted := false

func _ready() -> void:
	for n in NAMES: _streams[n] = load("res://audio/%s.wav" % n)
	for i in 20:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_voices.append(p)
	for pair in [[_base, "loop_base"], [_tense, "loop_tension"]]:
		var s: AudioStreamWAV = load("res://audio/%s.wav" % pair[1]).duplicate()
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = int(s.get_length() * s.mix_rate)
		pair[0].stream = s
		pair[0].volume_db = -60.0
		add_child(pair[0])
		pair[0].play()

func _process(delta: float) -> void:
	_base.volume_db = lerpf(_base.volume_db, -15.0, minf(1.0, delta * 2.0))
	_tense.volume_db = lerpf(_tense.volume_db, linear_to_db(maxf(0.001, tension * 0.26)), minf(1.0, delta * 5.0))

func play(sound: String, volume := 0.0, pitch := 1.0) -> void:
	var p := _voices[_next]
	_next = (_next + 1) % _voices.size()
	p.stream = _streams[sound]
	p.volume_db = volume
	p.pitch_scale = pitch
	p.play()

func coin(chain: int) -> void:
	var step: int = SCALE[mini(chain, SCALE.size() - 1)]
	play("coin", -7.0, 0.75 * pow(2.0, step / 12.0))

func toggle_mute() -> void:
	muted = not muted
	AudioServer.set_bus_mute(0, muted)
