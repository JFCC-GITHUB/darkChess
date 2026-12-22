class_name BoardView
extends Control

## Draws the 32-square Banqi board 8 across and 4 down. Does not apply rules.

signal square_pressed(index: int)

const VIEW_COLS := 8
const VIEW_ROWS := 4
const SQUARES := VIEW_COLS * VIEW_ROWS
const _MASK_SIZE := 16
const _STACK_LAYERS := 3

# A 16×16 disc. `#` is filled. The same mask for every piece.
const _MASK: PackedStringArray = [
	"......####......",
	"....########....",
	"...##########...",
	"..############..",
	".##############.",
	".##############.",
	"################",
	"################",
	"################",
	"################",
	".##############.",
	".##############.",
	"..############..",
	"...##########...",
	"....########....",
	"......####......",
]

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
	if cell <= 0.0 or pixel <= 0:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Theme.PAGE)
	var step := Vector2(cell, cell)
	for index in SQUARES:
		draw_rect(Rect2(_origin(index, metrics), step), Theme.CREAM)
	_draw_frame(metrics)
	_draw_grid(metrics)
	var last_set := {}
	for entry in _last:
		if entry is int and entry >= 0 and entry < SQUARES:
			last_set[entry] = true
	var mark_at := {}
	var next_at := {}
	for entry in _marks:
		if entry is Dictionary and entry.get("to") is int:
			var to: int = entry["to"]
			if to >= 0 and to < SQUARES:
				mark_at[to] = str(entry.get("kind", ""))
				if entry.get("next", false):
					next_at[to] = true
	for index in SQUARES:
		_draw_piece(index, Rect2(_origin(index, metrics), step), pixel)
	# Marks go over the pieces: in a large cell the disc fills it and would hide them.
	for index in SQUARES:
		var at := _origin(index, metrics)
		if next_at.has(index):
			draw_rect(Rect2(at, step), Color(Theme.MARK_CAPTURE, 0.45))
		if last_set.has(index):
			_draw_corner_blocks(at, cell, pixel)
		if index == _selected:
			_draw_outline(at, cell, pixel, Theme.MARK_SELECTED)
		if mark_at.has(index):
			var kind: String = mark_at[index]
			var rim := Theme.MARK_SLIDE if kind == "slide" else Theme.MARK_CAPTURE
			_draw_outline(at, cell, pixel, rim)


func _draw_frame(metrics: Dictionary) -> void:
	const Theme = preload("res://presentation/theme.gd")
	var cell: float = metrics["cell"]
	var pixel: int = metrics["pixel"]
	var origin: Vector2 = metrics["origin"]
	var grid := Vector2(cell * float(cols()), cell * float(rows()))
	var t := float(pixel * 2)
	var bars: Array[Rect2] = [
		Rect2(origin.x - t, origin.y - t, grid.x + t * 2.0, t),
		Rect2(origin.x - t, origin.y + grid.y, grid.x + t * 2.0, t),
		Rect2(origin.x - t, origin.y - t, t, grid.y + t * 2.0),
		Rect2(origin.x + grid.x, origin.y - t, t, grid.y + t * 2.0),
	]
	for bar in bars:
		var x0 := maxf(bar.position.x, 0.0)
		var y0 := maxf(bar.position.y, 0.0)
		var x1 := minf(bar.position.x + bar.size.x, size.x)
		var y1 := minf(bar.position.y + bar.size.y, size.y)
		if bar.size.y <= bar.size.x:
			if y1 - y0 < t:
				if bar.position.y < 0.0:
					y0 = 0.0
					y1 = minf(t, size.y)
				elif bar.position.y + bar.size.y > size.y:
					y1 = size.y
					y0 = maxf(0.0, size.y - t)
		elif x1 - x0 < t:
			if bar.position.x < 0.0:
				x0 = 0.0
				x1 = minf(t, size.x)
			elif bar.position.x + bar.size.x > size.x:
				x1 = size.x
				x0 = maxf(0.0, size.x - t)
		if x1 <= x0 or y1 <= y0:
			continue
		draw_rect(Rect2(x0, y0, x1 - x0, y1 - y0), Theme.FRAME)


func _draw_grid(metrics: Dictionary) -> void:
	const Theme = preload("res://presentation/theme.gd")
	var cell: float = metrics["cell"]
	var pixel: int = metrics["pixel"]
	var origin: Vector2 = metrics["origin"]
	var width := cell * float(cols())
	var height := cell * float(rows())
	var thick := float(pixel)
	for col in cols() + 1:
		var x := origin.x + cell * float(col)
		draw_rect(Rect2(x, origin.y, thick, height), Theme.INK)
	for row in rows() + 1:
		var y := origin.y + cell * float(row)
		draw_rect(Rect2(origin.x, y, width + thick, thick), Theme.INK)


func _draw_outline(origin: Vector2, cell: float, pixel: int, color: Color) -> void:
	var inset := float(pixel * 2)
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
	const Theme = preload("res://presentation/theme.gd")
	var pad := float(pixel * 2)
	var tick := float(pixel * 4)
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
		draw_rect(Rect2(spot, Vector2(tick, thick)), Theme.MARK_SELECTED)
		draw_rect(Rect2(spot, Vector2(thick, tick)), Theme.MARK_SELECTED)


func _draw_piece(index: int, rect: Rect2, pixel: int) -> void:
	const Theme = preload("res://presentation/theme.gd")
	if index >= _board.size():
		return
	var piece: Variant = _board[index]
	if piece == null or not (piece is Dictionary):
		return
	var face_up: bool = bool(piece.get("face_up", false))
	var disc := float(pixel * _MASK_SIZE)
	if disc <= 1.0 or disc > rect.size.x or disc > rect.size.y:
		return
	var top_left := rect.position + (rect.size - Vector2(disc, disc)) * 0.5
	top_left = Vector2(floorf(top_left.x / float(pixel)) * float(pixel), floorf(top_left.y / float(pixel)) * float(pixel))
	var body := Theme.HIDDEN
	var cap := Theme.HIDDEN_CAP
	var rim := Theme.HIDDEN_RIM
	var glyph := ""
	var ink := Theme.BLACK
	if face_up:
		body = Theme.FACE
		cap = Theme.FACE
		var type_name := str(piece.get("type", ""))
		if str(piece.get("color", "")) == "red":
			rim = Theme.RED
			ink = Theme.RED
			glyph = str(_RED_GLYPH.get(type_name, ""))
		else:
			rim = Theme.BLACK
			ink = Theme.BLACK
			glyph = str(_BLACK_GLYPH.get(type_name, ""))
	# Sprite stacking: the disc is a pile of identical flat layers, so it reads as a thick coin.
	# Thickness shrinks when the cell has no spare room (very large windows).
	var thick := mini(_STACK_LAYERS, int((rect.size.y - disc) / float(pixel)))
	thick = maxi(thick, 0)
	var lift := floorf(float(thick) * 0.5) * float(pixel)
	top_left.y -= lift
	var side := Theme.FACE_SIDE if face_up else Theme.HIDDEN_SIDE
	_paint_solid(top_left + Vector2(float(pixel * 2), float(pixel * (thick + 1))), pixel, Theme.SHADOW)
	for k in range(thick, 0, -1):
		_paint_solid(top_left + Vector2(0.0, float(k * pixel)), pixel, rim if k == thick else side)
	_paint_mask(top_left, pixel, body, cap, rim)
	if not face_up or glyph.is_empty():
		return
	var font := _font()
	if font == null:
		return
	var font_size := int(disc * 0.42)
	font_size = int(floorf(float(font_size) / float(pixel))) * pixel
	if font_size < 8:
		return
	var ascent := font.get_ascent(font_size)
	var text_h := ascent + font.get_descent(font_size)
	var baseline := top_left.y + (disc - text_h) * 0.5 + ascent
	baseline = floorf(baseline / float(pixel)) * float(pixel)
	draw_string(
		font,
		Vector2(top_left.x, baseline),
		glyph,
		HORIZONTAL_ALIGNMENT_CENTER,
		disc,
		font_size,
		ink
	)


func _paint_solid(top_left: Vector2, pixel: int, color: Color) -> void:
	var step := float(pixel)
	for y in _MASK_SIZE:
		var row := _MASK[y]
		for x in _MASK_SIZE:
			if row.substr(x, 1) == "#":
				draw_rect(Rect2(top_left + Vector2(float(x) * step, float(y) * step), Vector2(step, step)), color)


func _paint_mask(top_left: Vector2, pixel: int, body: Color, cap: Color, rim: Color) -> void:
	var cap_until := 5
	var step := float(pixel)
	for y in _MASK_SIZE:
		var row := _MASK[y]
		for x in _MASK_SIZE:
			if row.substr(x, 1) != "#":
				continue
			var color := body
			if _mask_rim(x, y):
				color = rim
			elif y <= cap_until:
				color = cap
			draw_rect(Rect2(top_left + Vector2(float(x) * step, float(y) * step), Vector2(step, step)), color)


func _mask_rim(x: int, y: int) -> bool:
	var neighbors := [Vector2i(x - 1, y), Vector2i(x + 1, y), Vector2i(x, y - 1), Vector2i(x, y + 1)]
	for next in neighbors:
		if next.x < 0 or next.y < 0 or next.x >= _MASK_SIZE or next.y >= _MASK_SIZE:
			return true
		if _MASK[next.y].substr(next.x, 1) != "#":
			return true
	return false


func _metrics() -> Dictionary:
	var raw := minf(size.x / float(cols()), size.y / float(rows()))
	var pixel := 4
	if raw > 120.0:
		pixel = int(raw / float(_MASK_SIZE))
		if pixel < 1:
			pixel = 1
	var cell := floorf(raw / float(pixel)) * float(pixel)
	var grid := Vector2(cell * float(cols()), cell * float(rows()))
	var origin := (size - grid) * 0.5
	origin = Vector2(floorf(origin.x / float(pixel)) * float(pixel), floorf(origin.y / float(pixel)) * float(pixel))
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
