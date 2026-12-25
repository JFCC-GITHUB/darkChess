class_name WelcomeScreen
extends Control

signal confirmed_pvp
signal confirmed_pvc(difficulty: String)
signal options_requested
signal stats_requested
signal cursor_moved
signal row_confirmed
signal view_changed(id: String)

const Colors = preload("res://presentation/theme.gd")
const Copy = preload("res://presentation/copy.gd")
const Scene = preload("res://presentation/sanguo_board_view.gd")
const _TITLE_ROWS: PackedStringArray = ["two_players", "computer", "rules", "view", "three_way", "stats", "sound_options"]
## 三方混戰 has a page of its own, so that it is never mistaken for the two-sided game.
const _THREE_ROWS: PackedStringArray = ["three_players", "three_computer", "three_rules", "back"]
const Types = preload("res://engine/types.gd")
## Title rows that pick one of several values; the value lives in the variable of the same name.
const _CHOICES := {"rules": ["standard", "chain", "dark"], "three_rules": ["standard", "chain", "dark"], "view": ["sanguo", "classic"]}
const AiLevels = preload("res://engine/ai_levels.gd")
const _STRENGTH_ROWS: PackedStringArray = ["beginner", "casual", "standard", "challenging", "master", "back"]
const _DIFFICULTIES: PackedStringArray = AiLevels.IDS

## Rules for the next match; kept while the game runs, standard at every launch.
var rules: String = "standard"
var three_rules: String = "standard"
## Whether the match being set up is 三方混戰.
var three := false
## How the match is drawn; main.gd remembers it between launches.
var view: String = "sanguo"

var _choice_labels := {}
var _list: String = "title"
var _index: int = 0
var _blink_on: bool = true
var _rows: Array[Control] = []
var _markers: Array[Label] = []

var _list_box: VBoxContainer
var _scene: Control
var _title: Label
var _help: Label
var _panel: PanelContainer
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
	_open_list("title")
	show()


## The rules picked for the kind of match being set up.
func match_rules() -> String:
	return three_rules if three else rules


func _open_list(list: String) -> void:
	_list = list
	if list != "strength":
		three = list == "three"
	_index = 0
	_blink_on = true
	_show_list()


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
	var name := _rows_for_list()[hit]
	if _CHOICES.has(name):
		for i in _choice_labels[name].size():
			if _choice_labels[name][i].get_global_rect().has_point(mouse.global_position):
				_index = hit
				_paint_markers()
				_set_choice(name, _CHOICES[name][i])
				accept_event()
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
	# The courtyard itself, with nobody on it, is the title's background.
	_scene = Scene.new()
	# Parent _draw runs after children that show behind it, so the frame stays on top.
	_scene.show_behind_parent = true
	add_child(_scene)
	_anchor_fill(_scene)
	_scene.portrait = size.y > size.x

	var center := CenterContainer.new()
	_anchor_fill(center)
	add_child(center)

	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(panel)
	_panel = panel

	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 24)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(column)

	var title := Label.new()
	_title = title
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Colors.set_text_size(title, 84)
	title.add_theme_constant_override("outline_size", 16)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(title)

	_help = _row_label(Copy.text("three_help"), 32)
	_help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_help)

	_list_box = VBoxContainer.new()
	_list_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_list_box.add_theme_constant_override("separation", 10)
	_list_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_list_box)

	var credit := Label.new()
	credit.text = "v%s\nJFCC" % ProjectSettings.get_setting("application/config/version", "")
	credit.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	Colors.set_text_size(credit, 28)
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
	return _THREE_ROWS if _list == "three" else _TITLE_ROWS


func _show_list() -> void:
	_title.text = Copy.text("three_way" if three else "title")
	_title.add_theme_color_override("font_color", Colors.GREEN if three else Colors.RED)
	_title.add_theme_color_override("font_outline_color", Color("0a2a14") if three else Color("2a0a0a"))
	_help.visible = _list == "three"
	_panel.add_theme_stylebox_override("panel", Colors.box(Color(Colors.CREAM, 0.93), Colors.GREEN if three else Colors.FRAME, 3, 28))
	_scene.short = 6 if three else 4
	queue_redraw()
	for row in _rows:
		_list_box.remove_child(row)
		row.queue_free()
	_rows.clear()
	_markers.clear()
	_choice_labels.clear()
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
		Colors.set_text_size(marker, 44)
		marker.add_theme_color_override("font_color", Colors.RED)
		marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(marker)
		if _CHOICES.has(name):
			_choice_labels[name] = []
			for id in _CHOICES[name]:
				var choice := _row_label(Copy.text("%s_%s" % [name.trim_prefix("three_"), id]), 36)
				row.add_child(choice)
				_choice_labels[name].append(choice)
		else:
			row.add_child(Copy.make_icon(name, 2))
			row.add_child(_row_label(Copy.text(name), 44))
		_list_box.add_child(row)
		_rows.append(row)
		_markers.append(marker)
	_paint_choices()
	_paint_markers()


func _row_label(text: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	Colors.set_text_size(label, font_size)
	label.add_theme_color_override("font_color", Colors.INK)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


## The chosen value of each row is lit orange.
func _paint_choices() -> void:
	for name in _choice_labels:
		for i in _choice_labels[name].size():
			var label: Label = _choice_labels[name][i]
			var on: bool = _CHOICES[name][i] == get(name)
			var box := Colors.box(Colors.CHOSEN if on else Colors.BUTTON, Colors.CHOSEN_EDGE if on else Colors.BUTTON_EDGE, 3 if on else 2, 8)
			box.content_margin_left = 16
			box.content_margin_right = 16
			label.add_theme_stylebox_override("normal", box)
			label.add_theme_color_override("font_color", Color.WHITE if on else Colors.INK)


func _set_choice(name: String, id: String) -> void:
	set(name, id)
	_paint_choices()
	row_confirmed.emit()
	if name == "view":
		view_changed.emit(id)


func _cycle_choice(name: String, delta: int) -> void:
	var values: Array = _CHOICES[name]
	_set_choice(name, values[posmod(values.find(get(name)) + delta, values.size())])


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
		KEY_LEFT, KEY_A, KEY_RIGHT, KEY_D:
			if not _CHOICES.has(_rows_for_list()[_index]):
				return false
			_cycle_choice(_rows_for_list()[_index], -1 if keycode == KEY_LEFT or keycode == KEY_A else 1)
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			_confirm()
		KEY_ESCAPE:
			if _list == "title":
				return false
			_go_back()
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
	var row := _rows_for_list()[_index]
	if _CHOICES.has(row):
		_cycle_choice(row, 1)
		return
	row_confirmed.emit()
	match row:
		"two_players", "three_players":
			confirmed_pvp.emit()
		"computer", "three_computer":
			_open_list("strength")
		"three_way":
			_open_list("three")
		"stats":
			stats_requested.emit()
		"sound_options":
			options_requested.emit()
		"back":
			_go_back()
		_:
			confirmed_pvc.emit(row)


func _go_back() -> void:
	_open_list("three" if _list == "strength" and three else "title")


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		if _scene != null:
			_scene.portrait = size.y > size.x
		queue_redraw()


func _draw() -> void:
	var t := 8.0
	if size.x <= t * 2.0 or size.y <= t * 2.0:
		return
	var frame := Colors.GREEN if three else Colors.FRAME
	draw_rect(Rect2(0, 0, size.x, t), frame)
	draw_rect(Rect2(0, size.y - t, size.x, t), frame)
	draw_rect(Rect2(0, 0, t, size.y), frame)
	draw_rect(Rect2(size.x - t, 0, t, size.y), frame)
	Copy.draw_ornament(self, size, t + 4.0)


func _row_at(point: Vector2) -> int:
	for i in _rows.size():
		if _rows[i].get_global_rect().has_point(point):
			return i
	return -1
