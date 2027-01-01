class_name SpecimenBook
extends Control
## The album where one of every note you've printed is kept, held in by its corners. Ones face fives,
## twenties face the fifties, and the hundreds have black paper to themselves. What you haven't printed
## is only a watermark. At the back, on brown paper, are the things people gave him.

const LEAF := Vector2(566, 632)
const SPINE := Vector2(640, 24)
const TURN := 0.55
const PAGES := [
	{"head": "Ones", "rarity": PowerUps.COMMON}, {"head": "Fives", "rarity": PowerUps.RARE},
	{"head": "Twenties", "rarity": PowerUps.EPIC}, {"head": "Fifties", "rarity": PowerUps.MERGER},
	{"head": "Hundreds", "rarity": PowerUps.LEGENDARY, "from": 0, "to": 2}, {"head": "", "rarity": PowerUps.LEGENDARY, "from": 2, "to": 99},
	{"head": "", "from": 0, "to": 8}, {"head": "", "from": 8, "to": 99},
]
const MOUNTED := "user://book.cfg"                # which notes already have their corners

var game: Node
var _leaves: Array[Leaf] = []
var _spread := 0
var _from := -1                   # the spread you're turning away from, or -1
var _t := 0.0
var _hot: Specimen                # the one you're leaning on
var _big := 0.0
var _corners: Array[Fold] = []

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	size = Vector2(1280, 720)

func open() -> void:
	for c in get_children(): c.queue_free()
	_leaves.clear()
	_corners.clear()
	var old := _mounted()
	var now := []
	for i in PAGES.size():
		var leaf := Leaf.new()
		leaf.page = PAGES[i]
		leaf.number = i
		leaf.size = LEAF
		leaf.position = SPINE - Vector2(LEAF.x if i % 2 == 0 else 0.0, 0)
		leaf.pivot_offset = Vector2(LEAF.x if i % 2 == 0 else 0.0, 0)
		add_child(leaf)
		_leaves.append(leaf)
		for s: Specimen in leaf.fill():
			s.game = game
			if not s.got: continue
			now.append(s.id)
			if not s.id in old: s.loose = 0.5 + 0.4 * leaf.get_children().filter(func(q): return q is Specimen and q.loose > 0.0).size()
	for way in [-1, 1]:
		var f := Fold.new("", Rect2(SPINE + Vector2(LEAF.x - 74 if way > 0 else -LEAF.x, LEAF.y - 74), Vector2(74, 74)))
		f.way = way
		f.pressed.connect(turn.bind(way))
		add_child(f)
		_corners.append(f)
	var front := Loupe.new()
	front.book = self
	add_child(front)
	_save(now)
	# It falls open at the page with something new on it.
	_spread = 0
	for leaf in _leaves:
		if leaf.get_children().any(func(q): return q is Specimen and q.loose > 0.0):
			@warning_ignore("integer_division")
			_spread = leaf.number / 2
			break
	_from = -1
	_show()

func turn(way: int) -> void:
	if _from >= 0 or _spread + way < 0 or (_spread + way) * 2 >= PAGES.size(): return
	_from = _spread
	_spread += way
	_t = 0.0
	game.sound.play("page")
	_show()

## What a controller can lean on: everything kept on these two pages, and the corners.
func pad_spots() -> Array[Rect2]:
	var out: Array[Rect2] = []
	if _from >= 0: return out
	for i in 2: for s in _leaves[_spread * 2 + i].get_children(): if s is Specimen and s.got: out.append(Pad.place(s))
	for f in _corners: if f.visible: out.append(Pad.place(f))
	return out

func _show() -> void:
	for leaf in _leaves:
		@warning_ignore("integer_division")
		var s := leaf.number / 2
		leaf.visible = s == _spread or s == _from
		leaf.scale.x = 1.0
		leaf.z_index = 0
		leaf.still = _from < 0
	for f in _corners: f.visible = _from < 0 and (_spread + f.way) * 2 in range(PAGES.size())

func _process(delta: float) -> void:
	if not is_visible_in_tree(): return
	if _from >= 0:
		_t = minf(1.0, _t + minf(delta, 0.05) / TURN)
		var k := smoothstep(0.0, 1.0, _t)
		var on := _spread > _from                 # turning on: the old right page folds up, the new left page comes down
		var up := _leaves[_from * 2 + (1 if on else 0)]
		var down := _leaves[_spread * 2 + (0 if on else 1)]
		up.scale.x = cos(minf(k, 0.5) * PI)
		down.scale.x = maxf(0.001, -cos(maxf(k, 0.5) * PI))
		up.visible = k < 0.5
		down.visible = k >= 0.5
		up.z_index = 1
		down.z_index = 1
		if _t >= 1.0:
			_from = -1
			_show()
	_hot = null
	if _from < 0:
		for i in 2:
			for s in _leaves[_spread * 2 + i].get_children(): if s is Specimen and s.got and s.is_hovered() and s.loose <= 0.0: _hot = s
	_big = move_toward(_big, 1.0 if _hot else 0.0, delta * 7.0)

func _unhandled_key_input(e: InputEvent) -> void:
	if not is_visible_in_tree() or not e.is_pressed(): return
	if e.keycode == KEY_RIGHT: turn(1)
	elif e.keycode == KEY_LEFT: turn(-1)

func _draw() -> void:
	# A blotter, and the book lying on it with its cloth showing round the pages.
	var green: Color = Look.NOTES[0].ink.darkened(0.42)
	draw_rect(Rect2(0, 0, 1280, 720), green)
	for i in 9: Look.weave(self, Vector2(0, 40 + i * 80), Vector2(1280, 40 + i * 80), 46.0, Color(Look.PAPER, 0.07), i * 1.7)
	draw_rect(Rect2(14, 14, 1252, 692), Color(Look.PAPER, 0.35), false, 1.5)
	var book := Rect2(SPINE - Vector2(LEAF.x + 12, 10), Vector2(LEAF.x * 2 + 24, LEAF.y + 20))
	Look.hatch(self, Look.shape_of(Rect2(book.position + Vector2(12, 14), book.size)), 0.7, Color(Look.INK, 0.8), 3.2, -0.5)
	draw_rect(book, Color("26302d"))
	draw_rect(book, Look.INK, false, 2.0)
	for i in 4:                                    # the other pages, underneath
		draw_rect(Rect2(SPINE.x - LEAF.x - 8 + i * 2, SPINE.y + 5 - i, LEAF.x * 2 + 16 - i * 4, LEAF.y), Look.PAPER_DARK if i % 2 else Look.PAPER)

static func _mounted() -> Array:
	var file := ConfigFile.new()
	return file.get_value("book", "in", []) if Records.path != "" and file.load(MOUNTED) == OK else []

static func _save(ids: Array) -> void:
	if Records.path == "": return
	var file := ConfigFile.new()
	file.set_value("book", "in", ids)
	file.save(MOUNTED)

## One side of a page.
class Leaf extends Control:
	var number := 0               # even is on the left
	var page := {}
	var still := true
	var _ids: Array = []

	func _init() -> void: mouse_filter = Control.MOUSE_FILTER_PASS

	func yours() -> bool: return page.has("rarity")

	func fill() -> Array:
		if yours(): _ids = PowerUps.YOURS.keys().filter(func(id): return PowerUps.YOURS[id].rarity == page.rarity)
		else: _ids = PowerUps.THEIRS.keys()
		if page.has("from"): _ids = _ids.slice(page.from, page.to)
		var out := []
		var rows := ceili(_ids.size() / 2.0)
		var across := 2
		var k := 0.52 if rows > 3 else 0.6
		if page.head == "Hundreds" or yours() and page.rarity == PowerUps.LEGENDARY:      # one above the other, with room round them
			across = 1
			rows = _ids.size()
			k = 0.94 if rows < 3 else 0.70
		elif yours() and rows > 4:                 # so many ones they go three across
			across = 3
			rows = ceili(_ids.size() / 3.0)
			k = 0.41
		var shape := Vector2(380, 214) * k if yours() else Vector2(240, 92)
		var step := (size.y - (72.0 if yours() else 60.0)) / rows if rows > 3 or across != 2 else (182.0 if rows > 2 else 214.0)
		for i in _ids.size():
			var s := Specimen.new()
			s.id = _ids[i]
			s.got = (Records.printed if yours() else Records.given).has(s.id)
			s.size = shape
			var out_from_spine := -10.0 if number % 2 == 0 else 10.0
			@warning_ignore("integer_division")
			var at := Vector2(size.x * 0.5 + out_from_spine, 60.0 + (i / across) * step + shape.y * 0.5)
			@warning_ignore("integer_division")
			var in_row := mini(across, _ids.size() - i / across * across)      # a short last row goes in the middle
			if across > 1: at.x += (i % across - (in_row - 1) * 0.5) * (shape.x + (28.0 if across == 2 else 17.0))
			else: at.y += (step - shape.y) * 0.5 - 8.0
			if not yours(): at.y -= 6.0
			s.position = at - shape * 0.5
			s.lean = 0.012 * ((s.id.hash() % 5) - 2) * (1.0 if yours() else 2.0)
			add_child(s)
			if not s.got and yours(): s.add_child(Watermark.new(s))
			out.append(s)
		return out

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		var brown := not yours()
		var black: bool = not brown and page.rarity == PowerUps.LEGENDARY
		var paper := Color("191d1f") if black else (Color("c39a66") if brown else Look.PAPER_LIGHT)
		var ink := Look.GOLD if black else Look.INK
		draw_rect(r, paper)
		if brown:                                  # the ribs in wrapping paper
			for i in 78: draw_line(Vector2(4 + i * 7.3, 0), Vector2(4 + i * 7.3, size.y), Color(Look.INK, 0.05), 1.0)
		# the paper dips where it goes into the spine
		var inner := size.x if number % 2 == 0 else 0.0
		var way := -1.0 if number % 2 == 0 else 1.0
		for i in 9: draw_line(Vector2(inner + way * (1 + i * 3.2), 0), Vector2(inner + way * (1 + i * 3.2), size.y), Color(Look.INK if not black else Color.BLACK, 0.42 - i * 0.045), 1.4)
		draw_rect(r, Look.INK, false, 1.5)
		var x := 32.0 if number % 2 == 0 else size.x - 32.0
		var side := 0 if number % 2 == 0 else 2
		if brown:
			if number % 2 == 0: Look.text(self, LetterView.HANDS["Lyle"], Vector2(x, 38), Story.UI.book_his, 30, Color("2a2622"), side)
			return
		Look.text(self, Look.title, Vector2(x, 42), page.head, 28, ink, side)
		var all := PowerUps.YOURS.keys().filter(func(id): return PowerUps.YOURS[id].rarity == page.rarity)
		var have := all.filter(func(id): return Records.printed.has(id)).size()
		if page.get("from", 0) == 0: Look.text(self, Look.hand, Vector2(size.x - x, 40), "%d of %d" % [have, all.size()], 18, Color(ink, 0.8), 2 - side)
		draw_line(Vector2(32, 50), Vector2(size.x - 32, 50), Color(ink, 0.6), 1.0)

## One thing kept in the book. It keeps its drawing until you lean on it.
class Specimen extends Ticket:
	var id := ""
	var got := false
	var lean := 0.0
	var loose := 0.0              # seconds until it's in its corners. New ones start with some
	var game: Node

	func yours() -> bool: return PowerUps.YOURS.has(id)
	func plate() -> Dictionary: return {"id": id, "strikes": PowerUps.info(id).rarity + 1, "done": true, "spoiled": 0.0, "thread": 1.0, "pop": 0.0, "signed": 1.0}
	func second() -> Color: return Look.NOTES[absi(id.hash()) % 5].ink

	func _process(delta: float) -> void:
		if not is_visible_in_tree(): return
		var was := _up
		if get_parent().still: _up = lerpf(_up, 1.0 if is_hovered() else 0.0, 1.0 - exp(-delta * 18.0))
		if loose > 0.0 and get_parent().still:
			loose -= delta
			if loose <= 0.0: game.sound.play("corner")
			queue_redraw()
		elif absf(was - _up) > 0.002: queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		if yours(): _draw_note(c)
		else: _draw_gift(c)

	func _draw_note(c: Vector2) -> void:
		var info := PowerUps.info(id)
		var black: bool = info.rarity == PowerUps.LEGENDARY
		var k := size.x / 380.0
		var r := Rect2(-size * 0.5, size)
		if got:
			var away := clampf(loose / 0.45, 0.0, 1.0)
			if loose > 0.45: return
			draw_set_transform(c + Vector2(26, -44) * away * away, lean + 0.14 * away, Vector2.ONE * k * (1.0 + 0.10 * away))
			Look.sharp = 2.0 * k * get_viewport().get_final_transform().get_scale().x
			NoteCard.face(self, Vector2(380, 214), plate(), 0, second(), 0.0, false, k)
			Look.sharp = 0.0
			if Records.kept_with.has(id): SpecimenBook.stamp(self, Transform2D(lean, Vector2.ONE * k, 0.0, c), id)
		else:
			draw_set_transform(c, lean)
			Look.outline(self, Look.shape_of(r), Color(Look.GOLD, 0.35) if black else Color("d9c9a4"), 1.0)
		draw_set_transform(c, lean)
		var said := ""
		if got: said = Story.UI.printed_once if Records.printed[id] == 1 else Story.UI.printed % Records.printed[id]
		elif info.has("of"): said = " + ".join((info.of as Array).map(func(h): return PowerUps.info(h).name if Records.printed.has(h) else "?"))
		elif _up > 0.4: said = Story.UI.book_empty
		if said != "":
			draw_set_transform(c)
			Look.text(self, Look.hand, Vector2(0, r.end.y + 20), said, 15, Look.GOLD if black else Look.INK, 1)
			draw_set_transform(c, lean)
		var tab := Look.GOLD_DARK if black else Color("26302d")
		for q in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var p: Vector2 = r.size * 0.5 * q + q * 3.0
			var bite := PackedVector2Array([p, p - Vector2(q.x * 24, 0), p - Vector2(0, q.y * 24)])
			draw_colored_polygon(bite, tab)
			Look.outline(self, bite, Look.INK if not black else Look.GOLD, 1.0)
		draw_set_transform(Vector2.ZERO)

	func _draw_gift(c: Vector2) -> void:
		var r := Rect2(-size * 0.5, size)
		draw_set_transform(c, lean)
		if not got:
			# The paper's a little paler where something of that shape would go.
			draw_colored_polygon(GiftCard.outline_of(r.grow(-5.0), id), Color(1.0, 0.95, 0.84, 0.09 + 0.025 * (id.hash() % 4)))
		elif loose <= 0.45:
			var away := clampf(loose / 0.45, 0.0, 1.0)
			draw_set_transform(c + Vector2(20, -34) * away * away, lean + 0.12 * away)
			GiftCard.face(self, r, id, 0, 1.0, true)
			if loose <= 0.0: _stick(c)
		draw_set_transform(Vector2.ZERO)

	## Stuck in with whatever was in the drawer: tape, more tape, or a pin.
	func _stick(c: Vector2) -> void:
		var dice := RandomNumberGenerator.new()
		dice.seed = id.hash() * 7
		var corner := func(side: float) -> Vector2: return c + Vector2(size.x * side * dice.randf_range(0.34, 0.47), -size.y * dice.randf_range(0.40, 0.52))
		match absi(id.hash() / 3) % 5:
			0: _tape(corner.call(1.0), dice.randf_range(0.3, 0.8), dice)
			1: _tape(corner.call(-1.0), dice.randf_range(-0.9, -0.35), dice)
			2:
				_tape(corner.call(-1.0), dice.randf_range(-0.9, -0.5), dice)
				_tape(corner.call(1.0), dice.randf_range(0.5, 1.0), dice)
			3: _tape(c + Vector2(dice.randf_range(-40, 40), -size.y * 0.48), dice.randf_range(-0.12, 0.12) + PI * 0.5, dice)
			4:
				draw_set_transform(Vector2.ZERO)
				var pin := c + Vector2(dice.randf_range(-14, 14), -size.y * 0.5 + 9.0)
				draw_line(pin + Vector2(2, 3), pin + Vector2(11, 15), Color(Look.INK, 0.4), 2.5, true)
				draw_circle(pin, 6.5, Look.INK, true, -1.0, true)
				draw_circle(pin, 5.0, Look.OXBLOOD.lightened(0.15), true, -1.0, true)
				draw_circle(pin - Vector2(1.6, 1.6), 1.5, Look.PAPER_LIGHT, true, -1.0, true)

	func _tape(at: Vector2, turn: float, dice: RandomNumberGenerator) -> void:
		draw_set_transform(at, turn)
		var long := dice.randf_range(17.0, 34.0)
		var old := dice.randf() < 0.35
		var strip := PackedVector2Array()
		for i in 6: strip.append(Vector2(-long + (dice.randf_range(0.0, 3.5) if i % 2 else 0.0), -9.0 + i * 3.6))      # torn, not cut
		for i in 6: strip.append(Vector2(long - (dice.randf_range(0.0, 3.5) if i % 2 else 0.0), 9.0 - i * 3.6))
		draw_colored_polygon(strip, Color("d9a94e", 0.66) if old else Color("fff3cf", 0.58))
		for i in dice.randi_range(1, 3): draw_line(Vector2(dice.randf_range(-long, long) * 0.8, -9), Vector2(dice.randf_range(-long, long) * 0.8, 9), Color(1, 1, 1, 0.25), 1.0)

## What's in the paper where a note will go: what it's worth, and the shape of the picture. Not what it does.
class Watermark extends Control:
	var of: Specimen
	func _init(s: Specimen) -> void:
		of = s
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/watermark.gdshader")
		var rarity: int = PowerUps.info(s.id).rarity
		m.set_shader_parameter("mark", Color(Look.GOLD, 0.34) if rarity == PowerUps.LEGENDARY else Color("cbb98f"))
		material = m
	func _draw() -> void:
		var worth: String = NoteCard.WORTH[PowerUps.info(of.id).rarity]
		draw_set_transform(of.size * 0.5, of.lean, Vector2.ONE * of.size.x / 380.0)
		var pic := NoteCard.pic_at(Vector2(380, 214))
		Look.outline(self, Look.round_shape(pic, Vector2(51, 60), 44), Look.INK, 2.0)
		Vignettes.big(self, of.id, pic, 80.0)
		Look.text(self, Look.title, Vector2(70, 34), worth, [110, 110, 84, 66, 84][PowerUps.info(of.id).rarity], Look.INK, 1)

## The rubber stamp on a note you were holding when you kept him to the end.
static func stamp(ci: CanvasItem, note: Transform2D, id: String) -> void:
	var words: String = Story.UI.kept_with
	var w := Look.wide(Look.number, words, 21) + 22.0
	ci.draw_set_transform_matrix(note * Transform2D([-0.21, 0.07, -0.09, -0.30][id.hash() % 4], [Vector2(-84, 62), Vector2(-70, -78), Vector2(-88, 70), Vector2(-78, 48)][id.hash() % 4]))
	ci.draw_rect(Rect2(-w * 0.5, -19, w, 38), Color(Look.PAPER_LIGHT, 0.75))
	ci.draw_rect(Rect2(-w * 0.5, -19, w, 38), Look.OXBLOOD, false, 3.0)
	Look.text(ci, Look.number, Vector2(0, 7), words, 21, Look.OXBLOOD, 1)

## The bottom corner of a page, already lifting.
class Fold extends Ticket:
	var way := 1
	func _draw() -> void:
		var far := 40.0 + 22.0 * _up
		var c := Vector2(size.x if way > 0 else 0.0, size.y)
		var a := c - Vector2(way * far, 0)
		var b := c - Vector2(0, far)
		draw_colored_polygon(PackedVector2Array([c, a, b]), Look.PAPER_DARK)
		var tip := c - Vector2(way * far * 0.86, far * 0.86)
		draw_colored_polygon(PackedVector2Array([a, b, tip]), Look.PAPER)
		Look.outline(self, PackedVector2Array([a, b, tip]), Look.INK, 1.5)

## What you're leaning on, held up over the other page at full size.
class Loupe extends Control:
	var book: SpecimenBook
	var _last: Specimen
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		z_index = 5
	func _process(_delta: float) -> void:
		if book._hot: _last = book._hot
		visible = book._big > 0.0 and is_instance_valid(_last)
		if visible: queue_redraw()
	func _draw() -> void:
		if not is_instance_valid(_last): return
		var k := smoothstep(0.0, 1.0, book._big)
		var left: bool = _last.get_parent().number % 2 == 0
		var home: Vector2 = _last.global_position - book.global_position + _last.size * 0.5
		var at := home.lerp(SPINE + Vector2(LEAF.x * (0.5 if left else -0.5), LEAF.y * 0.5), k)
		if _last.yours():
			var big := lerpf(_last.size.x / 380.0, 1.32, k)
			draw_set_transform(at, _last.lean * (1.0 - k), Vector2.ONE * big)
			NoteCard.face(self, Vector2(380, 214), _last.plate(), 0, _last.second(), 0.0, true)
			if Records.kept_with.has(_last.id): SpecimenBook.stamp(self, Transform2D(0.0, Vector2.ONE * big, 0.0, at), _last.id)
		else:
			draw_set_transform(at, _last.lean * (1.0 - k), Vector2.ONE * lerpf(0.9, 1.6, k))
			GiftCard.face(self, Rect2(-136, -74, 272, 148), _last.id, 0, 1.0)
		draw_set_transform(Vector2.ZERO)
