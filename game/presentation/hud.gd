class_name BanqiHud
extends Control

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
	var box := VBoxContainer.new()
	box.layout_mode = 1
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.add_theme_constant_override("separation", 2)
	add_child(box)

	_turn_label = Label.new()
	_colors_label = Label.new()
	_red_tray_label = Label.new()
	_black_tray_label = Label.new()
	_quiet_label = Label.new()
	_result_label = Label.new()
	_result_label.visible = false
	box.add_child(_turn_label)
	box.add_child(_colors_label)
	box.add_child(_red_tray_label)
	box.add_child(_black_tray_label)
	box.add_child(_quiet_label)
	box.add_child(_result_label)

	var undo := Button.new()
	undo.text = "Undo"
	undo.pressed.connect(func() -> void: undo_pressed.emit())
	box.add_child(undo)

	var resign := Button.new()
	resign.text = "Resign"
	resign.pressed.connect(func() -> void: resign_pressed.emit())
	box.add_child(resign)

	var new_match := Button.new()
	new_match.text = "New match"
	new_match.pressed.connect(func() -> void: new_match_pressed.emit())
	box.add_child(new_match)

	_skip_box = CheckBox.new()
	_skip_box.text = "Fast/Skip Fight Animations"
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
	_red_tray_label.text = "Red captured: %s" % red_tray
	_black_tray_label.text = "Black captured: %s" % black_tray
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
