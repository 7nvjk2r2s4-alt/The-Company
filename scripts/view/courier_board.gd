class_name CourierBoard
extends Control
## All nine couriers, three by three: how well off his family is goes across, and how ambitious he is goes down.
## Retiring one gets him stamped, and opens the ones beside him and below him. This is where you choose who he is.

signal chosen(wealth: int, ambition: int)
signal closed

const GRID := Rect2(236, 158, 972, 462)
const GAP := 12.0
const CARD := Vector2(316, 146)
const FACE := Vector2(96, 119)
const STAMPS_AT := 0.9            # seconds before a new one gets his stamp...
const OPENS_AT := 1.9             # ...and before that opens anybody else

var game: Node
var him := false                  # you're choosing who to be, so they're all open
var _cards: Array = []
var _back: Ticket
var _at := 0                      # the one you're on, by mouse or by keys
var _fresh := -1                  # the one who's just retired, or -1
var _t := 0.0
var _sitter := Sitter.new()
var _gone := false                # you've chosen, and the page is on its way up

func _init() -> void:
	size = Vector2(1280, 720)
	mouse_filter = Control.MOUSE_FILTER_PASS
	add_to_group("pad")
	add_child(_sitter)
	for a in 3: for w in 3:
		var c := Card.new()
		c.wealth = w
		c.ambition = a
		c.size = CARD
		c.pivot_offset = CARD * 0.5
		c.position = GRID.position + Vector2(w, a) * (CARD + Vector2(GAP, GAP))
		c.pressed.connect(func(): _pick(c))
		c.mouse_entered.connect(func(): if c.open: _at = _cards.find(c))
		add_child(c)
		_cards.append(c)
	_back = Ticket.new(Story.UI.back, Rect2(1088, 640, 120, 40))
	_back.flat_style = true
	_back.pale = true
	_back.size_big = 24
	_back.pressed.connect(func(): closed.emit())
	add_child(_back)

## `fresh` is whoever has just retired for the first time, as a Defs.courier() number.
func open(as_him := false, fresh := -1) -> void:
	him = as_him
	_fresh = fresh
	_t = 0.0
	_gone = false
	for c in _cards:
		c.him = him
		c.mine = Defs.courier(c.wealth, c.ambition)
		c.stamped = not him and Records.retired.has(c.mine) and c.mine != fresh      # being him isn't about retiring anybody
		c.since = 9.0
		c.open = him or c.stamped or c.mine == fresh or _was_open(c.wealth, c.ambition)
		c.disabled = not c.open
		_sitter.want(c.wealth, c.ambition, c.stamped)
		if c.mine == fresh: _sitter.want(c.wealth, c.ambition, true)
	# start on the next one worth doing: the weakest that's open and hasn't been retired
	var best := 99
	for i in _cards.size():
		var c: Card = _cards[i]
		if c.stamped or not (him or Records.is_open(c.wealth, c.ambition)) or c.mine == fresh: continue
		if c.wealth + c.ambition < best:
			best = c.wealth + c.ambition
			_at = i

## Whether he could be picked before the one who's just been stamped was.
func _was_open(w: int, a: int) -> bool:
	if _fresh < 0: return Records.is_open(w, a)
	var all := Records.retired
	Records.retired = all.filter(func(n): return n != _fresh)
	var yes := Records.is_open(w, a)
	Records.retired = all
	return yes

func settled() -> bool: return _fresh < 0 or _t > OPENS_AT + 0.3

func pad_spots() -> Array:
	if _gone or not is_visible_in_tree() or not settled(): return []
	return _cards.filter(func(c): return c.open).map(func(c): return c.get_global_rect()) + [_back.get_global_rect()]

func _pick(c: Card) -> void:
	if _gone or not settled() or not c.open: return
	_gone = true
	game.sound.play("press_1", -4.0)
	chosen.emit(c.wealth, c.ambition)

func _process(delta: float) -> void:
	if not is_visible_in_tree(): return
	var was := _t
	_t += minf(delta, 0.05)
	for c in _cards:
		c.since += delta
		c.on = _cards[_at] == c and c.open and settled()
		c.face = _sitter.face(c.wealth, c.ambition, c.stamped)
		if _fresh >= 0 and c.mine == _fresh and was < STAMPS_AT and _t >= STAMPS_AT:
			c.stamped = true
			c.since = 0.0
			game.sound.play("press_2", -1.0)
			game.sound.play("slam", -8.0)
		if _fresh >= 0 and was < OPENS_AT and _t >= OPENS_AT and not c.open and Records.is_open(c.wealth, c.ambition):
			c.open = true
			c.disabled = false
			c.since = 0.0
			game.sound.play("lock", -3.0)
	if _fresh >= 0 and Records.job_done() and was < OPENS_AT and _t >= OPENS_AT: game.sound.play("epic", -3.0)
	queue_redraw()

func _input(e: InputEvent) -> void:
	if _gone or not is_visible_in_tree() or not (e is InputEventKey and e.pressed): return
	var go: Vector2i = {KEY_LEFT: Vector2i(-1, 0), KEY_RIGHT: Vector2i(1, 0), KEY_UP: Vector2i(0, -1), KEY_DOWN: Vector2i(0, 1)}.get(e.keycode, Vector2i.ZERO)
	if go != Vector2i.ZERO:
		# on to the next one that way that you can have, past any that are locked
		@warning_ignore("integer_division")
		var to := Vector2i(_at % 3, _at / 3) + go
		while to.x in [0, 1, 2] and to.y in [0, 1, 2]:
			if _cards[to.y * 3 + to.x].open:
				_at = to.y * 3 + to.x
				game.sound.play("tick", -8.0)
				break
			to += go
	elif e.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE] and not e.echo: _pick(_cards[_at])
	else: return
	get_viewport().set_input_as_handled()

func _draw() -> void:
	var ink := Look.pale(0)
	Deco.burst(self, Vector2(640, 760), 120.0, 900.0, 48, Color(ink, 0.05), PI, TAU)
	Deco.frame(self, Rect2(20, 20, 1240, 680), ink)
	Look.text(self, Look.sign, Vector2(78, 78), Story.UI.board_him if him else Story.UI.board, 42, Look.PAPER_LIGHT)
	var n := Records.retired.size() - (1 if _fresh >= 0 and _t < STAMPS_AT else 0)
	Look.text(self, Look.hand, Vector2(1208, 72), Story.UI.board_all if him else Story.UI.board_count % n, 20, Look.PAPER_LIGHT, 2)
	# the two scales, each with an arrow along it
	for way in [[Story.UI.board_wealth, Vector2(60, 110), Vector2.RIGHT], [Story.UI.board_ambition, Vector2(60, 138), Vector2.DOWN]]:
		Look.text(self, Look.head, way[1], way[0], 16, Color(ink, 0.9))
		var w := Look.wide(Look.head, way[0], 16)
		var a: Vector2 = way[1] + Vector2(w + 9.0, -5.0) if way[2] == Vector2.RIGHT else way[1] + Vector2(w + 13.0, -11.0)
		var b: Vector2 = Vector2(222, a.y) if way[2] == Vector2.RIGHT else a + Vector2(0, 18)
		draw_line(a, b, Color(ink, 0.9), 1.5, true)
		for side in [-1.0, 1.0]: draw_line(b, b - way[2] * 6.0 + way[2].orthogonal() * 4.0 * side, Color(ink, 0.9), 1.5, true)
	for i in 3:
		var x := GRID.position.x + i * (CARD.x + GAP) + CARD.x * 0.5
		Look.text(self, Look.head, Vector2(x, 109), Defs.WEALTH[i].name, 20, Look.PAPER_LIGHT, 1)
		var does := Look.lines(Look.hand, Defs.WEALTH[i].does, 15, CARD.x - 30.0)
		for k in does.size(): Look.text(self, Look.hand, Vector2(x, 129 + k * 18), does[k], 15, ink, 1)
		var y := GRID.position.y + i * (CARD.y + GAP) + 66.0
		Look.text(self, Look.head, Vector2(60, y), Defs.AMBITION[i].name, 22, Look.PAPER_LIGHT)
		Look.block(self, Look.hand, Vector2(60, y + 24), Defs.AMBITION[i].does, 160, 15, ink)
	# what it's all for
	var job := Records.job_done() and (_fresh < 0 or _t > OPENS_AT)
	var words: String = Story.UI.board_done if job else Story.UI.board_next
	if him: words = Story.UI.board_play
	_padlock_or_not(Vector2(250, 660), not job and not him)
	Look.text(self, Look.hand, Vector2(276 if not him else 240, 667), words, 18, Look.PAPER_LIGHT if job else ink)

func _padlock_or_not(c: Vector2, locked: bool) -> void:
	if him: return
	Look.padlock(self, c, 24.0, Look.pale(0) if locked else Look.GOLD)

## One of the nine, on a card of his own.
class Card extends Ticket:
	var wealth := 0
	var ambition := 0
	var mine := 0
	var open := true
	var stamped := false
	var him := false
	var since := 9.0              # since he was stamped, or opened
	var face: Texture2D
	var _pic := TextureRect.new()

	func _ready() -> void:
		_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_pic.position = Vector2(12, 13)
		_pic.size = FACE
		_pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/oval.gdshader")
		m.set_shader_parameter("ink", Look.NOTES[[0, 2, 4][wealth]].ink)
		_pic.material = m
		add_child(_pic)
		_pic.show_behind_parent = false
		var over := Control.new()                 # his stamp goes over his face
		over.mouse_filter = Control.MOUSE_FILTER_IGNORE
		over.size = size
		over.draw.connect(func(): _draw_over(over))
		add_child(over)

	func _process(delta: float) -> void:
		super(delta)
		_pic.texture = face
		_pic.visible = face != null
		var lift := maxf(_up, 1.0 if on else 0.0)
		scale = Vector2.ONE * (1.0 + 0.02 * lift + (0.05 * exp(-since * 9.0) if since < 1.0 else 0.0))
		z_index = 1 if on else 0
		modulate = Color.WHITE if open else Color(0.45, 0.49, 0.48)
		for c in get_children(): c.queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		Look.slip(self, r, Look.INK, Look.PAPER if stamped else Look.PAPER_LIGHT, 5.0 if open else 0.0)
		if on: draw_rect(r.grow(3.0), Look.GOLD, false, 3.0)
		var oval := Look.round_shape(Vector2(12, 13) + FACE * 0.5, FACE * 0.5 + Vector2(3, 3), 40)
		if face == null: Look.fill(self, oval, Look.PAPER_DARK)
		Look.outline(self, oval, Look.INK, 2.0)
		var x := 124.0
		var right := size.x - 14.0
		var ink := Look.INK
		Look.text(self, Look.hand, Vector2(x, 29), Defs.WEALTH[wealth].name, 17, ink)
		Look.text(self, Look.number, Vector2(x, 52), Defs.AMBITION[ambition].name, 22, ink)
		draw_line(Vector2(x, 62), Vector2(right, 62), Color(ink, 0.5), 1.0)
		var w: Dictionary = Defs.WEALTH[wealth]
		var faster := roundi((Defs.AMBITION[ambition].speed - 1.0) * 100.0)
		var rows := [[Story.UI.board_paid, str(Defs.WAGE * w.start), true], [Story.UI.board_walks, Story.UI.board_normal if faster == 0 else Story.UI.board_faster % faster, false],
			[Story.UI.board_doors, Story.UI.board_door_how[ambition], false], [Story.UI.board_its if him else Story.UI.board_yours, str(Defs.BUDGET[wealth][ambition]), true]]
		for i in 4:
			var y := 79.0 + i * 18.5
			Look.text(self, Look.body, Vector2(x, y), rows[i][0], 15, ink)
			Look.text(self, Look.number if rows[i][2] else Look.head, Vector2(right, y), rows[i][1], 17 if rows[i][2] else 15, ink, 2)
			if rows[i][2]: Look.coin(self, Vector2(right - Look.wide(Look.number, rows[i][1], 17) - 11, y - 5.5), 6.5)

	func _draw_over(on_top: Control) -> void:
		if not open or since < 0.5 and not stamped:
			var gone := clampf(since * 2.0, 0.0, 1.0) if open else 0.0
			var at := Vector2(12, 13) + FACE * 0.5 + Vector2(0, 50.0 * gone * gone)
			Look.disc(on_top, at + Vector2(0, 2), 25.0, Color(Look.INK, 0.75 * (1.0 - gone)))
			Look.padlock(on_top, at, 32.0, Color(Look.PAPER_LIGHT, 1.0 - gone))
		if not stamped: return
		var k := clampf(since * 7.0, 0.0, 1.0)
		on_top.draw_set_transform(Vector2(size.x * 0.635, size.y * 0.69), -0.11, Vector2.ONE * lerpf(2.6, 1.0, k * k))
		var words: String = Story.UI.board_stamp
		var w := Look.wide(Look.number, words, 34) + 24.0
		var red := Color(Look.OXBLOOD, 0.88 * k)
		on_top.draw_rect(Rect2(-w * 0.5, -24, w, 46), Color(Look.PAPER, 0.72 * k))
		for g in [0.0, 5.0]: on_top.draw_rect(Rect2(-w * 0.5, -24, w, 46).grow(-g), red, false, 3.0 if g == 0.0 else 1.2)
		Look.text(on_top, Look.number, Vector2(0, 11), words, 34, red, 1)
		on_top.draw_set_transform(Vector2.ZERO)

## He sits for all nine, one after another, and each picture's kept. It's the same man every time: what changes
## is what he's wearing and the look on his face. Once he's retired his picture is him at 70, all in ink.
class Sitter extends SubViewport:
	static var _faces := {}
	var _queue: Array = []
	var _wait := 0
	var _him: Courier3D
	var _hat := Node3D.new()
	var _tie := Node3D.new()
	var _bow := Node3D.new()

	func _init() -> void:
		size = Vector2i(FACE * 3.0)
		own_world_3d = true
		transparent_bg = true
		msaa_3d = Viewport.MSAA_4X
		render_target_update_mode = SubViewport.UPDATE_DISABLED

	func want(w: int, a: int, old: bool) -> void:
		var key := [w, a, old]
		if not _faces.has(key) and not _queue.has(key): _queue.append(key)
	func face(w: int, a: int, old: bool) -> Texture2D: return _faces.get([w, a, old], _faces.get([w, a, not old]))

	func _set_up() -> void:
		var sun := DirectionalLight3D.new()
		sun.light_specular = 0.0
		sun.shadow_enabled = true
		sun.directional_shadow_max_distance = 6.0
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL      # or he\'s drawn four more times for it
		add_child(sun)
		sun.look_at_from_position(Vector3(-3, 5, 5), Vector3.ZERO)
		_him = Courier3D.new()
		_him.seated = true
		add_child(_him)
		_him.rotation.y = -0.45
		var cam := Camera3D.new()
		cam.fov = 20.0
		cam.near = 0.5
		add_child(cam)
		cam.look_at_from_position(Vector3(0, 1.84, 4.1), Vector3(0, 1.68, 0))
		var head: Node3D = _him._joints.neck
		head.add_child(_hat)
		_hat.position = Vector3(0, 0.40, -0.01)
		_hat.rotation = Vector3(-0.12, 0, 0.10)
		Kit.cyl(_hat, 0.30, 0.025, Vector3.ZERO, Kit.paint(Color("e9d9a6")))
		Kit.cyl(_hat, 0.19, 0.12, Vector3(0, 0.07, 0), Kit.paint(Color("e9d9a6")))
		Kit.cyl(_hat, 0.195, 0.05, Vector3(0, 0.045, 0), Kit.paint(Color("35506b")))
		var chest: Node3D = _him._joints.torso
		chest.add_child(_tie)
		chest.add_child(_bow)
		var throat: Vector3 = head.position      # a shirt and tie for the one, and a bow tie for the other
		for s in [-1.0, 1.0]:
			Kit.box(_tie, Vector3(0.11, 0.07, 0.03), throat + Vector3(0.055 * s, -0.045, 0.20), Kit.paint(Look.PAPER_LIGHT)).rotation = Vector3(-0.3, 0.35 * s, -0.55 * s)
			Kit.cyl(_bow, 0.012, 0.10, throat + Vector3(0.055 * s, -0.05, 0.225), Kit.paint(Look.GOLD), 0.05).rotation = Vector3(0, 0, -PI * 0.5 * s)
		Kit.box(_tie, Vector3(0.06, 0.05, 0.03), throat + Vector3(0, -0.075, 0.225), Kit.paint(Color("35506b")))
		Kit.box(_tie, Vector3(0.075, 0.24, 0.02), throat + Vector3(0, -0.215, 0.235), Kit.paint(Color("35506b"))).rotation.x = -0.12
		Kit.ball(_bow, 0.022, throat + Vector3(0, -0.05, 0.235), Kit.paint(Look.GOLD_DARK))

	func _process(_delta: float) -> void:
		if _queue.is_empty() or DisplayServer.get_name() == "headless": return
		if _him == null: _set_up()
		if _wait == 0:
			_sit(_queue[0])
			render_target_update_mode = SubViewport.UPDATE_ONCE
		_wait += 1
		if _wait < 3: return
		_wait = 0
		var shot := get_texture().get_image()
		shot.generate_mipmaps()
		_faces[_queue.pop_front()] = ImageTexture.create_from_image(shot)

	func _sit(who: Array) -> void:
		_him.pure = who[2]
		_him.age = 70.0 if who[2] else 22.0
		_hat.visible = who[0] == 2
		_tie.visible = who[0] == 1
		_bow.visible = who[0] == 2
		_him.mood = ["calm", "calm", "glad"][who[1]]
		_him.glance = [0.0, 0.0, 0.25][who[1]]
		_him._blink = 1.0
		_him.pose(null, 0, 0.0, 0.0, 0.0, 0.0)
		var j: Dictionary = _him._joints
		match who[1]:
			0:                # his eyelids are nearly down, and so's his head
				j.neck.rotation += Vector3(0.10, 0, 0.16)
				for s in ["L", "R"]: j["eye" + s].scale.y = 0.45
			1:                # eyebrows down, and leaning into it
				j.torso.rotation.x += 0.10
				for s in ["L", "R"]:
					j["brow" + s].rotation.z = 0.34 * (1.0 if s == "L" else -1.0)
					j["brow" + s].position.y -= 0.022
			2: j.neck.rotation += Vector3(-0.24, 0, -0.10)      # looking at something over your head
		_him._move_bones()
