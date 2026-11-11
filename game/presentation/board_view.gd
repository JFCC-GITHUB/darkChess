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

const _FRAME_PX := 6.0
const _GRID_PX := 2.0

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
	const Theme = preload("res://presentation/theme.gd")
	var cell := _cell_size()
	if cell.x <= 0.0 or cell.y <= 0.0:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Theme.PAGE)
	for index in SQUARES:
		draw_rect(Rect2(_origin(index, cell), cell), Theme.CREAM)
	_draw_frame(cell)
	_draw_grid(cell)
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
		if last_set.has(index):
			_draw_corner_ticks(origin, cell)
		if index == _selected:
			_draw_mark_rim(origin, cell, Theme.MARK_SELECTED)
		if mark_at.has(index):
			var kind: String = mark_at[index]
			var rim := Theme.MARK_CAPTURE if kind == "capture" else Theme.MARK_SLIDE
			_draw_mark_rim(origin, cell, rim)
	for index in SQUARES:
		_draw_piece(index, Rect2(_origin(index, cell), cell))


func _draw_frame(cell: Vector2) -> void:
	const Theme = preload("res://presentation/theme.gd")
	var grid := Vector2(cell.x * float(COLS), cell.y * float(ROWS))
	var t := _FRAME_PX
	if grid.x <= t * 2.0 or grid.y <= t * 2.0:
		draw_rect(Rect2(Vector2.ZERO, grid), Theme.FRAME)
		return
	draw_rect(Rect2(0.0, 0.0, grid.x, t), Theme.FRAME)
	draw_rect(Rect2(0.0, grid.y - t, grid.x, t), Theme.FRAME)
	draw_rect(Rect2(0.0, 0.0, t, grid.y), Theme.FRAME)
	draw_rect(Rect2(grid.x - t, 0.0, t, grid.y), Theme.FRAME)


func _draw_grid(cell: Vector2) -> void:
	const Theme = preload("res://presentation/theme.gd")
	var width := cell.x * float(COLS)
	var height := cell.y * float(ROWS)
	for col in COLS + 1:
		var x := cell.x * float(col)
		draw_line(Vector2(x, 0.0), Vector2(x, height), Theme.INK, _GRID_PX, true)
	for row in ROWS + 1:
		var y := cell.y * float(row)
		draw_line(Vector2(0.0, y), Vector2(width, y), Theme.INK, _GRID_PX, true)


func _draw_mark_rim(origin: Vector2, cell: Vector2, color: Color) -> void:
	var reach := minf(cell.x, cell.y)
	var width := maxf(2.5, reach * 0.04)
	var radius := reach * 0.5 - _FRAME_PX - width * 0.5
	if radius < width:
		return
	draw_arc(origin + cell * 0.5, radius, 0.0, TAU, 48, color, width, true)


func _draw_corner_ticks(origin: Vector2, cell: Vector2) -> void:
	const Theme = preload("res://presentation/theme.gd")
	var reach := minf(cell.x, cell.y)
	if reach < 12.0:
		return
	var pad := maxf(_FRAME_PX, reach * 0.08)
	var tick := reach * 0.16
	if pad + tick > reach * 0.45:
		tick = reach * 0.45 - pad
	if tick <= 1.0:
		return
	var width := maxf(2.0, reach * 0.035)
	var color := Theme.MARK_SELECTED
	var tl := origin + Vector2(pad, pad)
	var tr := origin + Vector2(cell.x - pad, pad)
	var bl := origin + Vector2(pad, cell.y - pad)
	var br := origin + Vector2(cell.x - pad, cell.y - pad)
	draw_line(tl, tl + Vector2(tick, 0.0), color, width, true)
	draw_line(tl, tl + Vector2(0.0, tick), color, width, true)
	draw_line(tr, tr + Vector2(-tick, 0.0), color, width, true)
	draw_line(tr, tr + Vector2(0.0, tick), color, width, true)
	draw_line(bl, bl + Vector2(tick, 0.0), color, width, true)
	draw_line(bl, bl + Vector2(0.0, -tick), color, width, true)
	draw_line(br, br + Vector2(-tick, 0.0), color, width, true)
	draw_line(br, br + Vector2(0.0, -tick), color, width, true)


func _draw_piece(index: int, rect: Rect2) -> void:
	const Theme = preload("res://presentation/theme.gd")
	if index >= _board.size():
		return
	var piece: Variant = _board[index]
	if piece == null or not (piece is Dictionary):
		return
	var face_up: bool = bool(piece.get("face_up", false))
	var reach := minf(rect.size.x, rect.size.y)
	var radius := reach * 0.32
	if radius <= 1.0:
		return
	var center := rect.get_center()
	draw_circle(center + rect.size * 0.06, radius, Theme.SHADOW)
	var body := Theme.HIDDEN
	var cap := Theme.HIDDEN_CAP
	var rim := Theme.HIDDEN_RIM
	var glyph := ""
	var ink := Theme.BLACK
	if face_up:
		body = Theme.FACE
		cap = Theme.FACE.lerp(Color.WHITE, 0.62)
		var type_name := str(piece.get("type", ""))
		if str(piece.get("color", "")) == "red":
			rim = Theme.RED
			ink = Theme.RED
			glyph = str(_RED_GLYPH.get(type_name, ""))
		else:
			rim = Theme.BLACK
			ink = Theme.BLACK
			glyph = str(_BLACK_GLYPH.get(type_name, ""))
	draw_circle(center, radius, body)
	draw_circle(center + Vector2(0.0, -radius * 0.20), radius * 0.62, cap)
	draw_arc(center, radius, 0.0, TAU, 40, rim, maxf(2.0, radius * 0.10), true)
	if not face_up or glyph.is_empty():
		return
	var font := _font()
	if font == null:
		return
	var font_size := int(reach * 0.40)
	if font_size < 8:
		return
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
