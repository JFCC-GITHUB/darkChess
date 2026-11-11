class_name BoardView
extends Control

## Draws a 4×8 Banqi board from a match snapshot. Does not apply rules.

signal square_pressed(index: int)

const COLS := 4
const ROWS := 8
const SQUARES := COLS * ROWS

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

const _WOOD_LIGHT := Color(0.78, 0.62, 0.40)
const _WOOD_DARK := Color(0.55, 0.38, 0.22)
const _LAST := Color(0.86, 0.68, 0.22, 0.55)
const _SELECTED := Color(1.0, 0.90, 0.48, 0.72)
const _SLIDE := Color(0.25, 0.62, 0.28, 0.55)
const _CAPTURE := Color(0.75, 0.16, 0.14, 0.58)
const _INK_RED := Color(0.70, 0.10, 0.08)
const _INK_BLACK := Color(0.10, 0.08, 0.07)
const _INK_HIDDEN := Color(0.22, 0.14, 0.08)
const _PLATE := Color(0.93, 0.86, 0.70, 0.92)
const _PLATE_EDGE := Color(0.28, 0.18, 0.10, 0.65)
const _GRID := Color(0.28, 0.16, 0.08, 0.40)

var _board: Array = []
var _marks: Array = []
var _selected: int = -1
var _last: Array = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE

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


func square_center(index: int) -> Vector2:
	if index < 0 or index >= SQUARES:
		return Vector2.ZERO
	var cell := _cell_size()
	var col := index % COLS
	var row := index / COLS
	return Vector2((float(col) + 0.5) * cell.x, (float(row) + 0.5) * cell.y)


func set_board_visible(on: bool) -> void:
	visible = on


func _gui_input(event: InputEvent) -> void:
	var at := Vector2.INF
	var hit := false
	if event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		if mouse.pressed and mouse.button_index == MOUSE_BUTTON_LEFT:
			at = mouse.position
			hit = true
	elif event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			at = touch.position
			hit = true
	if not hit:
		return
	var index := _index_at(at)
	if index < 0:
		return
	square_pressed.emit(index)
	accept_event()


func _draw() -> void:
	var cell := _cell_size()
	if cell.x <= 0.0 or cell.y <= 0.0:
		return
	var last_set := {}
	for entry in _last:
		if entry is int and entry >= 0 and entry < SQUARES:
			last_set[entry] = true
	var mark_at := {}
	for entry in _marks:
		if entry is Dictionary and entry.get("to") is int:
			var to: int = entry["to"]
			if to >= 0 and to < SQUARES:
				mark_at[to] = str(entry.get("kind", ""))
	for index in SQUARES:
		var origin := _origin(index, cell)
		var rect := Rect2(origin, cell)
		var row := index / COLS
		var col := index % COLS
		var wood := _WOOD_LIGHT if (row + col) % 2 == 0 else _WOOD_DARK
		draw_rect(rect, wood)
		if last_set.has(index):
			draw_rect(rect, _LAST)
		if index == _selected:
			draw_rect(rect, _SELECTED)
		if mark_at.has(index):
			var kind: String = mark_at[index]
			var tint := _CAPTURE if kind == "capture" else _SLIDE
			var inset := Vector2(cell.x, cell.y) * 0.18
			draw_rect(Rect2(origin + inset, cell - inset * 2.0), tint)
		_draw_piece(index, rect)
	_draw_grid(cell)


func _draw_grid(cell: Vector2) -> void:
	var width := cell.x * float(COLS)
	var height := cell.y * float(ROWS)
	for col in COLS + 1:
		var x := cell.x * float(col)
		draw_line(Vector2(x, 0.0), Vector2(x, height), _GRID, 1.0)
	for row in ROWS + 1:
		var y := cell.y * float(row)
		draw_line(Vector2(0.0, y), Vector2(width, y), _GRID, 1.0)


func _draw_piece(index: int, rect: Rect2) -> void:
	if index >= _board.size():
		return
	var piece: Variant = _board[index]
	if piece == null or not (piece is Dictionary):
		return
	var face_up: bool = bool(piece.get("face_up", false))
	var glyph := "暗"
	var ink := _INK_HIDDEN
	if face_up:
		var type_name := str(piece.get("type", ""))
		var color_name := str(piece.get("color", ""))
		if color_name == "red":
			glyph = str(_RED_GLYPH.get(type_name, ""))
			ink = _INK_RED
		else:
			glyph = str(_BLACK_GLYPH.get(type_name, ""))
			ink = _INK_BLACK
		if glyph.is_empty():
			return
	var font := _font()
	if font == null:
		return
	var font_size := int(minf(rect.size.x, rect.size.y) * 0.52)
	if font_size < 8:
		return
	var radius := minf(rect.size.x, rect.size.y) * 0.36
	draw_circle(rect.get_center(), radius, _PLATE)
	draw_arc(rect.get_center(), radius, 0.0, TAU, 32, _PLATE_EDGE, 1.5, true)
	var ascent := font.get_ascent(font_size)
	var text_h := ascent + font.get_descent(font_size)
	var baseline := rect.position.y + (rect.size.y - text_h) * 0.5 + ascent
	draw_string(
		font,
		Vector2(rect.position.x, baseline),
		glyph,
		HORIZONTAL_ALIGNMENT_CENTER,
		rect.size.x,
		font_size,
		ink
	)


func _cell_size() -> Vector2:
	return Vector2(size.x / float(COLS), size.y / float(ROWS))


func _origin(index: int, cell: Vector2) -> Vector2:
	return Vector2(float(index % COLS) * cell.x, float(index / COLS) * cell.y)


func _index_at(local: Vector2) -> int:
	var cell := _cell_size()
	if cell.x <= 0.0 or cell.y <= 0.0:
		return -1
	if local.x < 0.0 or local.y < 0.0 or local.x >= size.x or local.y >= size.y:
		return -1
	var col := int(local.x / cell.x)
	var row := int(local.y / cell.y)
	if col < 0 or col >= COLS or row < 0 or row >= ROWS:
		return -1
	return row * COLS + col


func _font() -> Font:
	var themed := get_theme_default_font()
	if themed != null:
		return themed
	return ThemeDB.fallback_font
