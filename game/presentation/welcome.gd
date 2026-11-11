class_name WelcomeScreen
extends Control

signal confirmed_pvp
signal confirmed_pvc(difficulty: String)

const _TITLE_ROWS: PackedStringArray = ["Two players", "Versus computer"]
const _STRENGTH_ROWS: PackedStringArray = ["Casual", "Standard", "Challenging", "Back"]
const _DIFFICULTIES: PackedStringArray = ["casual", "standard", "challenging"]

var _list: String = "title"
var _index: int = 0
var _blink_on: bool = true
var _rows: Array[Control] = []
var _markers: Array[Label] = []

var _list_box: VBoxContainer
var _blink: Timer


func _ready() -> void:
	_fill_screen_if_needed()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()
	_show_list()
	_blink = Timer.new()
	_blink.wait_time = 0.45
	_blink.timeout.connect(_toggle_marker)
	add_child(_blink)
	_blink.start()


func open_title() -> void:
	_list = "title"
	_index = 0
	_blink_on = true
	_show_list()
	show()


func is_open() -> bool:
	return visible


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey:
		var key := event as InputEventKey
		if not key.pressed or key.echo:
			return
		if _on_key(key.keycode):
			get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		if not mouse.pressed or mouse.button_index != MOUSE_BUTTON_LEFT:
			return
		var hit := _row_at(mouse.position)
		if hit < 0:
			return
		_index = hit
		_blink_on = true
		_paint_markers()
		_confirm()
		get_viewport().set_input_as_handled()


func _fill_screen_if_needed() -> void:
	var already := (
		is_equal_approx(anchor_left, 0.0)
		and is_equal_approx(anchor_top, 0.0)
		and is_equal_approx(anchor_right, 1.0)
		and is_equal_approx(anchor_bottom, 1.0)
		and is_equal_approx(offset_left, 0.0)
		and is_equal_approx(offset_top, 0.0)
		and is_equal_approx(offset_right, 0.0)
		and is_equal_approx(offset_bottom, 0.0)
	)
	if not already:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _build() -> void:
	var backdrop := ColorRect.new()
	backdrop.color = Color(0.04, 0.05, 0.06)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 28)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(column)

	var title := Label.new()
	title.text = "暗棋"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 72)
	title.add_theme_color_override("font_color", Color(0.93, 0.86, 0.55))
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(title)

	_list_box = VBoxContainer.new()
	_list_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_list_box.add_theme_constant_override("separation", 10)
	_list_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_list_box)


func _rows_for_list() -> PackedStringArray:
	if _list == "strength":
		return _STRENGTH_ROWS
	return _TITLE_ROWS


func _show_list() -> void:
	for row in _rows:
		row.queue_free()
	_rows.clear()
	_markers.clear()
	var names := _rows_for_list()
	if _index >= names.size():
		_index = 0
	for name in names:
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 12)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var marker := Label.new()
		marker.text = ">"
		marker.custom_minimum_size = Vector2(36, 0)
		marker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		marker.add_theme_font_size_override("font_size", 36)
		marker.add_theme_color_override("font_color", Color(0.95, 0.78, 0.28))
		marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var caption := Label.new()
		caption.text = name
		caption.add_theme_font_size_override("font_size", 36)
		caption.add_theme_color_override("font_color", Color(0.9, 0.9, 0.86))
		caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(marker)
		row.add_child(caption)
		_list_box.add_child(row)
		_rows.append(row)
		_markers.append(marker)
	_paint_markers()


func _paint_markers() -> void:
	for i in _markers.size():
		var marker := _markers[i]
		marker.text = ">"
		marker.visible = i == _index and _blink_on


func _toggle_marker() -> void:
	_blink_on = not _blink_on
	_paint_markers()


func _on_key(keycode: Key) -> bool:
	match keycode:
		KEY_UP, KEY_W:
			_move(-1)
		KEY_DOWN, KEY_S:
			_move(1)
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			_confirm()
		KEY_ESCAPE:
			if _list != "strength":
				return false
			_go_title()
		_:
			return false
	return true


func _move(delta: int) -> void:
	var last := _rows_for_list().size() - 1
	var next := _index + delta
	if next < 0 or next > last:
		return
	_index = next
	_blink_on = true
	_paint_markers()


func _confirm() -> void:
	if _list == "title":
		if _index == 0:
			confirmed_pvp.emit()
		else:
			_list = "strength"
			_index = 0
			_blink_on = true
			_show_list()
		return
	if _index >= _DIFFICULTIES.size():
		_go_title()
		return
	confirmed_pvc.emit(_DIFFICULTIES[_index])


func _go_title() -> void:
	_list = "title"
	_index = 0
	_blink_on = true
	_show_list()


func _row_at(point: Vector2) -> int:
	for i in _rows.size():
		if _rows[i].get_global_rect().has_point(point):
			return i
	return -1
