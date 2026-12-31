class_name FrontNote
extends Control
## One big banknote that covers the screen: the title page, the pause menu, his post, settings and the endings.
## The face on the title note is never explained.

const FACE_AT := Vector2(352, 372)
const LAST_AT := Vector2(640, 238)            # where he sits on the last page

var game: Node
var _mode := ""                   # title, pause, settings, post, ending
var _back := ""                   # where Settings and Post go back to
var _items: Array[Control] = []
var _face := Portrait.new()
var _t := 0.0
var _drop := 0.0                  # 1 = off the top of the screen
var _want := 0.0
var _ending := {}
var _free := false
var _spoken := 0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_face)
	_face.scale = Vector2.ONE * 1.55
	_load_settings()

func show_title() -> void:
	_face.as_himself()
	_face.until = Defs.END_AGE
	_face.as_stranger(true)
	_go("title")
	_drop = 0.0
	visible = true

func show_pause() -> void:
	_face.as_stranger(false)
	_face.as_himself()
	_face.until = game.run.end_age
	_face.jump(game.run.age())
	_drop = 1.0
	_go("pause")
	visible = true

func show_ending(e: Dictionary, free: bool, age: int) -> void:
	_ending = e
	_free = free
	_spoken = 0
	_face.as_stranger(false)
	_face.until = game.run.end_age
	_face.jump(age if free else game.run.end_age)
	if free: _face.as_himself()
	else: _face.as_banknote()
	_face.mood = "glad" if free else "calm"
	_drop = 1.0
	_go("ending")
	visible = true

func close() -> void: _want = 1.0

func back() -> void:
	if _mode in ["settings", "post"]: _go(_back)
	elif _mode == "pause": close()

func _go(mode: String) -> void:
	if mode in ["settings", "post"]: _back = _mode
	_mode = mode
	_want = 0.0
	_t = 0.0
	for i in _items: i.queue_free()
	_items.clear()
	_face.visible = mode != "post"
	var ui := Story.UI
	match mode:
		"title":
			if RunState.has_saved(): _line(ui.carry_on, func(): game.carry_on())
			_line(ui.new_run, func(): game.new_run())
			_line(ui.post, func(): _go("post")).note = ui.post_count % [Records.letters.size(), Story.LETTERS.size()]
			_line(ui.settings, func(): _go("settings"))
			_line(ui.quit, func(): get_tree().quit())
		"pause":
			_line(ui.resume, close)
			_line(ui.settings, func(): _go("settings"))
			_line(ui.to_title, func(): game.to_title())
		"settings":
			_dial(ui.music, game.sound.volume_music, func(v): game.sound.volume_music = v; _save_settings())
			_dial(ui.effects, game.sound.volume_effects, func(v): game.sound.volume_effects = v; _save_settings())
			var full := _line(ui.fullscreen, _toggle_full)
			full.on = _is_full()
			_line(ui.back, func(): _go(_back))
		"post":
			_lay_out_post()
			_finish_post()
		"ending": pass

func _line(word: String, act: Callable) -> Ticket:
	var b := Ticket.new(word, Rect2(664, 366 + _items.size() * 58, 440, 50))
	b.flat_style = true
	b.middle = false
	b.size_big = 30
	b.pressed.connect(func(): game.sound.play("click"); act.call())
	add_child(b)
	_items.append(b)
	return b

func _dial(word: String, value: float, act: Callable) -> void:
	var d := Dial.new(word, value)
	d.position = Vector2(664, 366 + _items.size() * 58)
	d.size = Vector2(440, 50)
	d.turned.connect(func(v): act.call(v); game.sound.play("tick"))
	add_child(d)
	_items.append(d)

func _lay_out_post() -> void:
	for i in Story.LETTERS.size():
		var l: Dictionary = Story.LETTERS[i]
		var read := Records.letters.has(l.id)
		@warning_ignore("integer_division")
		var b := _envelope(l, read, Rect2(116 + i % 5 * 212, 160 + i / 5 * 106, 196, 90))
		if read: b.pinned_color = Look.COURIER
	# The ones he wrote to you. There's no gap where they'll go, or you'd be waiting for them.
	var mine := Story.FOR_YOU.filter(func(l): return Records.mine.has(l.id))
	for i in mine.size(): _envelope(mine[i], true, Rect2(640 + (i - mine.size() * 0.5) * 212 + 8, 490, 196, 90)).line = "To you"

func _envelope(l: Dictionary, read: bool, r: Rect2) -> Ticket:
	var b := Ticket.new(l.get("date", l.from) if read else Story.UI.post_sealed, r)
	b.size_big = 18
	b.line = l.from.trim_suffix(" at the depot") if read else " "
	b.disabled = not read
	b.pressed.connect(func():
		game.letter.alone = true
		game.letter.open(l, l.get("age", 22))
		visible = false
		await game.letter.closed
		game.letter.alone = false
		visible = true)
	add_child(b)
	_items.append(b)
	return b

func _finish_post() -> void:
	var done := Ticket.new(Story.UI.back, Rect2(540, 604, 200, 44))
	done.flat_style = true
	done.size_big = 24
	done.pressed.connect(func(): _go(_back))
	add_child(done)
	_items.append(done)

func _process(delta: float) -> void:
	if not visible: return
	_t += delta
	_drop = move_toward(_drop, _want, delta * 2.6)
	if _want >= 1.0 and _drop >= 1.0:
		visible = false
		return
	var ease_y := -760.0 * _drop * _drop * (3.0 - 2.0 * _drop)
	position.y = ease_y
	_face.scale = Vector2.ONE * (1.55 if _mode != "ending" else 1.35)
	_face.position = (FACE_AT if _mode != "ending" else LAST_AT) - _face.size * 0.5 * _face.scale
	if _mode == "ending":
		var due := clampi(int((_t - 1.4) / 2.2), 0, _ending.lines.size())
		if due > _spoken:
			_spoken = due
			game.sound.play("pen", -6.0)
		if _spoken == _ending.lines.size() and _items.is_empty() and _t > 1.4 + 2.2 * _ending.lines.size() + 1.0:
			var b := Ticket.new(Story.UI.new_run, Rect2(540, 596, 200, 44))
			b.flat_style = true
			b.size_big = 26
			b.pressed.connect(func(): game.new_run())
			add_child(b)
			_items.append(b)
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Look.PAPER)
	var ink: Color = Look.NOTES[0].ink if _mode == "title" else Look.NOTES[game.view.floor_no].ink
	if _mode == "ending" and _free: _draw_free()
	else: _draw_note(ink)
	if _mode == "ending": _draw_ending()
	elif _mode == "post": Look.text(self, Look.title, Vector2(640, 128), Story.UI.post, 42, Look.INK, 1)
	else: _draw_title(ink)

func _draw_note(ink: Color) -> void:
	var pale := Color(ink, 0.45)
	for i in 3: draw_rect(Rect2(22 + i * 5, 22 + i * 5, 1236 - i * 10, 676 - i * 10), Color(ink, [1.0, 0.4, 0.7][i]), false, [3.0, 1.0, 1.5][i])
	for e in [[Vector2(120, 52), Vector2(1160, 52)], [Vector2(120, 668), Vector2(1160, 668)]]: if _mode != "ending" or e[0].y < 100.0: Look.weave(self, e[0], e[1], 22.0, pale, _t * 0.4)
	for e in [[Vector2(52, 120), Vector2(52, 600)], [Vector2(1228, 120), Vector2(1228, 600)]]: Look.weave(self, e[0], e[1], 22.0, pale, _t * 0.4)
	for c in [Vector2(84, 84), Vector2(1196, 84), Vector2(84, 636), Vector2(1196, 636)]:
		Look.rosette(self, c, 24.0, 44.0, 14, Color(ink, 0.8), _t * 0.05)
		var worth: String = Look.NOTES[0 if _mode == "title" else game.view.floor_no].worth
		Look.text(self, Look.title, c + Vector2(0, 15), worth, 40, Look.INK, 1)
	if _mode == "post": return
	var at := FACE_AT if _mode != "ending" else LAST_AT
	var k := 1.0 if _mode != "ending" else 0.76
	Look.rosette(self, at, 170.0 * k, 222.0 * k, 28, Color(ink, 0.55), _t * 0.03, 3, 1.3)
	if _mode != "ending": Look.rosette(self, at, 196.0, 262.0, 20, pale, -_t * 0.02, 3, 1.0)

func _draw_title(ink: Color) -> void:
	Look.text(self, Look.title, Vector2(884, 206), Story.UI.title, 47, Look.INK, 1)
	Look.weave(self, Vector2(664, 244), Vector2(1104, 244), 16.0, ink, _t * 0.5)
	if _mode == "title":
		Look.text(self, Look.hand, Vector2(664, 296), Story.UI.proof % (Records.runs + 1), 20, Look.INK)
		if Records.best_short > 0: Look.text(self, Look.hand, Vector2(1104, 296), Story.UI.best_short % Records.best_short, 20, Look.INK, 2)

## He got out, so there's no frame round him, no pattern, and no price in the corners.
func _draw_free() -> void: pass

func _draw_ending() -> void:
	Look.text(self, Look.title, Vector2(640, 474), _ending.title, 50, Look.INK, 1)
	for i in _spoken:
		var fresh := clampf((_t - 1.4 - (i + 1) * 2.2) * 2.0, 0.0, 1.0)
		Look.text(self, Look.body, Vector2(640, 514 + i * 28), _ending.lines[i], 20, Color(Look.INK, fresh), 1)
	# The small print of the run comes last, once the words have had their time.
	if _items.is_empty(): return
	var rows := Story.counts(game.run)
	var wide := 212.0
	for i in rows.size():
		var x := 640.0 + (i - (rows.size() - 1) * 0.5) * wide
		Look.text(self, Look.hand, Vector2(x, 655), rows[i][0], 15, Look.INK, 1)
		Look.text(self, Look.number, Vector2(x, 676), rows[i][1], 16, Look.INK, 1)

# --- Settings ------------------------------------------------------------------

func _is_full() -> bool: return DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN

func _toggle_full() -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if _is_full() else DisplayServer.WINDOW_MODE_FULLSCREEN)
	_save_settings()
	_go.call_deferred("settings")

func _save_settings() -> void:
	if Records.path == "": return
	var file := ConfigFile.new()
	file.set_value("sound", "music", game.sound.volume_music)
	file.set_value("sound", "effects", game.sound.volume_effects)
	file.set_value("screen", "full", _is_full())
	file.save("user://settings.cfg")

func _load_settings() -> void:
	var file := ConfigFile.new()
	if Records.path == "" or file.load("user://settings.cfg") != OK: return
	game.sound.volume_music = file.get_value("sound", "music", 1.0)
	game.sound.volume_effects = file.get_value("sound", "effects", 1.0)
	if file.get_value("screen", "full", false) and DisplayServer.get_name() != "headless" and not Engine.is_embedded_in_editor():
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
