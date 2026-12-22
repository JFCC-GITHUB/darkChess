class_name BanqiHud
extends Control

# `Theme` is a native Godot class, so this preload cannot use that name.
const BanqiTheme = preload("res://presentation/theme.gd")

const Copy = preload("res://presentation/copy.gd")

const _RED_GLYPHS := "帥仕相俥傌炮兵"
const _BLACK_GLYPHS := "將士象車馬包卒"

signal undo_pressed
signal resign_pressed
signal new_match_pressed
signal skip_toggled(on: bool)
signal options_pressed
signal stop_pressed

var skip_fights: bool = false

var _turn_label: Label
var _colors_label: Label
var _colors_label_2: Label
var _colors_row_2: Control
var _turn_icon: Control
var _colors_icon: Control
var _colors_icon_2: Control
var _quiet_icon: Control
var _result_icon: Control
var _red_tray_label: Label
var _black_tray_label: Label
var _quiet_label: Label
var _result_label: Label
var _skip_mark: Control
var _stop_row: Control
var _columns: BoxContainer
var _keys_help: Label


func _ready() -> void:
	var backdrop := ColorRect.new()
	backdrop.layout_mode = 1
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = BanqiTheme.CREAM
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop.show_behind_parent = true
	add_child(backdrop)

	# Status above the actions; side by side when the panel is wide (tall windows).
	_columns = BoxContainer.new()
	_columns.vertical = true
	_columns.layout_mode = 1
	_columns.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_columns.offset_left = 16
	_columns.offset_top = 16
	_columns.offset_right = -16
	_columns.offset_bottom = -16
	_columns.add_theme_constant_override("separation", 8)
	add_child(_columns)
	var box := _column()
	var actions := _column()

	_turn_label = _ink_label()
	_colors_label = _ink_label()
	_colors_label_2 = _ink_label()
	_quiet_label = _ink_label()
	_result_label = _ink_label()
	_turn_icon = Copy.make_icon("turn_none")
	_colors_icon = Copy.make_icon("sides_pvp")
	_colors_icon_2 = Copy.make_icon("opponent_none")
	_quiet_icon = Copy.make_icon("quiet")
	_result_icon = Copy.make_icon("draw")
	_result_label.visible = false
	_result_icon.visible = false
	box.add_child(_icon_row(_turn_icon, _turn_label))
	box.add_child(_icon_row(_colors_icon, _colors_label))
	_colors_row_2 = _icon_row(_colors_icon_2, _colors_label_2)
	box.add_child(_colors_row_2)
	_red_tray_label = _tray_row(box, "tray_red")
	_black_tray_label = _tray_row(box, "tray_black")
	box.add_child(_icon_row(_quiet_icon, _quiet_label))
	box.add_child(_icon_row(_result_icon, _result_label))

	var stop := _cream_button(Copy.text("stop_chain"))
	stop.pressed.connect(func() -> void: stop_pressed.emit())
	_stop_row = _button_row("stop_chain", stop)
	_stop_row.visible = false
	actions.add_child(_stop_row)
	var stop_style := (stop.get_theme_stylebox("normal") as StyleBoxFlat).duplicate() as StyleBoxFlat
	stop_style.border_color = BanqiTheme.RED
	stop_style.set_border_width_all(4)
	stop_style.set_content_margin_all(10)
	for state_name in ["normal", "hover", "pressed", "focus", "disabled"]:
		stop.add_theme_stylebox_override(state_name, stop_style)

	var undo := _cream_button(Copy.text("undo"))
	undo.pressed.connect(func() -> void: undo_pressed.emit())
	actions.add_child(_button_row("undo", undo))

	var resign := _cream_button(Copy.text("resign"))
	resign.pressed.connect(func() -> void: resign_pressed.emit())
	actions.add_child(_button_row("resign", resign))

	var new_match := _cream_button(Copy.text("new_match"))
	new_match.pressed.connect(func() -> void: new_match_pressed.emit())
	actions.add_child(_button_row("new_match", new_match))

	var sound := _cream_button(Copy.text("sound_options"))
	sound.pressed.connect(func() -> void: options_pressed.emit())
	actions.add_child(_button_row("sound_options", sound))

	var skip_row := HBoxContainer.new()
	skip_row.add_theme_constant_override("separation", 8)
	skip_row.mouse_filter = Control.MOUSE_FILTER_STOP
	skip_row.gui_input.connect(_on_skip_input)
	_skip_mark = Control.new()
	_skip_mark.custom_minimum_size = Vector2(22, 22)
	_skip_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_skip_mark.draw.connect(_draw_skip_mark)
	var skip_label := _ink_label()
	skip_label.text = Copy.text("skip")
	skip_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	skip_row.add_child(_skip_mark)
	skip_row.add_child(Copy.make_icon("skip"))
	skip_row.add_child(skip_label)
	actions.add_child(skip_row)
	_keys_help = _ink_label()
	_keys_help.text = Copy.text("keys_help")
	_keys_help.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	_keys_help.add_theme_font_size_override("font_size", 18)
	_keys_help.visible = false
	box.add_child(_keys_help)


func show_match(state: Dictionary, red_tray: String, black_tray: String) -> void:
	var turn_key := Copy.turn_id(str(state.get("turn", "")))
	_turn_label.text = Copy.text(turn_key)
	Copy.set_icon(_turn_icon, turn_key)
	var sides := Copy.side_ids(state)
	_colors_label.text = Copy.text(sides[0])
	Copy.set_icon(_colors_icon, sides[0])
	var two := sides.size() > 1
	_colors_row_2.visible = two
	if two:
		_colors_label_2.text = Copy.text(sides[1])
		Copy.set_icon(_colors_icon_2, sides[1])
	_red_tray_label.text = red_tray
	_red_tray_label.add_theme_color_override("font_color", _tray_color(red_tray))
	_black_tray_label.text = black_tray
	_black_tray_label.add_theme_color_override("font_color", _tray_color(black_tray))
	_quiet_label.text = "%s %d" % [Copy.text("quiet"), int(state.get("quiet_plies", 0))]

	# Only the person holding the chain gets the stop button.
	var ai_turn: bool = state.get("mode", "") == "pvc" and state.get("turn", "") == state.get("ai_color", "")
	_stop_row.visible = int(state.get("chain", -1)) >= 0 and state.get("status", "") == "in_progress" and not ai_turn

	var result := Copy.result_id(state)
	_result_label.visible = result != ""
	_result_icon.visible = result != ""
	if result != "":
		_result_label.text = Copy.text(result)
		Copy.set_icon(_result_icon, result)


## Tall windows put the panel under the board, with bigger text for a phone.
func set_portrait(on: bool) -> void:
	if _columns.vertical != on:
		return
	_columns.vertical = not on
	for button in find_children("*", "Button", true, false):
		(button as Button).custom_minimum_size.y = 64 if on else 0 # thumb sized
	if on:
		var big := Theme.new()
		big.default_font_size = 28
		theme = big
	else:
		theme = null


func set_hud_visible(on: bool) -> void:
	visible = on


func tray_point(color: String) -> Vector2:
	var label: Label = _red_tray_label if color == "red" else _black_tray_label
	if label == null or not is_inside_tree():
		return Vector2(48, 96 if color == "red" else 128)
	var center := label.get_global_rect().get_center()
	return get_global_transform_with_canvas().affine_inverse() * center


## The key list shows only while the keyboard is in use.
func show_keys(on: bool) -> void:
	_keys_help.visible = on


func toggle_skip() -> void:
	skip_fights = not skip_fights
	skip_toggled.emit(skip_fights)
	if _skip_mark != null:
		_skip_mark.queue_redraw()


func _on_skip_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		if mouse.pressed and mouse.button_index == MOUSE_BUTTON_LEFT:
			toggle_skip()
			get_viewport().set_input_as_handled()


func _draw_skip_mark() -> void:
	if _skip_mark == null:
		return
	var box := _skip_mark.size
	if box.x < 4.0 or box.y < 4.0:
		return
	_skip_mark.draw_rect(Rect2(0, 0, box.x, 2), BanqiTheme.INK)
	_skip_mark.draw_rect(Rect2(0, box.y - 2, box.x, 2), BanqiTheme.INK)
	_skip_mark.draw_rect(Rect2(0, 0, 2, box.y), BanqiTheme.INK)
	_skip_mark.draw_rect(Rect2(box.x - 2, 0, 2, box.y), BanqiTheme.INK)
	if skip_fights:
		_skip_mark.draw_rect(Rect2(5, 5, box.x - 10, box.y - 10), BanqiTheme.INK)


func _column() -> VBoxContainer:
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 8)
	_columns.add_child(column)
	return column


func _ink_label() -> Label:
	var label := Label.new()
	label.add_theme_color_override("font_color", BanqiTheme.INK)
	return label


func _icon_row(icon: Control, label: Label) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)
	row.add_child(label)
	return row


func _button_row(id: String, button: Button) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(Copy.make_icon(id))
	row.add_child(button)
	return row


func _draw() -> void:
	Copy.draw_ornament(self, size, 2.0)


func _tray_row(box: VBoxContainer, caption_id: String) -> Label:
	var stack := VBoxContainer.new()
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.add_theme_constant_override("separation", 0)
	var caption_label := _ink_label()
	caption_label.text = Copy.text(caption_id)
	var glyphs := _ink_label()
	glyphs.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	glyphs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.add_child(_icon_row(Copy.make_icon(caption_id), caption_label))
	stack.add_child(glyphs)
	box.add_child(stack)
	return glyphs


func _cream_button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	# Keys belong to the board, the title, and the sound overlay, never to a focused button.
	button.focus_mode = Control.FOCUS_NONE
	var style := StyleBoxFlat.new()
	style.bg_color = BanqiTheme.CREAM
	style.border_color = BanqiTheme.INK
	style.set_border_width_all(2)
	style.set_corner_radius_all(0)
	style.set_content_margin_all(6)
	for state_name in ["normal", "hover", "pressed", "focus", "disabled"]:
		button.add_theme_stylebox_override(state_name, style)
	_ink_button_font(button)
	return button


func _ink_button_font(control: Control) -> void:
	for color_name in [
		"font_color",
		"font_hover_color",
		"font_pressed_color",
		"font_hover_pressed_color",
		"font_focus_color",
		"font_disabled_color",
	]:
		control.add_theme_color_override(color_name, BanqiTheme.INK)


## A one-side tray uses that side. A mix stays ink so both sides stay readable.
func _tray_color(glyphs: String) -> Color:
	if glyphs == "":
		return BanqiTheme.INK
	var side := ""
	for i in glyphs.length():
		var ch := glyphs.substr(i, 1)
		var found := ""
		if _RED_GLYPHS.contains(ch):
			found = "red"
		elif _BLACK_GLYPHS.contains(ch):
			found = "black"
		else:
			return BanqiTheme.INK
		if side == "":
			side = found
		elif side != found:
			return BanqiTheme.INK
	if side == "red":
		return BanqiTheme.RED
	return BanqiTheme.BLACK
