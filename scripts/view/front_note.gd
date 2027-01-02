class_name FrontNote
extends Control
## One big banknote that covers the screen: the title page, the pause menu, his post, settings and the endings.
## The face on the title note is never explained.

const FACE_AT := Vector2(352, 372)
const RACK := Rect2(154, 176, 972, 370)          # where his post is kept
const SLIP := Rect2(190, 40, 900, 430)          # the delivery slip, when he gets out
const INNER := ["settings", "post", "book"]      # pages with a way back
const OPPRESSED := 0.7          # when he retires, one word for this long...
const RETIRED := 1.5             # ...and then the one that goes on the report
const Board := preload("res://scripts/view/courier_board.gd")
const LAST_AT := Vector2(640, 238)            # where he sits on the last page

var game: Node
var _mode := ""                   # title, pause, settings, post, ending
var _back := ""                   # where Settings and Post go back to
var _items: Array[Control] = []
var _face := Portrait.new()
var _book := SpecimenBook.new()
var _board := Board.new()         # the nine couriers
var _t := 0.0
var _drop := 0.0                  # 1 = off the top of the screen
var _want := 0.0
var _ending := {}
var _free := false
var _spoken := 0
var _signed := false
var _foot := 0.0                  # where the last line of the menu sits
var _fresh: Ticket                # the line that starts a new run
var pause_away := true            # stop when the player goes to another tab or window

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_face)
	_face.scale = Vector2.ONE * 1.55
	_book.game = game
	_book.visible = false
	add_child(_book)
	add_to_group("pad")
	_board.game = game
	_board.visible = false
	_board.chosen.connect(func(w, a): (game.play_as_him if _board.him else game.new_run).call(w, a))
	_board.closed.connect(func(): game.sound.play("click"); back())
	add_child(_board)
	_load_settings()

func show_title() -> void:
	_face.bare = false
	_face.as_himself()
	_face.until = Defs.END_AGE
	_face.as_stranger(true)
	_go("title")
	_drop = 0.0
	visible = true

func show_pause() -> void:
	_face.bare = false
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
	_signed = false
	_face.as_stranger(false)
	_face.until = game.run.end_age
	_face.jump(age if free else game.run.end_age)
	if free: _face.as_himself()
	else: _face.as_banknote()
	_face.bare = free
	_face.mood = "glad" if free else "calm"
	_drop = 1.0
	_go("ending")
	visible = true
	if free or game.run.staged: return
	_drop = 0.0                                  # no sliding in: it's just there
	_t = -OPPRESSED - RETIRED
	game.sound.play("final_slam", -3.0)

func close() -> void: _want = 1.0

## The pause page, or something opened from it.
func pausing() -> bool: return (_back if _mode in INNER else _mode) == "pause"

# --- With a controller ---------------------------------------------------------

func _still() -> bool: return _want < 1.0 and _drop <= 0.02
func pad_page() -> String: return _mode if _still() else ""
func pad_spots() -> Array[Rect2]:
	var out: Array[Rect2] = []
	if not _still(): return out
	for i in _items: if not (i is BaseButton and i.disabled): out.append(Pad.place(i))
	if _mode == "book": out.append_array(_book.pad_spots())
	return out
func pad_move(way: Vector2, at: Vector2) -> bool:
	for d in _items:
		if d is Dial and way.x != 0.0 and Pad.place(d).has_point(at):
			d.turn_to(d.value + way.x * 0.1)
			return true
	# Settings and Quit are side by side under the rest, and down from the last long line is Settings.
	if _mode in ["title", "pause"] and way.y > 0.0:
		var small := 1 if _mode == "title" and OS.has_feature("web") else 2
		if _items.size() > small and Pad.place(_items[-small - 1]).has_point(at):
			game.pad.go_to(Pad.place(_items[-small]).get_center())
			return true
	return false
func pad_button(b: int) -> bool:
	if _mode != "book" or not b in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]: return false
	_book.turn(-1 if b == JOY_BUTTON_LEFT_SHOULDER else 1)
	return true
func pad_hints() -> Array:
	if not _still() or _mode == "ending" and _items.is_empty(): return []
	var out := [["A", Story.UI.pad_choose]]
	if _mode == "settings": out.append(["left right", Story.UI.pad_dial])
	if _mode == "book": out = [["LB", ""], ["RB", Story.UI.pad_turn]]
	if _mode in INNER or _mode in ["pause", "couriers"]: out.append(["B", Story.UI.back])
	return out
func pad_hints_at() -> Vector2: return Vector2(190, 692) if _mode == "book" else Vector2(640, 688)

func back() -> void:
	if _mode in INNER: _go(_back)
	elif _mode == "couriers":
		if _back == "title": _go("title")
		else: game.to_title()
	elif _mode == "pause": close()
	elif _mode == "ending" and not _items.is_empty(): game.to_title()

func _go(mode: String) -> void:
	if (mode in INNER or mode == "couriers") and not _mode in INNER: _back = _mode
	_mode = mode
	_want = 0.0
	_t = 0.0
	for i in _items: i.queue_free()
	_items.clear()
	_face.visible = not mode in ["post", "book", "couriers"]
	_book.visible = mode == "book"
	_board.visible = mode == "couriers"
	var ui := Story.UI
	match mode:
		"title":
			if RunState.has_saved(): _line(ui.carry_on, func(): game.carry_on())
			_fresh = _line(ui.new_run, _start_over.bind(RunState.has_saved()))
			_fresh.mouse_exited.connect(func(): _fresh.big = ui.new_run)
			if not Records.retired.is_empty(): _fresh.note = ui.board_count % Records.retired.size()
			_line(ui.as_him, func(): _who(true))
			_line(ui.post, func(): _go("post")).note = ui.post_count % [Records.letters.size(), Story.LETTERS.size()]
			_line(ui.book, func(): _go("book")).note = "%d of %d" % [Records.printed.size(), PowerUps.YOURS.size()]
			_line(ui.settings, func(): _go("settings"))
			if not OS.has_feature("web"): _line(ui.quit, func(): get_tree().quit())      # a web page is closed by closing it
			_set_menu(1 if OS.has_feature("web") else 2)
		"pause":
			_line(ui.resume, close)
			_line(ui.book, func(): _go("book")).note = "%d of %d" % [Records.printed.size(), PowerUps.YOURS.size()]
			_line(ui.settings, func(): _go("settings"))
			_line(ui.to_title, func(): game.to_title())
			_set_menu(2)
		"settings":
			_dial(ui.music, game.sound.volume_music, func(v): game.sound.volume_music = v; _save_settings())
			_dial(ui.effects, game.sound.volume_effects, func(v): game.sound.volume_effects = v; _save_settings())
			var full := _line(ui.fullscreen, _toggle_full)
			full.pressed.connect(func(): full.note = ui.yes if _is_full() else ui.no)
			full.note = ui.yes if _is_full() else ui.no
			var leave := _line(ui.pause_away, func(): pause_away = not pause_away; _save_settings())
			leave.pressed.connect(func(): leave.note = ui.yes if pause_away else ui.no)
			leave.note = ui.yes if pause_away else ui.no
			_line(ui.back, func(): _go(_back))
			for b: Ticket in _items.slice(2): b.size_big = 23
			_items[-1].size_big = 20
			_items[-1].position.y += 14.0
		"post":
			_lay_out_post()
			_finish_post()
		"book":
			_book.open()
			game.sound.play("page")
			var done := Ticket.new(ui.back, Rect2(580, 674, 120, 36))
			done.size_big = 21
			done.pressed.connect(func(): game.sound.play("click"); _go(_back))
			add_child(done)
			_items.append(done)
		"ending": pass

## The thing you came for is a slip you press. The rest gets smaller the less often you need it, and the last
## `small` of them stand side by side at the bottom.
func _set_menu(small: int) -> void:
	var first: Ticket = _items[0]
	first.flat_style = false; first.pale = false; first.middle = true
	first.position = Vector2(664, 318); first.size = Vector2(440, 62)
	var rest := _items.slice(1, _items.size() - small)
	var y := 396.0
	for i in rest.size():
		rest[i].size_big = 27 if rest[i].note == "" or rest[i] == _fresh else 22
		rest[i].size.y = 44.0 if rest[i].size_big > 24 else 38.0
		rest[i].position.y = y
		y += rest[i].size.y
	var x := 664.0
	for b in _items.slice(_items.size() - small):
		b.size_big = 18
		b.size = Vector2(Look.wide(Look.head, b.big, 18) + 16.0, 34)
		b.position = Vector2(x, y + 12.0)
		x += b.size.x + 20.0
	_foot = y + 12.0 + 17.0 + 18.0 * 0.34

func _line(word: String, act: Callable) -> Ticket:
	var b := Ticket.new(word, Rect2(664, 326 + _items.size() * 54, 440, 50))
	b.flat_style = true
	b.pale = true
	b.middle = false
	b.size_big = 30
	b.pressed.connect(func(): game.sound.play("click"); act.call())
	add_child(b)
	_items.append(b)
	return b

## With another run in the drawer, the first press only asks.
func _start_over(other: bool) -> void:
	if other and _fresh.big == Story.UI.new_run: _fresh.big = Story.UI.sure
	elif Records.runs == 0 and Records.retired.is_empty(): game.new_run()      # there's only one of them to choose the first time
	else: _who(false)

## The nine of them, to choose from. After a win the one who's just retired gets stamped first.
func _who(as_him: bool, just_retired := -1) -> void:
	_go("couriers")
	_board.open(as_him, just_retired)
	game.sound.play("page")

func _dial(word: String, value: float, act: Callable) -> void:
	var d := Dial.new(word, value)
	d.position = Vector2(664, 326 + _items.size() * 54)
	d.size = Vector2(440, 50)
	d.turned.connect(func(v): act.call(v); game.sound.play("tick"))
	add_child(d)
	_items.append(d)

## The sorting rack from the post room: a hole for every letter anybody sent him.
func _lay_out_post() -> void:
	for i in Story.LETTERS.size():
		var l: Dictionary = Story.LETTERS[i]
		@warning_ignore("integer_division")
		var at := RACK.position + Vector2(14 + i % 5 * 192, 14 + i / 5 * 118)
		_open_with(Pigeonhole.new(l, Records.letters.has(l.id), Rect2(at, Vector2(180, 106))), l)
	# The ones he wrote to you. There's no gap where they'll go, or you'd be waiting for them.
	var mine := Story.FOR_YOU.filter(func(l): return Records.mine.has(l.id))
	for i in mine.size(): _open_with(Pigeonhole.Receipt.new("", Rect2(RACK.end.x - 134 * (i + 1), RACK.position.y - 76, 116, 58)), mine[i])

func _open_with(b: Ticket, l: Dictionary) -> void:
	b.pressed.connect(func():
		game.letter.alone = true
		game.letter.open(l, l.get("age", 22))
		visible = false
		await game.letter.closed
		game.letter.alone = false
		visible = true)
	add_child(b)
	_items.append(b)

func _draw_rack() -> void:
	var r := RACK
	Look.hatch(self, Look.shape_of(Rect2(r.position + Vector2(12, 14), r.size)), 0.5, Color(Look.INK, 0.7), 3.4, -0.5)
	draw_rect(r, Look.PAPER_DARK)
	for i in 26: draw_line(Vector2(r.position.x, r.position.y + 7 + i * 14.6), Vector2(r.end.x, r.position.y + 5 + i * 14.6), Color(Look.INK, 0.10), 1.0, true)
	draw_rect(r, Look.INK, false, 2.5)
	for i in 15:
		@warning_ignore("integer_division")
		draw_rect(Rect2(r.position + Vector2(14 + i % 5 * 192, 14 + i / 5 * 118), Vector2(180, 106)).grow(3.0), Look.INK, false, 1.5)
	# a moulding along the top, and four turned feet
	var top := Rect2(r.position + Vector2(-14, -18), Vector2(r.size.x + 28, 18))
	draw_rect(top, Look.PAPER_DARK)
	for y in [5.0, 9.0]: draw_line(top.position + Vector2(0, y), Vector2(top.end.x, top.position.y + y), Color(Look.INK, 0.5), 1.0)
	draw_rect(top, Look.INK, false, 2.5)
	for x in [r.position.x + 40, r.end.x - 40]:
		Look.fill(self, Look.round_shape(Vector2(x, r.end.y + 11), Vector2(17, 10)), Look.PAPER_DARK)
		Look.outline(self, Look.round_shape(Vector2(x, r.end.y + 11), Vector2(17, 10)), Look.INK, 2.0)
	# lean on a letter and you can read the outside of it
	for b in _items:
		if not (b is Pigeonhole and b.got and b.is_hovered()): continue
		var typed: bool = b.letter.from != "Dot"
		var tag := Look.wide(LetterView.HANDS["" if typed else "Dot"], b.letter.outside, 22 if typed else 36) + 40.0
		draw_rect(Rect2(640 - tag * 0.5, 566, tag, 46), Color("c9a572") if typed else Color("fffaf0"))
		Look.text(self, LetterView.HANDS["" if typed else "Dot"], Vector2(640, 598), b.letter.outside, 22 if typed else 36, Color("2a2622") if typed else Color("2b4a8c"), 1)

func _finish_post() -> void:
	var done := Ticket.new(Story.UI.back, Rect2(540, 612, 200, 44))
	done.flat_style = true
	done.pale = true
	done.size_big = 24
	done.pressed.connect(func(): _go(_back))
	add_child(done)
	_items.append(done)

func _process(delta: float) -> void:
	if not visible or _mode == "ending" and game.away: return
	delta = minf(delta, 0.05)
	var was := _t
	_t += delta
	if was < -RETIRED and _t >= -RETIRED: game.sound.play("press_2", -1.0)
	if was < 0.0 and _t >= 0.0: game.sound.ending(_free)
	_drop = move_toward(_drop, _want, delta * 2.6)
	if _want >= 1.0 and _drop >= 1.0:
		visible = false
		return
	var ease_y := -760.0 * _drop * _drop * (3.0 - 2.0 * _drop)
	position.y = ease_y
	_face.scale = Vector2.ONE * (1.55 if _mode != "ending" else (2.5 if _free else 1.35))
	_face.position = (FACE_AT if _mode != "ending" else (Vector2(376, SLIP.end.y - Portrait.FACE.y * 1.25) if _free else LAST_AT)) - _face.size * 0.5 * _face.scale
	if _mode == "ending":
		_face.visible = _t >= 0.0
		var due := clampi(int((_t - 1.4) / 2.2), 0, _ending.lines.size())
		if due > _spoken:
			_spoken = due
			game.sound.play("pen", -6.0)
		if _free and not _signed and _t > _signs_at():
			_signed = true
			game.sound.play("pen")
		if _spoken == _ending.lines.size() and _items.is_empty() and _t > 1.4 + 2.2 * _ending.lines.size() + 1.0:
			var run: RunState = game.run
			var first: bool = run.result.get("first", false)
			var again := _who.bind(run.staged, Defs.courier(run.wealth, run.ambition) if first else -1)
			for i in 2:
				var b := Ticket.new([Story.UI.board_mark if first else Story.UI.new_run, Story.UI.title_page][i], Rect2(430 + i * 220, 638, 200, 44))
				b.flat_style = true
				b.pale = not _free
				b.size_big = 23
				b.pressed.connect([again, game.to_title][i])
				add_child(b)
				_items.append(b)
	queue_redraw()

func _init() -> void: hidden.connect(func(): if is_inside_tree(): get_viewport().disable_3d = false)

func _draw() -> void:
	# Nobody can see the building behind a whole page, so it isn't drawn.
	get_viewport().disable_3d = _drop <= 0.0 and _mode != "book"
	if _mode == "book": return
	if _mode == "ending" and _t < 0.0:
		_draw_word()
		return
	# Every page is as dark as the world is, but for one: the day he makes it.
	var bright := _mode == "ending" and _free
	draw_rect(Rect2(0, 0, 1280, 720), Look.PAPER if bright else Look.dark(_floor()))
	var ink := Look.pale(_floor())
	if _mode == "couriers": return
	if _mode == "ending" and _free: _draw_free()
	else: _draw_note(ink)
	if _mode == "ending": _draw_ending()
	elif _mode == "post":
		Look.text(self, Look.sign, Vector2(640, 128), Story.UI.post, 54, Look.PAPER_LIGHT, 1)
		_draw_rack()
	else: _draw_title(ink)

## What happened to him, in one word, and then the word that's used for it.
func _draw_word() -> void:
	var first := _t < -RETIRED
	var words: String = Story.UI.oppressed if first else Story.UI.retired
	draw_rect(Rect2(0, 0, 1280, 720), Look.OXBLOOD if first else Look.dark(_floor()))
	if not first:
		for ring in [[250.0, 318.0, 36], [326.0, 372.0, 52]]: Look.rosette(self, Vector2(640, 360), ring[0], ring[1], ring[2], Color(Look.pale(_floor()), 0.28), 0.0, 3, 1.2)
	Look.sharp = 2.0 * get_viewport().get_final_transform().get_scale().x
	Look.text(self, Look.number, Vector2(640, 416), words, 176, Look.PAPER_LIGHT if first else Look.GOLD_LIGHT, 1)
	Look.sharp = 0.0

func _floor() -> int: return 0 if _mode in ["title", "couriers"] else game.view.floor_no

func _draw_note(ink: Color) -> void:
	var pale := Color(ink, 0.45)
	var at := FACE_AT if _mode != "ending" else LAST_AT
	var k := 1.0 if _mode != "ending" else 0.76
	var full := Rect2(36, 36, 1208, 648)
	if _mode != "post":
		Deco.stars(self, Rect2(60, 50, 1160, 400), 90, Color(ink, 0.55))
		Deco.searchlights(self, [Vector2(250, 700), Vector2(1010, 720), Vector2(1190, 690)], 900.0, _t, Color(ink, 0.13))
		Deco.burst(self, at, 176.0 * k, 560.0 if _mode != "ending" else 420.0, 40, Color(ink, 0.05))
		if _mode != "ending": Deco.airship(self, Vector2(1330.0 - fmod(_t * 7.0 + 250.0, 1500.0), 96.0), 0.9, _floor())
		Deco.skyline(self, Rect2(full.position.x, full.end.y - 250.0, full.size.x, 250.0), _floor(), Vector2(620, 1130) if _mode != "ending" else Vector2(290, 990), 0.24 if _mode != "ending" else 0.0)
		Deco.margin(self, full, Look.dark(_floor()))
	else: for e in [[Vector2(120, 52), Vector2(1160, 52)], [Vector2(120, 668), Vector2(1160, 668)]]: Look.weave(self, e[0], e[1], 22.0, pale, _t * 0.4)
	for e in [[Vector2(52, 120), Vector2(52, 600)], [Vector2(1228, 120), Vector2(1228, 600)]]: Look.weave(self, e[0], e[1], 22.0, pale, _t * 0.4)
	Deco.frame(self, Rect2(20, 20, 1240, 680), ink)
	for c in [Vector2(84, 84), Vector2(1196, 84), Vector2(84, 636), Vector2(1196, 636)]:
		Look.disc(self, c, 44.0, Look.dark(_floor()))
		Look.rosette(self, c, 24.0, 44.0, 14, Color(ink, 0.8), _t * 0.05)
		var worth: String = Look.NOTES[_floor()].worth
		var big: int = [40, 32, 25][worth.length() - 1]
		Look.disc(self, c, 27.0, Look.dark(_floor()))
		draw_string_outline(Look.title, c + Vector2(-Look.wide(Look.title, worth, big) * 0.5, big * 0.37), worth, HORIZONTAL_ALIGNMENT_LEFT, -1, big, 9, Look.dark(_floor()))
		Look.text(self, Look.title, c + Vector2(0, big * 0.37), worth, big, Look.PAPER_LIGHT, 1)
	if _mode == "post": return
	Look.disc(self, at, 200.0 * k, Look.dark(_floor()))
	Look.rosette(self, at, 170.0 * k, 222.0 * k, 28, Color(ink, 0.55), _t * 0.03, 3, 1.3)

func _draw_title(ink: Color) -> void:
	Look.text(self, Look.sign, Vector2(884, 212), Story.UI.title, 74, Look.PAPER_LIGHT, 1)
	for y: float in [236.0, 250.0]: Deco.bulbs(self, Vector2(668, y), Vector2(1100, y), 37, _t + y, 2.2, Look.neon(_floor()).lightened(0.35), Color(ink, 0.22))
	if _mode == "title":
		var proof: String = Story.UI.proof % (Records.runs + 1)
		Look.text(self, Look.hand, Vector2(664, 296), proof, 20, Look.PAPER_LIGHT)
		Look.text(self, Look.body, Vector2(1104, _foot), Defs.VERSION, 17, Look.PAPER_DARK, 2)
		if Records.best_short > 0: Look.text(self, Look.hand, Vector2(1104, 296), Story.UI.best_short % Records.best_short, 20, Look.PAPER_LIGHT, 2)

	elif _mode == "pause": Look.text(self, Look.hand, Vector2(664, 296), Story.paused(game.run), 20, Look.PAPER_LIGHT)

## He made it, so nothing here is money: no frame, no pattern, no price in the corners. It's the result slip, and
## somebody up there has signed it off.
func _draw_free() -> void:
	var r := SLIP
	Look.hatch(self, Look.shape_of(Rect2(r.position + Vector2(9, 11), r.size)), 0.5, Color(Look.INK, 0.7), 3.4, -0.5)
	# torn off a pad along the top
	var edge := PackedVector2Array()
	var n := int(r.size.x / 9.0)
	for i in n + 1: edge.append(Vector2(r.position.x + r.size.x * i / n, r.position.y + (4.0 if i % 2 else 0.0)))
	edge.append_array([r.end, Vector2(r.position.x, r.end.y)])
	Look.fill(self, edge, Color("fffaf0"))
	Look.outline(self, edge, Look.INK, 1.5)
	var rule := Color(Look.INK, 0.5)
	draw_line(Vector2(562, r.position.y + 28), Vector2(562, r.end.y - 28), rule, 1.2)
	var x := 594.0
	var right := r.end.x - 36.0
	Look.text(self, Look.number, Vector2(x, 112), _ending.title, 50, Look.INK)
	var run: RunState = game.run
	var rows := [["Name", run.subject()], ["Started on", "Floor 1"], ["Time taken", Story.years(run.years)]]
	for i in rows.size():
		var y := 168.0 + i * 46.0
		Look.text(self, Look.body, Vector2(x, y), rows[i][0], 15, Look.INK)
		Look.text(self, LetterView.HANDS[""], Vector2(x + 116, y), rows[i][1], 23, Color("2a2622"))
		draw_line(Vector2(x, y + 11), Vector2(right, y + 11), rule, 1.0)
	for i in int((right - x) / 7.0): Look.disc(self, Vector2(x + 3 + i * 7, 404), 1.3, Look.INK)
	Look.text(self, Look.body, Vector2(x, 428), "Approved by", 15, Look.INK)
	# The Board signs it last, in one go.
	var wrote := clampf((_t - _signs_at()) * 1.6, 0.0, 1.0)
	if wrote <= 0.0: return
	var name := "M. Osei"
	var pen := Color("2b4a8c")
	draw_set_transform(Vector2(x + 96, 396), -0.085)
	Look.text(self, LetterView.HANDS["Dot"], Vector2.ZERO, name.left(ceili(name.length() * wrote)), 88, pen)
	if wrote >= 1.0: Look.thread(self, PackedVector2Array([Vector2(214, 2), Vector2(120, 13), Vector2(38, 15), Vector2(92, 9), Vector2(250, -3)]), pen, 2.5)
	draw_set_transform(Vector2.ZERO)

func _signs_at() -> float: return 1.4 + 2.2 * _ending.lines.size() + 0.2

func _draw_ending() -> void:
	var ink := Look.INK if _free else Look.PAPER_LIGHT
	if not _free: Look.text(self, Look.sign, Vector2(640, 468), _ending.title, 62, ink, 1)
	for i in _spoken:
		var fresh := clampf((_t - 1.4 - (i + 1) * 2.2) * 2.0, 0.0, 1.0)
		Look.text(self, Look.body, Vector2(640, 508 + i * 28), _ending.lines[i], 20, Color(ink, fresh), 1)
	# The small print of the run comes last, once the words have had their time.
	if _items.is_empty(): return
	var rows := Story.counts(game.run)
	var wide := 212.0
	for i in rows.size():
		var x := 640.0 + (i - (rows.size() - 1) * 0.5) * wide
		Look.text(self, Look.hand, Vector2(x, 603), rows[i][0], 15, ink, 1)
		Look.text(self, Look.number, Vector2(x, 624), rows[i][1], 16, ink, 1)

# --- Settings ------------------------------------------------------------------

func _is_full() -> bool: return DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN

func _toggle_full() -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if _is_full() else DisplayServer.WINDOW_MODE_FULLSCREEN)
	_save_settings()
	_go.call_deferred("settings")

func _save_settings() -> void:
	if Records.path == "": return
	var file := ConfigFile.new()
	file.load("user://settings.cfg")
	file.set_value("sound", "music", game.sound.volume_music)
	file.set_value("sound", "effects", game.sound.volume_effects)
	file.set_value("screen", "full", _is_full())
	file.set_value("play", "pause_away", pause_away)
	file.save("user://settings.cfg")

func _load_settings() -> void:
	var file := ConfigFile.new()
	if Records.path == "" or file.load("user://settings.cfg") != OK: return
	game.sound.volume_music = file.get_value("sound", "music", 1.0)
	game.sound.volume_effects = file.get_value("sound", "effects", 1.0)
	pause_away = file.get_value("play", "pause_away", true)
	if OS.has_feature("web"): return                   # a browser only goes full screen on a click
	if file.has_section_key("screen", "full") and file.get_value("screen", "full") != _is_full() and DisplayServer.get_name() != "headless" and not Engine.is_embedded_in_editor():
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if file.get_value("screen", "full") else DisplayServer.WINDOW_MODE_WINDOWED)
