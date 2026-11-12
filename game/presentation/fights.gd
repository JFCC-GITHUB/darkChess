class_name FightLayer
extends Control

signal finished

var playing: bool = false

const _NORMAL_SEC := 1.2
const _FAST_SEC := 0.12

var _kind: String = ""
var _from: Vector2 = Vector2.ZERO
var _to: Vector2 = Vector2.ZERO
var _tray: Vector2 = Vector2.ZERO
var _glyph: String = ""
var _ink: Color = Color.WHITE
var _t: float = 0.0
var _speed: float = 1.0
var _show_end: bool = false

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func play(kind: String, from_pos: Vector2, to_pos: Vector2, tray_pos: Vector2, glyph: String, ink: Color, fast: bool) -> void:
	_kind = kind
	_from = from_pos
	_to = to_pos
	_tray = tray_pos
	_glyph = glyph
	_ink = ink
	_t = 0.0
	_speed = 1.0 / (_FAST_SEC if fast else _NORMAL_SEC)
	_show_end = false
	playing = true
	set_process(true)
	queue_redraw()

func skip_now() -> void:
	if not playing:
		return
	var remain := (1.0 - _t) / _speed
	if remain > _FAST_SEC:
		_speed = (1.0 - _t) / _FAST_SEC

func abort() -> void:
	if not playing:
		return
	playing = false
	_show_end = false
	_t = 0.0
	_glyph = ""
	queue_redraw()
	finished.emit()

func _process(delta: float) -> void:
	if _show_end and not playing:
		_show_end = false
		_glyph = ""
		queue_redraw()
		return
	if not playing:
		return
	_t = minf(1.0, _t + _speed * delta)
	if _t >= 1.0:
		_complete()
	queue_redraw()

func _complete() -> void:
	if not playing:
		return
	playing = false
	_t = 1.0
	_show_end = true
	queue_redraw()
	finished.emit()

func _draw() -> void:
	if _glyph.is_empty():
		return
	if not playing and not _show_end:
		return
	_draw_glyph()
	if not playing:
		return
	match _kind:
		"melee":
			_draw_melee()
		"artillery":
			_draw_artillery()
		"royal":
			_draw_royal()
		"giant-slayer":
			_draw_giant()

func _draw_glyph() -> void:
	if _glyph.is_empty():
		return
	var font := ThemeDB.fallback_font
	var font_size := 32
	var pos := _tray if _t >= 1.0 else _to.lerp(_tray, _smooth(_t))
	var text_size := font.get_string_size(_glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var baseline := pos - Vector2(text_size.x * 0.5, -text_size.y * 0.3)
	draw_string(font, baseline, _glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, _ink)

func _draw_melee() -> void:
	const Theme = preload("res://presentation/theme.gd")
	var slash_u := clampf(_t / 0.45, 0.0, 1.0)
	var slash_fade := 1.0 - clampf((_t - 0.35) / 0.4, 0.0, 1.0)
	if slash_fade > 0.0:
		var tip := _from.lerp(_to, slash_u)
		_draw_blocks_along(_from, tip, 8.0, Color(Theme.INK, slash_fade))
	var burst_u := clampf((_t - 0.4) / 0.6, 0.0, 1.0)
	if burst_u > 0.0 and burst_u < 1.0:
		var alpha := 1.0 - burst_u
		_draw_ring(_to, lerpf(6.0, 36.0, burst_u), Color(Theme.RED, alpha), 8.0)
		_draw_block(_to, 8.0, Color(Theme.RED, alpha * 0.85))

func _draw_artillery() -> void:
	const Theme = preload("res://presentation/theme.gd")
	var flight := clampf(_t / 0.62, 0.0, 1.0)
	if flight < 1.0:
		var shot := _arc_point(_from, _to, flight)
		_draw_block(shot, 8.0, Theme.HIDDEN)
	var ring_u := clampf((_t - 0.62) / 0.38, 0.0, 1.0)
	if ring_u > 0.0 and ring_u < 1.0:
		var alpha := 1.0 - ring_u
		_draw_ring(_to, lerpf(8.0, 48.0, ring_u), Color(Theme.RED, alpha), 8.0)

func _draw_royal() -> void:
	const Theme = preload("res://presentation/theme.gd")
	var u := _smooth(_t)
	if u >= 1.0:
		return
	var alpha := 1.0 - u
	_draw_ring(_to, lerpf(10.0, 64.0, u), Color(Theme.RED, alpha), 8.0)
	_draw_ring(_to, lerpf(4.0, 28.0, u), Color(Theme.RED, alpha * 0.7), 6.0)

func _draw_giant() -> void:
	const Theme = preload("res://presentation/theme.gd")
	var u := clampf(_t / 0.7, 0.0, 1.0)
	if u <= 0.0 or u >= 1.0:
		return
	var alpha := sin(u * PI)
	var radius := lerpf(8.0, 56.0, u)
	_draw_ring(_to, radius, Color(Theme.HIDDEN, alpha * 0.9), 8.0)
	_draw_block(_to, radius * 0.6, Color(Theme.HIDDEN, alpha * 0.9))

func _draw_block(center: Vector2, side: float, color: Color) -> void:
	draw_rect(Rect2(center - Vector2(side, side) * 0.5, Vector2(side, side)), color)

func _draw_blocks_along(a: Vector2, b: Vector2, side: float, color: Color) -> void:
	var steps := maxi(1, int(a.distance_to(b) / side))
	for i in steps + 1:
		_draw_block(a.lerp(b, float(i) / float(steps)), side, color)

func _draw_ring(center: Vector2, radius: float, color: Color, side: float) -> void:
	var count := maxi(8, int(TAU * radius / side))
	for i in count:
		var angle := TAU * float(i) / float(count)
		_draw_block(center + Vector2(cos(angle), sin(angle)) * radius, side, color)

func _arc_point(a: Vector2, b: Vector2, u: float) -> Vector2:
	var span := b - a
	var normal := Vector2(-span.y, span.x)
	if normal.length_squared() < 0.001:
		normal = Vector2.UP
	else:
		normal = normal.normalized()
	var ctrl := (a + b) * 0.5 + normal * minf(span.length() * 0.35, 96.0)
	var o := 1.0 - u
	return o * o * a + 2.0 * o * u * ctrl + u * u * b

func _smooth(u: float) -> float:
	return u * u * (3.0 - 2.0 * u)
