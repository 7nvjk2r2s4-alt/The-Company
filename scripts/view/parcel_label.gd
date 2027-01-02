class_name ParcelLabel
extends Control
## The label on a parcel, tied to it with string. Everything has stopped while he reads it: what it is, what it does, what
## it costs, and two places to put a mark. If you're him, you make it. If you aren't, you watch the pencil.

const AT := Vector2(624, 572)
const SIZE := Vector2(660, 204)
const KRAFT := Color("dcbd8c")
const SAID := Vector2(232, -46)      # the middle of the upper answer, from the middle of the label
const APART := 74.0
const BOX := Vector2(164, 62)
const LANDS := 0.30                  # seconds before the end that the pencil stops wandering

var game: Node
var hot := -1                        # the answer the mouse is on: 0 buys it, 1 leaves it
var _it := {}                        # {id, price, n, has}
var _up := 0.0                       # how much of it has come up
var _t := 0.0
var _said := {}                      # how it ended, once it has
var _gone := 0.0
var _string := Vector2.ZERO
var _taps := 0                       # how many times the pencil has changed its mind
static var _read_one := false        # the first one stays up a little longer, because everybody reads slower once

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false

func show_it(e: Dictionary, has: int) -> void:
	_it = {"id": e.id, "price": e.price, "n": e.n, "has": has}
	_up = 0.0; _t = 0.0; _gone = 0.0; _taps = 0
	_said = {}
	visible = true

func settle(e: Dictionary) -> void: _said = e
func drop() -> void:
	visible = false
	_it = {}

func answer_at(i: int) -> Rect2: return Rect2(AT + SAID + Vector2(0, APART * i) - BOX * 0.5, BOX)

## The answer a click here would give, or -1.
func answer(p: Vector2) -> int:
	for i in 2: if answer_at(i).grow(5.0).has_point(p): return i
	return -1

func _process(delta: float) -> void:
	if _it.is_empty():
		var found: bool = game.phase == game.Phase.BUILD and game.view.looking_at >= 0 and not game.front.visible
		if found or visible: queue_redraw()
		visible = found
		return
	if game.sim == null or game.phase != game.Phase.WATCH:
		drop()
		return
	visible = not game.front.visible
	if game.paused or game.front.visible: return
	var dt := minf(delta, 0.05)
	var quick: float = game.speed
	_up = minf(1.0, _up + dt * 5.5 * sqrt(quick))
	_t += dt
	hot = -1 if game.pad.active or not game.at_box() else answer(get_local_mouse_position())
	if not _said.is_empty():
		# If it was you who said so you know what you said. Otherwise it stays up long enough to read why, and he's off already.
		_gone += dt * (4.5 if game.playing_him() else (0.75 if _read_one else 0.5)) * quick
		if _gone >= 1.0:
			_read_one = true
			drop()
			return
	var box: Variant = game.view.parcel_point(game.sim.cell)
	if box != null: _string = box
	queue_redraw()

func _draw() -> void:
	if _it.is_empty():
		for p in game.run.parcels: if game.view and p.cell == game.view.looking_at: _ticket(game.view.parcel_point(p.cell), p)
		return
	var fall := 1.0 - pow(1.0 - _up, 3.0) - smoothstep(0.82, 1.0, _gone)
	var mid := AT + Vector2(0, 260.0 * (1.0 - fall))
	if _said.is_empty(): draw_rect(Rect2(0, 0, 1280, 720), Color(Look.NIGHT, 0.16 * _up))
	if _said.is_empty(): ForkSign.stopped(self)
	# The string, from the hole in the label to the box it's tied to.
	var eye := mid + Vector2(-SIZE.x * 0.5 + 26, 0)
	if _string != Vector2.ZERO and _said.is_empty():
		var line := PackedVector2Array()
		var sag := Vector2(minf(eye.x, _string.x) - 46.0, eye.y - 30.0)
		for i in 21: line.append(eye.bezier_interpolate(sag, _string + Vector2(-30, 46), _string, i / 20.0))
		draw_polyline(line, Look.INK, 5.0, true)
		draw_polyline(line, Look.PAPER_LIGHT, 2.2, true)
	draw_set_transform(mid)
	var r := Rect2(-SIZE * 0.5, SIZE)
	var c := 34.0
	var tag := PackedVector2Array([Vector2(r.position.x + c, r.position.y), Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x + c, r.end.y), Vector2(r.position.x, r.end.y - c), Vector2(r.position.x, r.position.y + c)])
	var under := PackedVector2Array()
	for p in tag: under.append(p + Vector2(7, 9))
	Look.fill(self, under, Color(Look.INK, 0.5))
	Look.fill(self, tag, KRAFT)
	Look.outline(self, tag, Look.INK, 2.5)
	Look.disc(self, Vector2(r.position.x + 26, 0), 15.0, Look.OXBLOOD)
	Look.disc(self, Vector2(r.position.x + 26, 0), 7.0, Look.INK)
	# Whose it is, and what.
	var x := -222.0
	Look.text(self, Look.sign, Vector2(x, -58), Parcels.SHOP.to_upper(), 36, Look.INK, 1)
	ParcelBox.print_frown(self, Vector2(x, -50), 88.0, Look.INK)
	ParcelBox.picture(self, _it.id, Vector2(x, 44), 92.0)
	draw_line(Vector2(-154, -82), Vector2(-154, 82), Look.INK, 1.5)
	draw_line(Vector2(138, -82), Vector2(138, 82), Look.INK, 1.5)
	Look.text(self, Look.number, Vector2(-138, -61), Parcels.info(_it.id).name, _fits(Parcels.info(_it.id).name), Look.INK)
	Look.block(self, Look.close, Vector2(-138, -34), Parcels.text(_it.id, _it.n), 270.0, 18, Look.INK)
	var can: bool = _it.has > _it.price
	Look.coin(self, Vector2(-124, 47), 13.0)
	Look.text(self, Look.number, Vector2(-103, 57), Story.UI.box_price % _it.price, 27, Look.INK if can else Look.OXBLOOD)
	var note: String = Story.UI.box_has % (_it.has - _it.price) if can else Story.UI.box_only % _it.has
	if not _said.is_empty() and not game.playing_him(): note = _said.why
	Look.text(self, Look.hand, Vector2(-138, 84), note, 18, Look.INK)
	if can: _answers()
	else: _short()
	draw_set_transform(Vector2.ZERO)

static func _fits(s: String) -> int:
	var size := 29
	while Look.wide(Look.number, s, size) > 264.0: size -= 1
	return size

func _answers() -> void:
	var yours: bool = game.playing_him()
	for i in 2:
		var r := Rect2(SAID + Vector2(0, APART * i) - BOX * 0.5, BOX)
		var chosen: bool = not _said.is_empty() and _said.bought == (i == 0)
		if yours: Look.slip(self, r, Look.INK, Look.GOLD if hot == i or chosen else Look.PAPER_LIGHT, 4.0)
		var tick := Rect2(r.position.x + (12 if yours else 2), r.get_center().y - 15, 30, 30)
		if not yours: draw_rect(tick, Look.PAPER_LIGHT)
		if not yours or chosen: draw_rect(tick, Look.INK, false, 2.5)
		elif game.pad.active: Pad.glyph(self, tick.get_center(), "A" if i == 0 else "B")
		else: ForkSign.arrow(self, tick.get_center(), 12.0, Vector2.UP if i == 0 else Vector2.DOWN, Look.INK)
		Look.text(self, Look.number, Vector2(tick.end.x + 10, r.get_center().y + 8), Story.UI.box_buy if i == 0 else Story.UI.box_leave, 22, Look.INK)
		if chosen: Look.thread(self, PackedVector2Array([tick.position + Vector2(4, 14), tick.position + Vector2(13, 25), tick.position + Vector2(33, -7)]), Look.COURIER, 5.5)
	if not yours: _pencil()

## It goes from one to the other and back while he thinks about it, slower each time, and then it comes down.
func _pencil() -> void:
	var tip := SAID + Vector2(-BOX.x * 0.5 + 17, 0)
	var two := Vector2(0, APART)
	var where := 1.0
	var high := 1.0
	if _said.is_empty():
		var p: Dictionary = game.sim.parcel
		if p.is_empty(): return
		var k := clampf(p.t / (p.long - LANDS), 0.0, 1.0)
		var turn := 9.5 * pow(k, 0.7) + 0.6
		where = 0.5 + 0.5 * sin(turn) * (1.0 - 0.35 * k)
		if floori(turn / PI + 0.5) > _taps:               # it touches the card each time it turns back
			_taps = floori(turn / PI + 0.5)
			if p.t > 0.25: game.sound.play("pencil")
		if _taps < 99 and p.t > p.long - 0.18:            # and the mark's made just before his coins are down
			_taps = 99
			game.sound.play("pencil_tick")
		var down := smoothstep(0.0, 1.0, clampf((p.t - p.long + LANDS) / LANDS, 0.0, 1.0))
		where = lerpf(where, 0.0 if p.will else 1.0, down)
		high = (1.0 - down) * (1.0 - 0.9 * pow(absf(sin(turn)), 14.0))
	else:
		where = 0.0 if _said.bought else 1.0
		high = clampf(_gone * 6.0, 0.0, 6.0)
		if high > 2.5: return
	tip += two * where + Vector2(14, -20) * high + Vector2(0, 4)
	var way := Vector2(0.80, -0.60)
	var w := way.orthogonal() * 6.5
	var cone := PackedVector2Array([tip, tip + way * 17.0 + w, tip + way * 17.0 - w])
	Look.fill(self, cone, Look.PAPER_LIGHT)
	Look.outline(self, cone, Look.INK, 1.5)
	Look.fill(self, PackedVector2Array([tip, tip + way * 7.0 + w * 0.4, tip + way * 7.0 - w * 0.4]), Look.INK)
	var wood := PackedVector2Array([tip + way * 17.0 + w, tip + way * 104.0 + w, tip + way * 104.0 - w, tip + way * 17.0 - w])
	Look.fill(self, wood, Look.COURIER)
	Look.outline(self, wood, Look.INK, 2.0)
	draw_line(tip + way * 17.0, tip + way * 104.0, Color(Look.INK, 0.5), 1.5, true)

## He hasn't got it. It says by how much, and there's nothing to decide.
func _short() -> void:
	var words: String = Story.UI.box_short % (maxi(1, _it.price - _it.has))
	var k := clampf((_t * float(game.speed) - 0.22) * 7.0, 0.0, 1.0)
	if k <= 0.0: return
	var size := 34
	var w := Look.wide(Look.number, words, size) + 34.0
	draw_set_transform_matrix(get_canvas_transform_of_stamp(lerpf(1.7, 1.0, k)))
	draw_rect(Rect2(-w * 0.5, -30, w, 60), Color(Look.OXBLOOD, k), false, 4.0)
	Look.text(self, Look.number, Vector2(0, 12), words, size, Color(Look.OXBLOOD, k), 1)

func get_canvas_transform_of_stamp(big: float) -> Transform2D:
	var fall := 1.0 - pow(1.0 - _up, 3.0) - smoothstep(0.82, 1.0, _gone)
	return Transform2D(-0.14, Vector2.ONE * big, 0.0, AT + Vector2(0, 260.0 * (1.0 - fall)) + Vector2(SAID.x, -2))

## The same thing in short, for when you find one while you're building.
func _ticket(at: Vector2, box: Dictionary) -> void:
	var words := Parcels.text(box.id, box.n)
	var deep := Look.close.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, 244, 16).y
	var r := Rect2(clampf(at.x - 180.0, 262.0, 1268.0 - 370.0), at.y + 34.0, 370, 74.0 + deep)
	Look.slip(self, r, Look.INK, KRAFT, 5.0)
	ParcelBox.picture(self, box.id, Vector2(r.position.x + 53, r.get_center().y), 70.0)
	Look.text(self, Look.number, r.position + Vector2(108, 31), Parcels.info(box.id).name, 21, Look.INK)
	Look.block(self, Look.close, r.position + Vector2(108, 52), words, 250.0, 16, Look.INK)
	Look.coin(self, Vector2(r.position.x + 117, r.end.y - 20), 9.0)
	Look.text(self, Look.number, Vector2(r.position.x + 133, r.end.y - 14), Story.UI.box_price % box.price, 18, Look.INK)
