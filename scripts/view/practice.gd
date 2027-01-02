class_name Practice
extends RefCounted
## Ten practice runs of the attempt you are about to start, played on a spare thread while you build.
## Each one leaves an X on the floor where he fell, by the gate if he came up short, or on the stairs, and
## sends one of the ten men to the same place on their line.

const WAIT := 0.3                 # seconds of peace after a change before they start
const EVERY := 0.09               # between one X and the next

var _batch := 0                   # goes up with every change, so results from an old floor are thrown away
var _wait := -1.0
var _run: RunState
var _found: Array = []
var _lock := Mutex.new()
var _shown := 0
var _gap := 0.0
var _slowly: Ghosts.Slowly        # only on a web page, which has no spare thread
var _scout: Scout                 # and one more goes round by every door, to see which would cost him most
var _got := {}                    # the forks where he'd go for the door you want
var _got_on := -1                 # and which attempt that was true of
var _signs: Array = []            # the rooms Bea's told him to keep out of
var _mopped := -1                 # and the attempt she last did the floors on
const SCOUT_STEPS := 120          # how far that one gets in a frame

func start(run: RunState) -> void:
	_run = run
	_batch += 1
	_wait = WAIT
	_slowly = null
	_scout = null

func stop() -> void:
	_batch += 1
	_wait = -1.0
	_slowly = null
	_scout = null

func advance(dt: float, view: OverheadView, sound: Sound, men: TenMen) -> void:
	if _wait >= 0.0:
		_wait -= dt
		if _wait < 0.0:
			view.clear_marks()
			_shown = 0
			_lock.lock(); _found.clear(); _lock.unlock()
			var g := _run.ghosts()
			if Ghosts.alone(): _slowly = Ghosts.Slowly.new(g)
			else: WorkerThreadPool.add_task(_play.bind(g, _batch), false, "practice runs")
			_scout = _run.scout()
			_mop(sound)
		return
	if _scout and _scout.go(SCOUT_STEPS):
		view.forks = _scout.forks()
		_snap(view.forks, sound)
		_scout = null
	if _slowly and not _slowly.done():
		for out in _slowly.go(): _found.append([_batch, _found.size(), out])
	_gap -= dt
	_lock.lock()
	var ready: bool = _found.size() > _shown and _found[_shown][0] == _batch
	var next: Dictionary = _found[_shown][2] if ready else {}
	var i: int = _found[_shown][1] if ready else 0
	_lock.unlock()
	if ready and _gap <= 0.0:
		_shown += 1
		_gap = EVERY
		view.mark(i, next)
		men.take(i, next)
		sound.play("ghost", -14.0)

## His feet have just turned to the door your hand's on, because of something you moved: fingers snap.
func _snap(forks: Array, sound: Sound) -> void:
	var got := {}
	for f in forks: if f.want >= 0 and f.likes == f.want: got[f.from] = true
	if _got_on == _run.attempt and got.keys().any(func(at): return not _got.has(at)): sound.play("mark_yes", -6.0)
	_got = got
	_got_on = _run.attempt

## Bea's stood her sign in a room: the mop's wrung out and it goes up. Move the trap and the sign goes with it.
func _mop(sound: Sound) -> void:
	var now: Array = range(_run.plan.exits.size()).filter(func(c): return _run.plan.warned(_run.layout, c))
	if _mopped != _run.attempt and not now.is_empty():
		_mopped = _run.attempt
		sound.play("bea", -6.0)
	elif now.any(func(c): return not _signs.has(c)): sound.play("bea_board", -6.0)
	_signs = now

func _play(g: Ghosts, batch: int) -> void:
	for i in Ghosts.COUNT:
		if batch != _batch: return
		var out := g.play(i)
		_lock.lock()
		if batch == _batch: _found.append([batch, i, out])
		_lock.unlock()
