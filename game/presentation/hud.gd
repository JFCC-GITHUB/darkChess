class_name BanqiHud
extends Control

# `Theme` is a native Godot class, so this preload cannot use that name.
const BanqiTheme = preload("res://presentation/theme.gd")

const Copy = preload("res://presentation/copy.gd")
const Types = preload("res://engine/types.gd")
const Match = preload("res://engine/match.gd")
## Text sizes of the panel: beside the board, and under it in a tall window (held in the hand).
const _WIDE_TEXT := 28
const _TALL_TEXT := 36
## Three trays leave less room for each.
const _THREE_TRAY_TEXT := 26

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
var _green_tray_label: Label
var _quiet_label: Label
var _result_label: Label
var _skip_mark: Control
var _stop_row: Control
var _columns: VBoxContainer
var _status: GridContainer
var _trays: GridContainer
var _actions: GridContainer
var _portrait := false
var _three := false
var _keys_help: Label
var _skip_label: Label
var _keys_wanted := false


func _ready() -> void:
	var backdrop := ColorRect.new()
	backdrop.layout_mode = 1
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = BanqiTheme.CREAM
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop.show_behind_parent = true
	add_child(backdrop)

	# Three grids one under another: status, captured pieces, actions. Their column counts change
	# with the window so that large text still fits.
	_columns = VBoxContainer.new()
	_columns.layout_mode = 1
	_columns.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_columns.offset_left = 16
	_columns.offset_top = 16
	_columns.offset_right = -16
	_columns.offset_bottom = -16
	_columns.add_theme_constant_override("separation", 4)
	add_child(_columns)
	_status = _grid()
	_trays = _grid()
	_actions = _grid()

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
	_status.add_child(_icon_row(_turn_icon, _turn_label))
	_status.add_child(_icon_row(_colors_icon, _colors_label))
	_colors_row_2 = _icon_row(_colors_icon_2, _colors_label_2)
	_status.add_child(_colors_row_2)
	_status.add_child(_icon_row(_quiet_icon, _quiet_label))
	_status.add_child(_icon_row(_result_icon, _result_label))
	_red_tray_label = _tray_row(_trays, "tray_red")
	_black_tray_label = _tray_row(_trays, "tray_black")
	_green_tray_label = _tray_row(_trays, "tray_green")

	var stop := _cream_button(Copy.text("stop_chain"))
	stop.pressed.connect(func() -> void: stop_pressed.emit())
	_stop_row = _button_row("stop_chain", stop)
	_stop_row.visible = false
	_actions.add_child(_stop_row)
	var stop_style := BanqiTheme.box(Color("c0392b"), BanqiTheme.CHOSEN_EDGE, 3, 10)
	for state_name in ["normal", "hover", "pressed", "focus", "disabled"]:
		stop.add_theme_stylebox_override(state_name, stop_style)

	var undo := _cream_button(Copy.text("undo"))
	undo.pressed.connect(func() -> void: undo_pressed.emit())
	_actions.add_child(_button_row("undo", undo))

	var resign := _cream_button(Copy.text("resign"))
	resign.pressed.connect(func() -> void: resign_pressed.emit())
	_actions.add_child(_button_row("resign", resign))

	var new_match := _cream_button(Copy.text("new_match"))
	new_match.pressed.connect(func() -> void: new_match_pressed.emit())
	_actions.add_child(_button_row("new_match", new_match))

	var sound := _cream_button(Copy.text("sound_options"))
	sound.pressed.connect(func() -> void: options_pressed.emit())
	_actions.add_child(_button_row("sound_options", sound))

	var skip_row := HBoxContainer.new()
	skip_row.add_theme_constant_override("separation", 8)
	skip_row.mouse_filter = Control.MOUSE_FILTER_STOP
	skip_row.gui_input.connect(_on_skip_input)
	_skip_mark = Control.new()
	_skip_mark.custom_minimum_size = Vector2(22, 22)
	_skip_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_skip_mark.draw.connect(_draw_skip_mark)
	var skip_label := _ink_label()
	_skip_label = skip_label
	skip_label.text = Copy.text("skip")
	skip_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	skip_row.add_child(_skip_mark)
	skip_row.add_child(Copy.make_icon("skip"))
	skip_row.add_child(skip_label)
	_columns.add_child(skip_row)
	_keys_help = _ink_label()
	_keys_help.text = Copy.text("keys_help")
	BanqiTheme.set_text_size(_keys_help, 24)
	_keys_help.visible = false
	_columns.add_child(_keys_help)


func show_match(state: Dictionary, red_tray: String, black_tray: String, green_tray: String = "") -> void:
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
	if _three != Types.is_three(state):
		_three = not _three
		_fit_trays()
	_red_tray_label.text = _rows_of(red_tray)
	_red_tray_label.add_theme_color_override("font_color", _tray_color(red_tray))
	_black_tray_label.text = _rows_of(black_tray)
	_red_tray_label.visible = red_tray != "" # an empty tray takes no line
	_black_tray_label.visible = black_tray != ""
	_black_tray_label.add_theme_color_override("font_color", _tray_color(black_tray))
	_green_tray_label.get_parent().visible = _three
	_green_tray_label.text = _rows_of(green_tray)
	_green_tray_label.visible = green_tray != ""
	_green_tray_label.add_theme_color_override("font_color", _tray_color(green_tray))
	_quiet_label.text = "%s %d" % [Copy.text("quiet"), int(state.get("quiet_plies", 0))]

	# Only the person holding the chain gets the stop button.
	_stop_row.visible = int(state.get("chain", -1)) >= 0 and state.get("status", "") == "in_progress" and not Match.is_ai_turn(state)

	fit.call_deferred()

	var result := Copy.result_id(state)
	_result_label.visible = result != ""
	_result_icon.visible = result != ""
	if result != "":
		_result_label.text = Copy.text(result)
		Copy.set_icon(_result_icon, result)


## Tall windows put the panel under the board, with bigger text for a phone.
func set_portrait(on: bool) -> void:
	if _portrait == on:
		return
	_portrait = on
	_status.columns = 2 if on else 1
	_actions.columns = 3 if on else 1
	for button in find_children("*", "Button", true, false):
		(button as Button).custom_minimum_size.y = 64 if on else 0 # thumb sized
	for node in find_children("*", "Control", true, false):
		if (node is Label or node is Button) and node != _keys_help:
			BanqiTheme.set_text_size(node, _TALL_TEXT if on else _WIDE_TEXT)
	if on:
		BanqiTheme.set_text_size(_skip_label, 30) # the longest line of the panel
	_fit_trays()


func _fit_trays() -> void:
	_trays.add_theme_constant_override("v_separation", 0 if _three else 4)
	_trays.columns = (3 if _three else 2) if _portrait else 1
	for label in _trays.find_children("*", "Label", true, false):
		BanqiTheme.set_text_size(label, _THREE_TRAY_TEXT if _three else (_TALL_TEXT if _portrait else _WIDE_TEXT))


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and _actions != null:
		fit.call_deferred()


func set_hud_visible(on: bool) -> void:
	visible = on


## Buttons share rows when one column is too tall; the key list gives way when a long game
## leaves no room for it.
func fit() -> void:
	var room := size.y - 32.0
	_actions.columns = 3 if _portrait else 1
	_keys_help.visible = false
	if _columns.get_combined_minimum_size().y > room and not _portrait:
		_actions.columns = 2
	_keys_help.visible = _keys_wanted
	if _keys_wanted and _columns.get_combined_minimum_size().y > room:
		_keys_help.visible = false


## Where a captured piece flies to. The tray's caption is there even while the tray is empty.
func tray_point(color: String) -> Vector2:
	var label: Label = {"red": _red_tray_label, "black": _black_tray_label, "green": _green_tray_label}[color]
	if label == null or not is_inside_tree():
		return Vector2(48, 96 if color == "red" else 128)
	var center := (label.get_parent() as Control).get_global_rect().get_center()
	return get_global_transform_with_canvas().affine_inverse() * center


## The key list shows only while the keyboard is in use.
func show_keys(on: bool) -> void:
	_keys_wanted = on
	fit()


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


func _grid() -> GridContainer:
	var grid := GridContainer.new()
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 4)
	_columns.add_child(grid)
	return grid


func _ink_label() -> Label:
	var label := Label.new()
	label.add_theme_color_override("font_color", BanqiTheme.INK)
	BanqiTheme.set_text_size(label, _WIDE_TEXT)
	return label


func _icon_row(icon: Control, label: Label) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 6)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)
	row.add_child(label)
	return row


func _button_row(id: String, button: Button) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 6)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(Copy.make_icon(id))
	row.add_child(button)
	return row


func _draw() -> void:
	Copy.draw_ornament(self, size, 2.0)


func _tray_row(box: Container, caption_id: String) -> Label:
	var stack := VBoxContainer.new()
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.add_theme_constant_override("separation", 0)
	var caption_label := _ink_label()
	caption_label.text = Copy.text(caption_id)
	var glyphs := _ink_label()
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
	var style := BanqiTheme.box(BanqiTheme.BUTTON, BanqiTheme.BUTTON_EDGE)
	for state_name in ["normal", "hover", "pressed", "focus", "disabled"]:
		button.add_theme_stylebox_override(state_name, style)
	_ink_button_font(button)
	BanqiTheme.set_text_size(button, _WIDE_TEXT)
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


## Eight captured pieces to a line, six where three trays stand side by side; fixed breaks let the panel know its height at once.
func _rows_of(glyphs: String) -> String:
	var lines := PackedStringArray()
	var wide := 6 if _three and _portrait else 8
	for i in range(0, glyphs.length(), wide):
		lines.append(glyphs.substr(i, wide))
	return "\n".join(lines)


## A one-side tray uses that side. A mix stays ink so both sides stay readable.
func _tray_color(glyphs: String) -> Color:
	for side in Copy.GLYPHS:
		var own := "".join(Copy.GLYPHS[side].values())
		if glyphs != "" and glyphs.lstrip(own) == "":
			return BanqiTheme.SIDES[side]
	return BanqiTheme.INK
