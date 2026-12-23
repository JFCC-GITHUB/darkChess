class_name BoardView
extends Control

## The wooden set: a plank board and turned wooden chessmen, 8 across and 4 down (4 by 8 in a tall
## window). Does not apply rules.

signal square_pressed(index: int)

const VIEW_COLS := 8
const VIEW_ROWS := 4
const SQUARES := VIEW_COLS * VIEW_ROWS
const Art = preload("res://presentation/stack_art.gd")
const Look = preload("res://presentation/theme.gd")
## Mark colours bright enough to stand out on wood.
const _SELECTED := Color("ffe14a")
const _STEP := Color("3ee07a")
const _EAT := Color("ff3b2f")
## Seconds of the two small animations that never block play.
const _MOTION_SEC := {"walk": 0.24, "flip": 0.36}

const _RED_GLYPH := {
	"general": "帥",
	"advisor": "仕",
	"elephant": "相",
	"chariot": "俥",
	"horse": "傌",
	"cannon": "炮",
	"soldier": "兵",
}
const _BLACK_GLYPH := {
	"general": "將",
	"advisor": "士",
	"elephant": "象",
	"chariot": "車",
	"horse": "馬",
	"cannon": "包",
	"soldier": "卒",
}

## Set by the layout: a tall window shows the board 4 across and 8 down.
var portrait := false
## The square the keyboard is on; -1 while playing by mouse or touch.
var cursor := -1
var art := Art.new()
## A square the fight layer is drawing itself; -1 for none.
var away := -1
var _motions := {} # square -> {"kind": "walk" | "flip", "from": square, "age": seconds}

var _board: Array = []
var _marks: Array = []
var _selected: int = -1
var _last: Array = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()


func show_match(state: Dictionary, marks: Array, selected: int, last: Array) -> void:
	var board: Variant = state.get("board", [])
	_board = board if board is Array else []
	_marks = marks
	_selected = selected
	_last = last
	queue_redraw()


func cols() -> int:
	return VIEW_ROWS if portrait else VIEW_COLS


func rows() -> int:
	return VIEW_COLS if portrait else VIEW_ROWS


## The engine's board is 4 columns by 8 rows; a wide window shows it turned on its side.
func cell_for_index(index: int) -> Vector2i:
	if index < 0 or index >= SQUARES:
		return Vector2i(-1, -1)
	if portrait:
		return Vector2i(index % VIEW_ROWS, index / VIEW_ROWS)
	return Vector2i(index / VIEW_ROWS, index % VIEW_ROWS)


func index_for_cell(col: int, row: int) -> int:
	if col < 0 or col >= cols() or row < 0 or row >= rows():
		return -1
	return row * VIEW_ROWS + col if portrait else col * VIEW_ROWS + row


func square_center(index: int) -> Vector2:
	var cell := cell_for_index(index)
	if cell.x < 0:
		return Vector2.ZERO
	var metrics := _metrics()
	if metrics["cell"] <= 0.0:
		return Vector2.ZERO
	return metrics["origin"] + Vector2((float(cell.x) + 0.5) * metrics["cell"], (float(cell.y) + 0.5) * metrics["cell"])


func set_board_visible(on: bool) -> void:
	visible = on


## The piece now on `to` walks there from `from`.
func animate_walk(from: int, to: int) -> void:
	_motions[to] = {"kind": "walk", "from": from, "age": 0.0}


## The piece on `square` turns over.
func animate_flip(square: int) -> void:
	_motions[square] = {"kind": "flip", "from": square, "age": 0.0}


func clear_motions() -> void:
	_motions.clear()
	away = -1
	queue_redraw()


## How wide a piece is on screen; effects are sized from it.
func piece_width() -> float:
	return float(_metrics()["cell"])


func _process(delta: float) -> void:
	if _motions.is_empty():
		return
	for square in _motions.keys():
		_motions[square]["age"] += delta
		if _motions[square]["age"] >= _MOTION_SEC[_motions[square]["kind"]]:
			_motions.erase(square)
	queue_redraw()


## Draws `piece` face up, centred on a square's centre `at`, on `canvas`. A wooden man has no
## front, so `facing` and `step` do not matter here.
func draw_piece_at(canvas: CanvasItem, piece: Dictionary, at: Vector2, _facing: Vector2 = Vector2.DOWN, _step: int = 0) -> void:
	var shown := piece.duplicate()
	shown["face_up"] = true
	_draw_man(canvas, shown, at, _metrics()["pixel"], 1.0)


## The space `piece` takes around its square's centre.
func piece_rect(_piece: Dictionary) -> Rect2:
	var pixel: int = _metrics()["pixel"]
	return Rect2(Vector2(-16, -18) * pixel, Vector2(32, 36) * pixel)


## `piece` coming apart `age` seconds after the blow: strips of it fly off and drop out.
func draw_shards(canvas: CanvasItem, _piece: Dictionary, at: Vector2, age: float, tint: Color = Color.WHITE) -> void:
	var pixel: int = _metrics()["pixel"]
	_shards(canvas, art.texture("wood_piece"), Rect2(0, 0, 32, 36), at - Vector2(16, 18) * pixel, pixel, age, tint)


func _shards(canvas: CanvasItem, texture: Texture2D, source: Rect2, top_left: Vector2, scale: float, age: float, tint: Color) -> void:
	var strip := 3.0
	var count := int(ceil(source.size.y / strip))
	for i in count:
		var chance := fposmod(sin(i * 12.9898) * 43758.5453, 1.0) # fixed per strip
		if age > 0.3 + chance * 0.45:
			continue
		var height := minf(strip, source.size.y - i * strip)
		var drift := Vector2((chance - 0.5) * 260.0 * age, -(120.0 + 14.0 * (count - i)) * age + 520.0 * age * age * chance)
		canvas.draw_texture_rect_region(texture, Rect2(top_left + Vector2(0, i * strip * scale) + drift * scale / 3.0, Vector2(source.size.x, height) * scale),
			Rect2(source.position + Vector2(0, i * strip), Vector2(source.size.x, height)), tint)


## One step on the board as it is drawn. The first key only shows the cursor.
func move_cursor(dx: int, dy: int) -> void:
	if cursor < 0:
		cursor = _selected if _selected >= 0 else index_for_cell(0, 0)
	else:
		var cell := cell_for_index(cursor)
		cursor = index_for_cell(clampi(cell.x + dx, 0, cols() - 1), clampi(cell.y + dy, 0, rows() - 1))
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var at := Vector2.INF
	var hit := false
	if event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		if mouse.pressed and mouse.button_index == MOUSE_BUTTON_LEFT:
			at = mouse.position
			hit = true
	# No InputEventScreenTouch branch: Godot already emulates a left click from each tap, so handling both fired twice (select, then deselect).
	if not hit:
		return
	cursor = -1
	queue_redraw()
	var index := _index_at(at)
	if index < 0:
		return
	square_pressed.emit(index)
	accept_event()


func _draw() -> void:
	const Theme = preload("res://presentation/theme.gd")
	var metrics := _metrics()
	var cell: float = metrics["cell"]
	var pixel: int = metrics["pixel"]
	var origin: Vector2 = metrics["origin"]
	if cell <= 0.0:
		return
	_draw_wood(metrics)
	for index in SQUARES:
		_draw_piece(index, Rect2(_origin(index, metrics), Vector2(cell, cell)), pixel)
	# Marks go over the pieces, so a piece can never hide them.
	var thick := maxi(pixel * 2, 6)
	for entry in _last:
		if entry is int and entry >= 0 and entry < SQUARES:
			_draw_corner_blocks(_origin(entry, metrics), cell, thick)
	if _selected >= 0:
		_draw_outline(_origin(_selected, metrics), cell, thick, _SELECTED)
	for entry in _marks:
		if not (entry is Dictionary and entry.get("to") is int and entry["to"] >= 0 and entry["to"] < SQUARES):
			continue
		var at := _origin(entry["to"], metrics)
		if entry.get("next", false):
			draw_rect(Rect2(at, Vector2(cell, cell)), Color(_EAT, 0.4))
		_draw_outline(at, cell, thick, _STEP if str(entry.get("kind", "")) == "slide" else _EAT)
	if cursor >= 0:
		draw_rect(Rect2(_origin(cursor, metrics), Vector2(cell, cell)).grow(-2.0), Color.WHITE, false, 5.0)


## Table, frame, planks and the carved grid, all from one tiled plank texture at 2x.
func _draw_wood(metrics: Dictionary) -> void:
	var cell: float = metrics["cell"]
	var origin: Vector2 = metrics["origin"]
	var grid := Vector2(cell * float(cols()), cell * float(rows()))
	var planks := art.texture("wood_board")
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(2, 2))
	draw_texture_rect(planks, Rect2(Vector2.ZERO, size * 0.5), true, Color(0.42, 0.34, 0.3))
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(origin, grid).grow(16.0), Color("3a2412"))
	draw_rect(Rect2(origin, grid).grow(12.0), Color("8a5a2c"))
	draw_set_transform(origin, 0.0, Vector2(2, 2))
	draw_texture_rect(planks, Rect2(Vector2.ZERO, grid * 0.5), true)
	draw_set_transform(Vector2.ZERO)
	var groove := Color("4a2e14")
	var shine := Color(1.0, 0.9, 0.7, 0.45)
	for col in cols() + 1:
		var x := origin.x + cell * float(col)
		draw_rect(Rect2(x - 2.0, origin.y, 3.0, grid.y), groove)
		draw_rect(Rect2(x + 1.0, origin.y, 2.0, grid.y), shine)
	for row in rows() + 1:
		var y := origin.y + cell * float(row)
		draw_rect(Rect2(origin.x, y - 2.0, grid.x, 3.0), groove)
		draw_rect(Rect2(origin.x, y + 1.0, grid.x, 2.0), shine)
	for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
		var at := origin + grid * corner + (corner * 2.0 - Vector2.ONE) * 8.0
		draw_rect(Rect2(at - Vector2(6, 6), Vector2(12, 12)), Color("e8b830"))
		draw_rect(Rect2(at - Vector2(2, 2), Vector2(4, 4)), groove)


func _draw_outline(origin: Vector2, cell: float, pixel: int, color: Color) -> void:
	var inset := 3.0
	var thick := float(pixel)
	var inner := cell - inset * 2.0
	if inner <= thick * 2.0:
		return
	var left := origin.x + inset
	var top := origin.y + inset
	draw_rect(Rect2(left, top, inner, thick), color)
	draw_rect(Rect2(left, top + inner - thick, inner, thick), color)
	draw_rect(Rect2(left, top, thick, inner), color)
	draw_rect(Rect2(left + inner - thick, top, thick, inner), color)


func _draw_corner_blocks(origin: Vector2, cell: float, pixel: int) -> void:
	var pad := 3.0
	var tick := float(pixel * 3)
	var thick := float(pixel)
	if pad + tick >= cell * 0.45:
		return
	var spots := [
		origin + Vector2(pad, pad),
		origin + Vector2(cell - pad - tick, pad),
		origin + Vector2(pad, cell - pad - tick),
		origin + Vector2(cell - pad - tick, cell - pad - tick),
	]
	for spot in spots:
		draw_rect(Rect2(spot, Vector2(tick, thick)), _SELECTED)
		draw_rect(Rect2(spot, Vector2(thick, tick)), _SELECTED)


func _draw_piece(index: int, rect: Rect2, pixel: int) -> void:
	if index == away or index >= _board.size() or not (_board[index] is Dictionary):
		return
	var piece: Dictionary = _board[index]
	var center := rect.get_center()
	var squeeze := 1.0
	var motion: Dictionary = _motions.get(index, {})
	if not motion.is_empty():
		var u := clampf(motion["age"] / _MOTION_SEC[motion["kind"]], 0.0, 1.0)
		if motion["kind"] == "walk":
			center = square_center(motion["from"]).lerp(center, u) - Vector2(0, sin(PI * u) * rect.size.y * 0.15)
		else: # turns over: thin in the middle, back first
			squeeze = absf(1.0 - 2.0 * u)
			center.y -= sin(PI * u) * rect.size.y * 0.25
			if u < 0.5:
				piece = piece.duplicate()
				piece["face_up"] = false
	_draw_man(self, piece, center, pixel, squeeze)


## A wooden chessman; face down it shows its carved back. `squeeze` narrows it while turning.
func _draw_man(canvas: CanvasItem, piece: Dictionary, at: Vector2, pixel: int, squeeze: float) -> void:
	var face_up: bool = bool(piece.get("face_up", false))
	var center := at.round()
	var width := roundf(32.0 * pixel * maxf(squeeze, 0.08))
	var top_left := center - Vector2(width * 0.5, 18.0 * pixel)
	canvas.draw_rect(Rect2(top_left + Vector2(width * 0.16, 32.0 * pixel), Vector2(width * 0.68, 4.0 * pixel)), Color(0, 0, 0, 0.22))
	canvas.draw_texture_rect(art.texture("wood_piece" if face_up else "wood_back"), Rect2(top_left, Vector2(width, 36.0 * pixel)), false)
	if not face_up or squeeze < 0.9:
		return
	var red := str(piece.get("color", "")) == "red"
	var glyph := str((_RED_GLYPH if red else _BLACK_GLYPH).get(str(piece.get("type", "")), ""))
	var font := _font()
	if font == null or glyph.is_empty():
		return
	var font_size := Look.crisp(32.0 * pixel * 0.56)
	var baseline := center.y - 2.0 * pixel - font.get_height(font_size) * 0.5 + font.get_ascent(font_size)
	var from := Vector2(top_left.x, roundf(baseline))
	# A light halo lifts the ink off the rings of the wood.
	canvas.draw_string_outline(font, from, glyph, HORIZONTAL_ALIGNMENT_CENTER, width, font_size, maxi(4, pixel * 3), Color(1, 0.96, 0.85))
	canvas.draw_string(font, from, glyph, HORIZONTAL_ALIGNMENT_CENTER, width, font_size, Color("8f130c") if red else Color("140d06"))


## Square cells with room for the frame; `pixel` is the chessman's whole-number scale.
func _metrics() -> Dictionary:
	var cell := floorf(minf((size.x - 40.0) / float(cols()), (size.y - 40.0) / float(rows())))
	var pixel := maxi(2, int(cell / 36.0))
	var origin := ((size - Vector2(cell * float(cols()), cell * float(rows()))) * 0.5).floor()
	return {"pixel": pixel, "cell": cell, "origin": origin}


func _origin(index: int, metrics: Dictionary) -> Vector2:
	var cell := cell_for_index(index)
	var side: float = metrics["cell"]
	var origin: Vector2 = metrics["origin"]
	return origin + Vector2(float(cell.x) * side, float(cell.y) * side)


func _index_at(local: Vector2) -> int:
	var metrics := _metrics()
	var cell: float = metrics["cell"]
	var origin: Vector2 = metrics["origin"]
	if cell <= 0.0 or local.x < origin.x or local.y < origin.y:
		return -1
	var col := int((local.x - origin.x) / cell)
	var row := int((local.y - origin.y) / cell)
	return index_for_cell(col, row)


func _font() -> Font:
	var themed := get_theme_default_font()
	if themed != null:
		return themed
	return ThemeDB.fallback_font
