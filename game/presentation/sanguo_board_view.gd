extends "res://presentation/board_view.gd"
## The Three Kingdoms board: a flagstone parade ground seen from 40 degrees below a city gate at
## dusk, the pieces as sprite-stacked warriors with a name plate. Same squares and signal as BoardView.

const Palette = preload("res://presentation/theme.gd")

const _SKY: Array[Color] = [Color("140f33"), Color("1f1642"), Color("2e1c54"), Color("452762"),
	Color("63306c"), Color("8c3b6c"), Color("c2545c"), Color("e8794f")]
const _NAMES := {"red": Color("b0252f"), "black": Color("22263a"), "green": Color("d3f0b0")}
const _RIMS := {"red": Color("ff9a8a"), "black": Color("8fd0ff"), "green": Color("3f9a4a")}
## Green has dark writing on a light plate: told apart by lightness, not by hue alone.
const _WRITING := {"red": Color.WHITE, "black": Color.WHITE, "green": Color("0e3319")}
const _GOLD := Color("ffd27a")
const _LEAVES := 22
const _BLOOD: Array[Color] = [Color("0a0612"), Color("16081a"), Color("260a22"), Color("3a0c28"),
	Color("54102c"), Color("741830"), Color("962433"), Color("b83a36")]
## Horses and catapults only read from the side.
const _TURN := {"horse": 1.2, "cannon": 1.1}
var _plate := StyleBoxFlat.new()
var _time := 0.0
## 0 is dusk, 1 the red moon that rises once a general has fallen.
var _moon := 0.0
var _moon_target := 0.0


func _ready() -> void:
	super()
	_plate.set_corner_radius_all(8)
	_plate.set_border_width_all(3)


func show_match(state: Dictionary, marks: Array, selected: int, last: Array) -> void:
	super(state, marks, selected, last)
	_moon_target = 0.0
	for record in state.get("history", []):
		var taken = record.get("captured")
		if taken != null and taken["type"] == "general":
			_moon_target = 1.0
	if state.get("history", []).is_empty():
		_moon = 0.0 # a new match starts at dusk


func _process(delta: float) -> void:
	super(delta)
	if is_visible_in_tree():
		_time += delta
		_moon = move_toward(_moon, _moon_target, delta * 0.7)
		queue_redraw()


## The figure stands a little left of and below its square's centre, clear of its name plate.
func _foot(at: Vector2, g: Dictionary) -> Vector2:
	return at + Vector2(-0.08 * g["cw"], 0.18 * g["ch"])


func piece_width() -> float:
	return geometry()["cw"]


func _warrior(canvas: CanvasItem, piece: Dictionary, foot: Vector2, sc: float, facing: Vector2, step: int) -> void:
	# The models face down the screen at angle 0.
	art.draw(canvas, "%s_%s" % [piece["color"], piece["type"]], foot, sc, atan2(-facing.x, facing.y), step)


func _idle_facing(piece: Dictionary) -> Vector2:
	var turn: float = _TURN.get(piece["type"], 0.45)
	var angle := -turn if piece["color"] == "red" else turn
	return Vector2(-sin(angle), cos(angle))


func draw_piece_at(canvas: CanvasItem, piece: Dictionary, at: Vector2, facing: Vector2 = Vector2.DOWN, step: int = 0) -> void:
	var g := geometry()
	_warrior(canvas, piece, _foot(at, g), g["sc"], facing, step)


func piece_rect(piece: Dictionary) -> Rect2:
	var g := geometry()
	var m: Dictionary = art.meta["%s_%s" % [piece["color"], piece["type"]]]
	var sc: float = g["sc"]
	return Rect2(_foot(Vector2.ZERO, g) - Vector2(m["px"], m["py"]) * sc, Vector2(m["fw"], m["fh"]) * sc)


func draw_shards(canvas: CanvasItem, piece: Dictionary, at: Vector2, age: float, tint: Color = Color.WHITE) -> void:
	var g := geometry()
	var m: Dictionary = art.meta["%s_%s" % [piece["color"], piece["type"]]]
	var frame := Vector2(m["fw"], m["fh"])
	_shards(canvas, art.texture("%s_%s" % [piece["color"], piece["type"]]), Rect2(Vector2.ZERO, frame),
		_foot(at, g) - Vector2(m["px"], m["py"]) * float(g["sc"]), g["sc"], age, tint)


func geometry() -> Dictionary:
	var cell_w := floorf(minf((size.x - 40.0) / cols(), 170.0))
	var cell_h := floorf(minf(cell_w * 0.7, (size.y - (260.0 if portrait and size.y >= 900.0 else 190.0)) / rows()))
	var origin := Vector2(roundf((size.x - cols() * cell_w) * 0.5), size.y - rows() * cell_h - 40.0)
	return {"cw": cell_w, "ch": cell_h, "origin": origin, "sc": sprite_scale(cell_w, cell_h)}


## Whole-number sprite scale, smaller when the rows are squeezed.
static func sprite_scale(cell_w: float, cell_h: float) -> float:
	return maxf(2.0, floorf(minf(cell_w / 36.0, cell_h / 22.0)))


func square_rect(index: int) -> Rect2:
	var cell := cell_for_index(index)
	var g := geometry()
	var side := Vector2(g["cw"], g["ch"])
	return Rect2(g["origin"] + Vector2(cell) * side, side)


func square_center(index: int) -> Vector2:
	return square_rect(index).get_center() if cell_for_index(index).x >= 0 else Vector2.ZERO


func _index_at(local: Vector2) -> int:
	var g := geometry()
	if g["cw"] <= 0.0 or g["ch"] <= 0.0:
		return -1
	var at: Vector2 = (local - g["origin"]) / Vector2(g["cw"], g["ch"])
	if at.x < 0.0 or at.y < 0.0:
		return -1
	return index_for_cell(int(at.x), int(at.y))


static func _hash(a: float, b: float) -> float:
	return fposmod(sin(a * 127.1 + b * 311.7) * 43758.5453, 1.0)


func _draw() -> void:
	var g := geometry()
	if g["cw"] <= 0.0 or g["ch"] <= 0.0:
		return
	_draw_scene(g)
	_draw_platform(g)
	_draw_marks(g)
	_draw_pieces(g)
	if cursor >= 0:
		_frame(square_rect(cursor).grow(3.0), Color.WHITE, 0.0, true)
	_draw_leaves()


func _draw_scene(g: Dictionary) -> void:
	var origin: Vector2 = g["origin"]
	var horizon := maxf(80.0, origin.y - 44.0)
	var band := horizon / _SKY.size()
	for i in _SKY.size():
		# The red sky comes up from the horizon, band by band.
		draw_rect(Rect2(0, i * band, size.x, band + 1.0), _BLOOD[i] if _moon * 8.0 > 7 - i else _SKY[i])
	for i in int(size.x * horizon / 6000.0):
		if int(_time * 1.5 + i) % 7 != 0: # twinkle
			draw_rect(Rect2(Vector2(_hash(i, 1) * size.x, _hash(i, 2) * horizon * 0.6).round(), Vector2(3, 3)), Color("e8dcff"))
	if _moon < 1.0:
		draw_texture_rect(art.texture("bg_sun"), Rect2(size.x * 0.5 - 100.0, horizon - 220.0 + _moon * 260.0, 200, 200), false)
	if _moon > 0.0:
		draw_texture_rect(art.texture("bg_moon"), Rect2(size.x * 0.5 - 85.0, horizon - 205.0 + (1.0 - _moon) * 260.0, 170, 170), false)
	var turned := 0.3
	for ridge: String in ["bg_far", "bg_mid", "bg_near"]:
		var tex := art.texture(ridge + ("_moon" if _moon > turned else ""))
		turned += 0.2
		draw_texture_rect(tex, Rect2(0, horizon - tex.get_height() + 4.0, size.x, tex.get_height()), true)
	var rampart := art.texture("bg_rampart")
	draw_texture_rect(rampart, Rect2(0, horizon - rampart.get_height() + 10.0, size.x, rampart.get_height()), true)
	draw_texture_rect(art.texture("bg_grass"), Rect2(0, horizon + 10.0, size.x, size.y - horizon), true)
	var x := 30.0
	var i := 0
	while x < size.x: # trees under the wall, hazed
		if absf(x - size.x * 0.5) > 140.0:
			art.draw(self, "pine" if _hash(i, 4) < 0.6 else "bamboo", Vector2(x, horizon + 18.0 + _hash(i, 3) * 12.0), 2.0,
				_hash(i, 5) * TAU, 0, Color(0.62, 0.52, 0.72))
		x += 90.0 + _hash(i, 6) * 70.0
		i += 1
	var board_w: float = cols() * g["cw"]
	var big := 3.0 if origin.y > 260.0 else 2.0
	art.draw(self, "gate", Vector2(size.x * 0.5, origin.y - 14.0), big, 0.0)
	var wave: int = int(_time * 4.0) % 3
	for side: float in [-1.0, 1.0]:
		var edge := size.x * 0.5 + side * minf(board_w * 0.5 - 20.0, size.x * 0.5 - 40.0)
		art.draw(self, "banner_red" if side < 0 else "banner_black", Vector2(edge - side * 60.0, origin.y - 8.0), big, 0.0, wave)
		if short == 6: # the third army's flag, on both sides of the gate
			art.draw(self, "banner_green", Vector2(edge - side * 130.0, origin.y - 8.0), big, 0.0, wave)
		art.draw(self, "willow", Vector2(edge + side * 16.0, origin.y - 4.0), big, 0.0 if side < 0 else PI * 0.5)


func _draw_platform(g: Dictionary) -> void:
	var origin: Vector2 = g["origin"]
	var cw: float = g["cw"]
	var ch: float = g["ch"]
	var board := Vector2(cols() * cw, rows() * ch)
	draw_rect(Rect2(origin - Vector2(10, 10), board + Vector2(20, 16)), Color("1c1728"))
	for row in rows():
		for col in cols():
			var at := origin + Vector2(col * cw, row * ch)
			var tone := 0.9 + _hash(col, row + 9) * 0.2
			draw_rect(Rect2(at + Vector2(3, 3), Vector2(cw - 6, ch - 6)), Color(0.49 * tone, 0.47 * tone, 0.55 * tone))
			draw_rect(Rect2(at + Vector2(3, 3), Vector2(cw - 6, 4)), Color(1, 1, 1, 0.18))
			draw_rect(Rect2(at + Vector2(3, ch - 9), Vector2(cw - 6, 6)), Color(0.08, 0.05, 0.16, 0.28))
			for i in 7:
				draw_rect(Rect2((at + Vector2(6 + _hash(col * 9 + i, row) * (cw - 15), 9 + _hash(row * 7 + i, col) * (ch - 21))).round(), Vector2(3, 3)), Color(0.08, 0.05, 0.16, 0.28))
	draw_texture_rect(art.texture("bg_wall"), Rect2(origin.x - 10, origin.y + board.y + 6, board.x + 20, 30), true)
	for spot: Vector2 in [Vector2(-8, 10), Vector2(board.x + 8, 10), Vector2(-8, board.y + 34), Vector2(board.x + 8, board.y + 34)]:
		art.draw(self, "brazier", origin + spot, 2.0, 0.0, int(_time * 8.0 + spot.x) % 3)


func _frame(rect: Rect2, color: Color, fill: float, pulse: bool = false) -> void:
	var pad := 6.0 + (sin(_time * 7.0) * 2.0 if pulse else 0.0)
	var inner := rect.grow(-pad)
	draw_rect(inner, Color(color, fill))
	draw_rect(inner, color, false, 4.0)


func _draw_marks(g: Dictionary) -> void:
	for entry in _last:
		var rect := square_rect(entry).grow(-5.0)
		for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
			var at := rect.position + rect.size * corner
			var into := Vector2(1, 1) - corner * 2.0
			draw_rect(Rect2(at, Vector2(18 * into.x, 4 * into.y)).abs(), _GOLD)
			draw_rect(Rect2(at, Vector2(4 * into.x, 18 * into.y)).abs(), _GOLD)
	if _selected >= 0:
		_frame(square_rect(_selected), _GOLD, 0.28)
	for mark: Dictionary in _marks:
		var chaining: bool = mark.get("next", false)
		match str(mark["kind"]):
			"slide":
				_frame(square_rect(mark["to"]), Color("7dffa0"), 0.22)
			"strike":
				_frame(square_rect(mark["to"]), Color("ff9a2e"), 0.45 if chaining else 0.3, true)
			_:
				_frame(square_rect(mark["to"]), Color("ff5a48"), 0.6 if chaining else 0.45, true)


func _draw_pieces(g: Dictionary) -> void:
	var cw: float = g["cw"]
	var ch: float = g["ch"]
	var sc: float = g["sc"]
	var font := _font()
	var plate := clampf(cw * 0.32, 34.0, 52.0)
	for row in rows(): # back to front
		for col in cols():
			var index := index_for_cell(col, row)
			if index == away or index >= _board.size() or _board[index] == null:
				continue
			var piece: Dictionary = _board[index]
			var center := square_center(index)
			var motion: Dictionary = _motions.get(index, {})
			var u := 0.0 if motion.is_empty() else clampf(motion["age"] / _MOTION_SEC[motion["kind"]], 0.0, 1.0)
			if not piece["face_up"]:
				art.draw(self, "coin", center + Vector2(0, 0.24 * ch), sc, 0.0)
				continue
			if motion.get("kind") == "flip" and u < 0.45: # the coin leaps before the warrior appears
				art.draw(self, "coin", center + Vector2(0, 0.24 * ch - sin(PI * u / 0.45) * ch * 0.5), sc, 0.0)
				continue
			var side := str(piece["color"])
			var facing := _idle_facing(piece)
			var step: int = [0, 1, 0, 2][int(_time * 6.0) % 4] if index == _selected else 0
			if motion.get("kind") == "walk":
				var start := square_center(motion["from"])
				facing = (center - start).normalized()
				center = start.lerp(center, u)
				step = 1 + int(_time * 12.0) % 2
			_warrior(self, piece, _foot(center, g), sc, facing, step)
			if motion.get("kind") == "flip":
				_draw_smoke(_foot(center, g) - Vector2(0, ch * 0.3), (u - 0.45) / 0.55, cw)
			var box := Rect2((center + Vector2(cw * 0.32 - plate * 0.5, ch * 0.26 - plate * 0.5)).round(), Vector2(plate, plate))
			_plate.bg_color = _NAMES[side]
			_plate.border_color = _GOLD if piece["type"] == "general" else _RIMS[side]
			draw_style_box(_plate, box)
			var glyphs: Dictionary = Copy.GLYPHS[side]
			var font_size := Palette.crisp(plate * 0.78)
			var baseline := box.position.y + (plate - font.get_height(font_size)) * 0.5 + font.get_ascent(font_size)
			var dot := maxf(1.0, roundf(font_size / 12.0))
			if side != "green": # a drop shadow only blurs dark writing
				draw_string(font, Vector2(box.position.x + dot, baseline + dot), glyphs[piece["type"]], HORIZONTAL_ALIGNMENT_CENTER, plate, font_size, Color(0, 0, 0, 0.7))
			draw_string(font, Vector2(box.position.x, baseline), glyphs[piece["type"]], HORIZONTAL_ALIGNMENT_CENTER, plate, font_size, _WRITING[side])


## A puff of pixel smoke that spreads and thins.
func _draw_smoke(at: Vector2, u: float, width: float) -> void:
	for i in 14:
		var angle := i * 2.4
		var reach := width * (0.12 + _hash(i, 3) * 0.3) * sqrt(u)
		var side := roundf((1.0 - u) * width * (0.08 + _hash(i, 5) * 0.09))
		var spot := at + Vector2(cos(angle), sin(angle) * 0.6) * reach - Vector2(0, u * width * 0.15)
		draw_rect(Rect2((spot - Vector2(side, side) * 0.5).round(), Vector2(side, side)), Color("c9bfe0") if i % 3 else Color.WHITE)


func _draw_leaves() -> void:
	for i in _LEAVES:
		var life := fposmod(_time * (0.06 + _hash(i, 7) * 0.05) + _hash(i, 8), 1.0)
		var at := Vector2(fposmod(_hash(i, 9) * size.x + life * 280.0 + sin(_time * 1.7 + i) * 22.0, size.x), life * size.y)
		var wide := int(_time * 4.0 + i) % 3 != 0 # tumbling: flat, then on edge
		draw_rect(Rect2(at.round(), Vector2(8, 4) if wide else Vector2(4, 8)), Color("e8a33a") if i % 3 else Color("c4622a"))
