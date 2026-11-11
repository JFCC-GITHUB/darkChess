class_name BanqiHud
extends Control

# `Theme` is a native Godot class, so this preload cannot use that name.
const BanqiTheme = preload("res://presentation/theme.gd")

const _RED_GLYPHS := "帥仕相俥傌炮兵"
const _BLACK_GLYPHS := "將士象車馬包卒"

signal undo_pressed
signal resign_pressed
signal new_match_pressed
signal skip_toggled(on: bool)

var skip_fights: bool = false

var _turn_label: Label
var _colors_label: Label
var _red_tray_label: Label
var _black_tray_label: Label
var _quiet_label: Label
var _result_label: Label
var _skip_box: CheckBox


func _ready() -> void:
	var backdrop := ColorRect.new()
	backdrop.layout_mode = 1
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = BanqiTheme.CREAM
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)

	var box := VBoxContainer.new()
	box.layout_mode = 1
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.add_theme_constant_override("separation", 2)
	add_child(box)

	_turn_label = _ink_label()
	_colors_label = _ink_label()
	_quiet_label = _ink_label()
	_result_label = _ink_label()
	_result_label.visible = false
	box.add_child(_turn_label)
	box.add_child(_colors_label)
	_red_tray_label = _tray_row(box, "Red captured: ")
	_black_tray_label = _tray_row(box, "Black captured: ")
	box.add_child(_quiet_label)
	box.add_child(_result_label)

	var undo := _cream_button("Undo")
	undo.pressed.connect(func() -> void: undo_pressed.emit())
	box.add_child(undo)

	var resign := _cream_button("Resign")
	resign.pressed.connect(func() -> void: resign_pressed.emit())
	box.add_child(resign)

	var new_match := _cream_button("New match")
	new_match.pressed.connect(func() -> void: new_match_pressed.emit())
	box.add_child(new_match)

	_skip_box = CheckBox.new()
	_skip_box.text = "Fast/Skip Fight Animations"
	_ink_button_font(_skip_box)
	_skip_box.button_pressed = skip_fights
	_skip_box.toggled.connect(_on_skip_toggled)
	box.add_child(_skip_box)


func show_match(state: Dictionary, red_tray: String, black_tray: String) -> void:
	var turn := str(state.get("turn", ""))
	if turn == "":
		_turn_label.text = "Turn: unassigned"
	else:
		_turn_label.text = "Turn: %s" % turn
	_colors_label.text = _colors_line(state)
	_red_tray_label.text = red_tray
	_red_tray_label.add_theme_color_override("font_color", _tray_color(red_tray))
	_black_tray_label.text = black_tray
	_black_tray_label.add_theme_color_override("font_color", _tray_color(black_tray))
	_quiet_label.text = "Quiet plies: %d" % int(state.get("quiet_plies", 0))

	var status := str(state.get("status", "in_progress"))
	if status == "won":
		_result_label.text = "%s wins" % str(state.get("winner", ""))
		_result_label.visible = true
	elif status == "draw":
		_result_label.text = "Draw"
		_result_label.visible = true
	else:
		_result_label.visible = false


func set_hud_visible(on: bool) -> void:
	visible = on


func _on_skip_toggled(on: bool) -> void:
	skip_fights = on
	skip_toggled.emit(on)


func _colors_line(state: Dictionary) -> String:
	var mode := str(state.get("mode", ""))
	var first := str(state.get("first_player_color", ""))
	if mode == "pvc":
		if first == "":
			return "You: unassigned    Opponent: unassigned"
		var opponent := "black" if first == "red" else "red"
		return "You: %s    Opponent: %s" % [first, opponent]
	return "Red: red    Black: black"


func _ink_label() -> Label:
	var label := Label.new()
	label.add_theme_color_override("font_color", BanqiTheme.INK)
	return label


func _tray_row(box: VBoxContainer, caption: String) -> Label:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	var caption_label := _ink_label()
	caption_label.text = caption
	var glyphs := _ink_label()
	row.add_child(caption_label)
	row.add_child(glyphs)
	box.add_child(row)
	return glyphs


func _cream_button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	var style := StyleBoxFlat.new()
	style.bg_color = BanqiTheme.CREAM
	style.border_color = BanqiTheme.INK
	style.set_border_width_all(2)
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
