class_name StatsScreen
extends Control

## Stats overlay: overall and per-difficulty record, two-player totals, and a confirmed reset.
## It edits the stats dictionary it was given only when the reset is confirmed.

signal closed
signal reset_confirmed

const Colors = preload("res://presentation/theme.gd")
const Copy = preload("res://presentation/copy.gd")
const Stats = preload("res://engine/stats.gd")

const PLACEHOLDER := "—"
const _LEVELS: PackedStringArray = ["beginner", "casual", "standard", "challenging", "master"]
const _HEADS: PackedStringArray = ["games", "wins", "losses", "draws", "win_rate", "streak", "best_streak"]
const _MENU: PackedStringArray = ["reset_stats", "back"]
const _CONFIRM: PackedStringArray = ["confirm", "cancel"]

var stats: Dictionary = {}

var _confirming: bool = false
var _index: int = 0
var _blink_on: bool = true
var _cells: Array = []
var _pvp_label: Label
var _prompt: Label
var _rows: Dictionary = {}
var _markers: Dictionary = {}
var _blink: Timer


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


func open(current: Dictionary) -> void:
	stats = current
	_confirming = false
	_index = 0
	_blink_on = true
	refresh()
	show()
	move_to_front()


func close() -> void:
	if not visible:
		return
	hide()
	closed.emit()


func is_open() -> bool:
	return visible


func is_confirming() -> bool:
	return _confirming


func row_ids() -> PackedStringArray:
	return _CONFIRM if _confirming else _MENU


func pvp_text() -> String:
	return _pvp_label.text


## Table text: one PackedStringArray per row (overall, then each level), starting with the row name.
func table() -> Array:
	var out: Array = []
	for row in _cells:
		var texts := PackedStringArray()
		for cell in row:
			texts.append((cell as Label).text)
		out.append(texts)
	return out


static func rate_text(entry: Dictionary) -> String:
	var rate := Stats.rate(entry)
	if rate < 0.0:
		return PLACEHOLDER
	return "%d%%" % int(round(rate * 100.0))


func refresh() -> void:
	var diff: Dictionary = stats.get("difficulty", {})
	var entries: Array = [stats.get("overall", {})]
	for level in _LEVELS:
		entries.append(diff.get(level, {}))
	for r in entries.size():
		var e: Dictionary = entries[r]
		var row: Array = _cells[r]
		row[1].text = str(int(e.get("games", 0)))
		row[2].text = str(int(e.get("wins", 0)))
		row[3].text = str(int(e.get("losses", 0)))
		row[4].text = str(int(e.get("draws", 0)))
		row[5].text = rate_text(e) if int(e.get("games", 0)) > 0 else PLACEHOLDER
		row[6].text = str(int(e.get("streak", 0)))
		row[7].text = str(int(e.get("best", 0)))
	var pvp: Dictionary = stats.get("pvp", {})
	_pvp_label.text = "%s  %s %d  %s %d  %s %d  %s %d" % [
		Copy.text("two_players"), Copy.text("games"), int(pvp.get("games", 0)),
		Copy.text("win_red"), int(pvp.get("red_wins", 0)),
		Copy.text("win_black"), int(pvp.get("black_wins", 0)),
		Copy.text("draw"), int(pvp.get("draws", 0))]
	_prompt.visible = _confirming
	for id in _rows:
		_rows[id].visible = row_ids().has(id)
	_paint_markers()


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
	var ids := row_ids()
	for i in ids.size():
		if _rows[ids[i]].get_global_rect().has_point(mouse.global_position):
			_index = i
			_blink_on = true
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
			if _confirming:
				_set_confirming(false)
			else:
				close()
		_:
			return false
	return true


func _build() -> void:
	var backdrop := ColorRect.new()
	backdrop.color = Colors.CREAM
	_fill(backdrop)
	backdrop.show_behind_parent = true
	add_child(backdrop)

	var center := CenterContainer.new()
	_fill(center)
	add_child(center)

	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 14)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(column)

	var head := HBoxContainer.new()
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_theme_constant_override("separation", 12)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(Copy.make_icon("stats", 3))
	head.add_child(_label(Copy.text("stats"), 48))
	column.add_child(head)

	var grid := GridContainer.new()
	grid.columns = 8
	grid.add_theme_constant_override("h_separation", 22)
	grid.add_theme_constant_override("v_separation", 6)
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(grid)
	grid.add_child(_label("", 24))
	for id in _HEADS:
		grid.add_child(_label(Copy.text(id), 24))
	var names: Array = ["overall"]
	names.append_array(_LEVELS)
	for id in names:
		var row: Array = [_label(Copy.text(id), 24)]
		grid.add_child(row[0])
		for i in _HEADS.size():
			var cell := _label("", 24)
			cell.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			grid.add_child(cell)
			row.append(cell)
		_cells.append(row)

	_pvp_label = _label("", 24)
	_pvp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_pvp_label)

	_prompt = _label(Copy.text("confirm_reset"), 32)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.add_theme_color_override("font_color", Colors.RED)
	column.add_child(_prompt)

	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 8)
	list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(list)
	var all := Array(_MENU) + Array(_CONFIRM)
	for id in all:
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 12)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var marker := _label(">", 32)
		marker.custom_minimum_size = Vector2(32, 0)
		marker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		marker.add_theme_color_override("font_color", Colors.RED)
		row.add_child(marker)
		row.add_child(Copy.make_icon(id, 2))
		row.add_child(_label(Copy.text(id), 32))
		list.add_child(row)
		_rows[id] = row
		_markers[id] = marker


func _fill(node: Control) -> void:
	node.layout_mode = 1
	node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _label(text: String, size_px: int) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size_px)
	label.add_theme_color_override("font_color", Colors.INK)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _paint_markers() -> void:
	var ids := row_ids()
	for id in _markers:
		_markers[id].visible = _blink_on and _index < ids.size() and ids[_index] == id


func _toggle_marker() -> void:
	_blink_on = not _blink_on
	_paint_markers()


func _move(delta: int) -> void:
	var next := _index + delta
	if next < 0 or next >= row_ids().size():
		return
	_index = next
	_blink_on = true
	_paint_markers()


func _set_confirming(on: bool) -> void:
	_confirming = on
	_index = 1 if on else 0  # the safe choice, cancel, is preselected
	_blink_on = true
	refresh()


func _activate() -> void:
	match row_ids()[_index]:
		"reset_stats":
			_set_confirming(true)
		"back":
			close()
		"confirm":
			var fresh := Stats.empty()
			stats.clear()
			stats.merge(fresh)
			_set_confirming(false)
			reset_confirmed.emit()
		"cancel":
			_set_confirming(false)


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
