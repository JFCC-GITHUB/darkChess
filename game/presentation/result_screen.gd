class_name ResultScreen
extends Control

## Result overlay shown when a match ends: who won, moves, captures, why, and three actions.
## Reads a match summary only. It never touches the match.

signal new_match_requested
signal stats_requested
signal board_requested

const Colors = preload("res://presentation/theme.gd")
const Copy = preload("res://presentation/copy.gd")

const _ROWS: PackedStringArray = ["new_match", "stats", "view_board"]

var _index: int = 0
var _blink_on: bool = true
var _rows: Array[Control] = []
var _markers: Array[Label] = []
var _head_icon: Control
var _head_label: Label
var _lines: Array[Label] = []
var _blink: Timer
var _headline_id: String = ""


func _ready() -> void:
	layout_mode = 1
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()
	_blink = Timer.new()
	_blink.wait_time = 0.45
	_blink.timeout.connect(_toggle_marker)
	add_child(_blink)
	_blink.start()
	hide()


## Show the screen for a finished match. `human_color` is the player's side in a computer match, else "".
func open(summary: Dictionary, human_color: String) -> void:
	_headline_id = headline_id(summary, human_color)
	_head_label.text = Copy.text(_headline_id)
	Copy.set_icon(_head_icon, _headline_id)
	var reason_id := reason_phrase(summary)
	_lines[0].text = "%s  %d" % [Copy.text("moves"), int(summary.get("moves", 0))]
	_lines[1].text = "%s  %d" % [Copy.text("tray_red"), int(summary.get("captured_red", 0))]
	_lines[2].text = "%s  %d" % [Copy.text("tray_black"), int(summary.get("captured_black", 0))]
	var three: bool = summary.get("three", false)
	_lines[3].visible = three
	_lines[3].text = "%s  %d" % [Copy.text("tray_green"), int(summary.get("captured_green", 0))]
	_lines[4].text = Copy.text(reason_id) if reason_id != "" else ""
	if three and _headline_id == "you_lose": # which of the two computers won
		_lines[4].text = Copy.text("win_" + str(summary["winner"]))
	_index = 0
	_blink_on = true
	_paint_markers()
	show()
	move_to_front()


## Show the same screen again after the stats screen was closed.
func resume() -> void:
	show()
	move_to_front()


func suspend() -> void:
	hide()


func is_open() -> bool:
	return visible


func row_count() -> int:
	return _ROWS.size()


func row_ids() -> PackedStringArray:
	return _ROWS


func headline() -> String:
	return _head_label.text


func line_texts() -> PackedStringArray:
	var out := PackedStringArray()
	for line in _lines:
		if line.visible:
			out.append(line.text)
	return out


## Phrase id for the big line: the player's view in a computer match, else the side or a draw.
static func headline_id(summary: Dictionary, human_color: String) -> String:
	if str(summary.get("kind", "")) == "draw":
		return "draw"
	var winner := str(summary.get("winner", ""))
	if str(summary.get("mode", "")) == "pvc" and human_color != "":
		return "you_win" if winner == human_color else "you_lose"
	return "win_" + winner


static func reason_phrase(summary: Dictionary) -> String:
	match str(summary.get("reason", "")):
		"resign":
			return "resign"
		"capture-out":
			return "reason_capture"
		"last-standing":
			return "reason_last"
		"no-moves":
			return "reason_no_moves"
		"quiet-ply-limit":
			return "reason_draw"
	return ""


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey):
		return
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return
	if on_key(key.keycode):
		get_viewport().set_input_as_handled()


func _gui_input(event: InputEvent) -> void:
	if not visible or not (event is InputEventMouseButton):
		return
	var mouse := event as InputEventMouseButton
	if not mouse.pressed or mouse.button_index != MOUSE_BUTTON_LEFT:
		return
	for i in _rows.size():
		if _rows[i].get_global_rect().has_point(mouse.global_position):
			_index = i
			_blink_on = true
			_paint_markers()
			_activate()
			break
	accept_event()


func on_key(keycode: Key) -> bool:
	match keycode:
		KEY_UP, KEY_W:
			_move(-1)
		KEY_DOWN, KEY_S:
			_move(1)
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			_activate()
		KEY_ESCAPE:
			board_requested.emit()
		_:
			return false
	return true


func _build() -> void:
	var backdrop := ColorRect.new()
	backdrop.color = Color(Colors.CREAM, 0.88) # the finished board stays in sight
	_fill(backdrop)
	backdrop.show_behind_parent = true
	add_child(backdrop)

	var center := CenterContainer.new()
	_fill(center)
	add_child(center)

	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 20)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(column)

	var head := HBoxContainer.new()
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_theme_constant_override("separation", 12)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_head_icon = Copy.make_icon("draw", 4)
	_head_label = _label("", 72)
	head.add_child(_head_icon)
	head.add_child(_head_label)
	column.add_child(head)

	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 6)
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in 5:
		var line := _label("", 36)
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		info.add_child(line)
		_lines.append(line)
	column.add_child(info)

	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 10)
	list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(list)
	for id in _ROWS:
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 12)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var marker := _label(">", 40)
		marker.custom_minimum_size = Vector2(32, 0)
		marker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		marker.add_theme_color_override("font_color", Colors.RED)
		row.add_child(marker)
		row.add_child(Copy.make_icon(id, 2))
		row.add_child(_label(Copy.text(id), 40))
		list.add_child(row)
		_rows.append(row)
		_markers.append(marker)
	_paint_markers()


func _fill(node: Control) -> void:
	node.layout_mode = 1
	node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _label(text: String, size_px: int) -> Label:
	var label := Label.new()
	label.text = text
	Colors.set_text_size(label, size_px)
	label.add_theme_color_override("font_color", Colors.INK)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _paint_markers() -> void:
	for i in _markers.size():
		_markers[i].visible = i == _index and _blink_on


func _toggle_marker() -> void:
	_blink_on = not _blink_on
	_paint_markers()


func _move(delta: int) -> void:
	var next := _index + delta
	if next < 0 or next >= _ROWS.size():
		return
	_index = next
	_blink_on = true
	_paint_markers()


func _activate() -> void:
	match _ROWS[_index]:
		"new_match":
			new_match_requested.emit()
		"stats":
			stats_requested.emit()
		"view_board":
			board_requested.emit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()


func _draw() -> void:
	var t := 8.0
	if size.x <= t * 2.0 or size.y <= t * 2.0:
		return
	draw_rect(Rect2(0, 0, size.x, t), Colors.FRAME)
	draw_rect(Rect2(0, size.y - t, size.x, t), Colors.FRAME)
	draw_rect(Rect2(0, 0, t, size.y), Colors.FRAME)
	draw_rect(Rect2(size.x - t, 0, t, size.y), Colors.FRAME)
	Copy.draw_ornament(self, size, t + 4.0)
