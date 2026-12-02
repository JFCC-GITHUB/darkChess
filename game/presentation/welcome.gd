class_name WelcomeScreen
extends Control

signal confirmed_pvp
signal confirmed_pvc(difficulty: String)
signal options_requested
signal stats_requested
signal cursor_moved
signal row_confirmed

const Colors = preload("res://presentation/theme.gd")
const Copy = preload("res://presentation/copy.gd")
const _TITLE_ROWS: PackedStringArray = ["two_players", "computer", "stats", "sound_options"]
const AiLevels = preload("res://engine/ai_levels.gd")
const _STRENGTH_ROWS: PackedStringArray = ["beginner", "casual", "standard", "challenging", "master", "back"]
const _DIFFICULTIES: PackedStringArray = AiLevels.IDS

var _list: String = "title"
var _index: int = 0
var _blink_on: bool = true
var _rows: Array[Control] = []
var _markers: Array[Label] = []

var _list_box: VBoxContainer
var _blink: Timer


func _ready() -> void:
	layout_mode = 1
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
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


func _gui_input(event: InputEvent) -> void:
	if not visible or not (event is InputEventMouseButton):
		return
	var mouse := event as InputEventMouseButton
	if not mouse.pressed or mouse.button_index != MOUSE_BUTTON_LEFT:
		return
	var hit := _row_at(mouse.global_position)
	if hit < 0:
		return
	_index = hit
	_blink_on = true
	_paint_markers()
	_confirm()
	accept_event()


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


func _anchor_fill(node: Control) -> void:
	node.layout_mode = 1
	node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _build() -> void:
	var backdrop := ColorRect.new()
	backdrop.color = Colors.CREAM
	_anchor_fill(backdrop)
	# Parent _draw runs after children that show behind it, so the frame stays on the cream.
	backdrop.show_behind_parent = true
	add_child(backdrop)

	var center := CenterContainer.new()
	_anchor_fill(center)
	add_child(center)

	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 28)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(column)

	var title := Label.new()
	title.text = Copy.text("title")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 72)
	title.add_theme_color_override("font_color", Colors.INK)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(title)

	_list_box = VBoxContainer.new()
	_list_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_list_box.add_theme_constant_override("separation", 10)
	_list_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_list_box)

	var credit := Label.new()
	credit.text = "v%s\nJFCC" % ProjectSettings.get_setting("application/config/version", "")
	credit.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	credit.add_theme_font_size_override("font_size", 20)
	credit.add_theme_color_override("font_color", Colors.INK)
	credit.mouse_filter = Control.MOUSE_FILTER_IGNORE
	credit.layout_mode = 1
	credit.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	credit.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	credit.grow_vertical = Control.GROW_DIRECTION_BEGIN
	credit.offset_right = -32
	credit.offset_bottom = -28
	add_child(credit)


func _rows_for_list() -> PackedStringArray:
	if _list == "strength":
		return _STRENGTH_ROWS
	return _TITLE_ROWS


func _show_list() -> void:
	for row in _rows:
		_list_box.remove_child(row)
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
		marker.add_theme_color_override("font_color", Colors.RED)
		marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var caption := Label.new()
		caption.text = Copy.text(name)
		caption.add_theme_font_size_override("font_size", 36)
		caption.add_theme_color_override("font_color", Colors.INK)
		caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(marker)
		row.add_child(Copy.make_icon(name, 2))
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
	cursor_moved.emit()


func _confirm() -> void:
	row_confirmed.emit()
	if _list == "title":
		if _index == 0:
			confirmed_pvp.emit()
		elif _index == 2:
			stats_requested.emit()
		elif _index == 3:
			options_requested.emit()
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


func _row_at(point: Vector2) -> int:
	for i in _rows.size():
		if _rows[i].get_global_rect().has_point(point):
			return i
	return -1
