class_name SoundOptions
extends Control

## Sound options overlay: 音樂, 音樂音量, 音效, 音效音量, 全部靜音, 返回.
## Reads and writes only the audio options. It never touches the match.

signal closed

const Colors = preload("res://presentation/theme.gd")
const Copy = preload("res://presentation/copy.gd")

const _ROWS: Array = [
	{"id": "music", "kind": "box"},
	{"id": "music_level", "kind": "level"},
	{"id": "effects", "kind": "box"},
	{"id": "effects_level", "kind": "level"},
	{"id": "mute_all", "kind": "box"},
	{"id": "back", "kind": "back"},
]
const _BLOCK := 12
const _GAP := 4

var audio: Node = null

var _index: int = 0
var _blink_on: bool = true
var _rows: Array[Control] = []
var _markers: Array[Label] = []
var _widgets: Array[Control] = []
var _minus: Array[Control] = []
var _plus: Array[Control] = []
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


func setup(game_audio: Node) -> void:
	audio = game_audio


func open() -> void:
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


func row_count() -> int:
	return _ROWS.size()


## Redraw the boxes, the level blocks, and the red mark from the audio options.
func refresh() -> void:
	for widget in _widgets:
		if widget != null:
			widget.queue_redraw()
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
	var hit := _row_at(mouse.global_position)
	if hit >= 0:
		_index = hit
		_blink_on = true
		if _ROWS[hit]["kind"] == "level":
			if _minus[hit].get_global_rect().has_point(mouse.global_position):
				_adjust(-1)
			elif _plus[hit].get_global_rect().has_point(mouse.global_position):
				_adjust(1)
			else:
				_activate()
		else:
			_activate()
		refresh()
	accept_event()


func on_key(keycode: Key) -> bool:
	match keycode:
		KEY_UP, KEY_W:
			_move(-1)
		KEY_DOWN, KEY_S:
			_move(1)
		KEY_LEFT, KEY_A:
			_side(-1)
		KEY_RIGHT, KEY_D:
			_side(1)
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			_activate()
		KEY_ESCAPE:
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
	column.add_theme_constant_override("separation", 20)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(column)

	var head := HBoxContainer.new()
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_theme_constant_override("separation", 12)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(Copy.make_icon("sound_options", 3))
	head.add_child(_label(Copy.text("sound_options"), 48))
	column.add_child(head)

	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 10)
	list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(list)

	for i in _ROWS.size():
		var spec: Dictionary = _ROWS[i]
		var id := str(spec["id"])
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var marker := _label(">", 32)
		marker.custom_minimum_size = Vector2(32, 0)
		marker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		marker.add_theme_color_override("font_color", Colors.RED)
		row.add_child(marker)
		row.add_child(Copy.make_icon(id, 2))
		var caption := _label(Copy.text(id), 32)
		caption.custom_minimum_size = Vector2(190, 0)
		row.add_child(caption)
		var widget: Control = null
		var minus: Control = null
		var plus: Control = null
		if spec["kind"] != "back":
			widget = Control.new()
			widget.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if spec["kind"] == "box":
			widget.custom_minimum_size = Vector2(28, 28)
			widget.draw.connect(_draw_box.bind(widget, id))
			row.add_child(widget)
		elif spec["kind"] == "level":
			var strip := HBoxContainer.new()
			strip.add_theme_constant_override("separation", 10)
			strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
			minus = _label("-", 32)
			plus = _label("+", 32)
			widget.custom_minimum_size = Vector2(audio_levels() * (_BLOCK + _GAP), 28)
			widget.draw.connect(_draw_level.bind(widget, id))
			strip.add_child(minus)
			strip.add_child(widget)
			strip.add_child(plus)
			row.add_child(strip)
		list.add_child(row)
		_rows.append(row)
		_markers.append(marker)
		_widgets.append(widget)
		_minus.append(minus)
		_plus.append(plus)
	_paint_markers()


func audio_levels() -> int:
	return 10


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


func _side(delta: int) -> void:
	var kind: String = _ROWS[_index]["kind"]
	if kind == "level":
		_adjust(delta)
	elif kind == "box":
		_activate()


func _activate() -> void:
	var id := str(_ROWS[_index]["id"])
	var kind: String = _ROWS[_index]["kind"]
	if kind == "back":
		close()
		return
	if audio == null:
		return
	if kind == "box":
		match id:
			"music":
				audio.set_music_on(not audio.music_on)
			"effects":
				audio.set_effects_on(not audio.effects_on)
			"mute_all":
				audio.set_mute_all(not audio.mute_all)
		audio.play("click")
	else:
		# Enter on a level steps it up and wraps back to silence.
		var level := _level(id)
		_set_level(id, 0 if level >= audio_levels() else level + 1)
		audio.play("tick")
	refresh()


func _adjust(delta: int) -> void:
	if audio == null:
		return
	var id := str(_ROWS[_index]["id"])
	_set_level(id, _level(id) + delta)
	audio.play("tick")
	refresh()


func _level(id: String) -> int:
	if audio == null:
		return 0
	return audio.music_level if id == "music_level" else audio.effects_level


func _set_level(id: String, level: int) -> void:
	if id == "music_level":
		audio.set_music_level(level)
	else:
		audio.set_effects_level(level)


func _is_on(id: String) -> bool:
	if audio == null:
		return false
	match id:
		"music":
			return audio.music_on
		"effects":
			return audio.effects_on
		"mute_all":
			return audio.mute_all
	return false


func _draw_box(widget: Control, id: String) -> void:
	var box := widget.size
	if box.x < 4.0 or box.y < 4.0:
		return
	widget.draw_rect(Rect2(0, 0, box.x, 2), Colors.INK)
	widget.draw_rect(Rect2(0, box.y - 2, box.x, 2), Colors.INK)
	widget.draw_rect(Rect2(0, 0, 2, box.y), Colors.INK)
	widget.draw_rect(Rect2(box.x - 2, 0, 2, box.y), Colors.INK)
	if _is_on(id):
		widget.draw_rect(Rect2(6, 6, box.x - 12, box.y - 12), Colors.INK)


func _draw_level(widget: Control, id: String) -> void:
	var level := _level(id)
	var tint := Colors.RED if id == "effects_level" else Colors.INK
	for i in audio_levels():
		var rect := Rect2(i * (_BLOCK + _GAP), 0, _BLOCK, widget.size.y)
		widget.draw_rect(rect, tint if i < level else Colors.FRAME)


func _row_at(point: Vector2) -> int:
	for i in _rows.size():
		if _rows[i].get_global_rect().has_point(point):
			return i
	return -1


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
