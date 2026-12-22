class_name FightLayer
extends Control

## A capture played on the board: the winner charges (a cannon throws a stone), a blade arc or a
## blast lands, the loser flies apart in slices and its name goes to the tray. The board draws the
## pieces, so both looks share this timeline.

signal finished
## Sound cue: "swing", "hit", "fall" or "slide", at its moment on the timeline.
signal cue(name: String)

const Palette = preload("res://presentation/theme.gd")

const _NORMAL_SEC := 1.2
const _FAST_SEC := 0.12
const _IMPACT := 0.4
const _SETTLE := 0.72
const _SHAKE_SEC := 0.22
const _FLASH_SEC := 0.28
const _CUES: Array = [[0.1, "swing"], [_IMPACT, "hit"], [0.6, "fall"], [0.78, "slide"]]
## jump: leap height in cell widths; shake: screen pixels; burst: size of the impact ring.
const CHOREO := {
	"melee": {"jump": 0.2, "shake": 4.0, "burst": 1.0},
	"royal": {"jump": 0.3, "shake": 8.0, "burst": 1.6},
	"artillery": {"jump": 0.0, "shake": 7.0, "burst": 1.4},
	"giant-slayer": {"jump": 0.9, "shake": 12.0, "burst": 2.2},
}

var playing: bool = false
## The board on screen; it draws the pieces. Without one only the effects show.
var board: Control = null

var _kind := "melee"
var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _end := Vector2.ZERO
var _tray := Vector2.ZERO
var _glyph := ""
var _ink := Color.WHITE
var _attacker: Dictionary = {}
var _defender: Dictionary = {}
var _t := 0.0
var _speed := 1.0
var _cues_on := false
var _next_cue := 0

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

## `from_pos` is the winner's square and `to_pos` the loser's. The winner ends on the loser's
## square unless `stays` (a strike that failed: the revealed piece does not move).
func play(kind: String, from_pos: Vector2, to_pos: Vector2, tray_pos: Vector2, glyph: String, ink: Color, fast: bool, attacker: Dictionary = {}, defender: Dictionary = {}, stays: bool = false) -> void:
	_kind = kind if CHOREO.has(kind) else "melee"
	_from = from_pos
	_to = to_pos
	_end = from_pos if stays else to_pos
	_tray = tray_pos
	_glyph = glyph
	_ink = ink
	_attacker = attacker
	_defender = defender
	_t = 0.0
	_speed = 1.0 / (_FAST_SEC if fast else _NORMAL_SEC)
	_cues_on = not fast
	_next_cue = 0
	playing = true
	queue_redraw()

## True when this fight reports its own sound cues, so the caller must not play a fight sound.
func uses_cues() -> bool:
	return _cues_on

func skip_now() -> void:
	if not playing:
		return
	_cues_on = false
	if (1.0 - _t) / _speed > _FAST_SEC:
		_speed = (1.0 - _t) / _FAST_SEC

func abort() -> void:
	if playing:
		_complete()

func _process(delta: float) -> void:
	if not playing:
		return
	_t = minf(1.0, _t + _speed * delta)
	var now := _t * _NORMAL_SEC
	while _cues_on and _next_cue < _CUES.size() and now >= float(_CUES[_next_cue][0]):
		cue.emit(str(_CUES[_next_cue][1]))
		_next_cue += 1
	if _t >= 1.0:
		_complete()
	queue_redraw()

func _complete() -> void:
	if not playing:
		return
	playing = false
	_t = 1.0
	queue_redraw()
	finished.emit()

static func _smooth(u: float) -> float:
	var x := clampf(u, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)

func _draw() -> void:
	if not playing:
		return
	var c: Dictionary = CHOREO[_kind]
	var now := _t * _NORMAL_SEC
	var width: float = board.piece_width() if board != null else 100.0
	var dir := (_to - _from).normalized()
	var shot := _kind == "artillery"
	var hit := now - _IMPACT
	if hit >= 0.0 and hit < _SHAKE_SEC:
		draw_set_transform(Vector2(sin(now * 90.0), cos(now * 70.0)) * float(c["shake"]) * (1.0 - hit / _SHAKE_SEC))
	draw_rect(Rect2(Vector2(-20, -20), size + Vector2(40, 40)), Color(0.02, 0.01, 0.06, 0.3 * minf(now / 0.15, 1.0) * clampf((_NORMAL_SEC - now) / 0.3, 0.0, 1.0)))
	# The winner stops short of its target, strikes, then settles where it belongs.
	var near := _from if shot else _from.lerp(_to, 0.55)
	var at := _from.lerp(near, _smooth(now / _IMPACT))
	at.y -= sin(PI * clampf(now / _IMPACT, 0.0, 1.0)) * width * float(c["jump"])
	if now >= _SETTLE:
		at = near.lerp(_end, _smooth((now - _SETTLE) / 0.25))
	if board != null:
		if hit < 0.0:
			board.draw_piece_at(self, _defender, _to, -dir, 0)
		else:
			board.draw_shards(self, _defender, _to, hit)
		var moving := now < _IMPACT and not shot or now >= _SETTLE and at.distance_to(_end) > 2.0
		var step: int = 1 + int(now * 14.0) % 2 if moving else 0
		board.draw_piece_at(self, _attacker, at, dir, step)
	if shot and now >= 0.12 and hit < 0.0:
		_draw_stone((now - 0.12) / (_IMPACT - 0.12), width)
	if hit >= 0.0 and hit < _FLASH_SEC:
		_draw_impact(hit / _FLASH_SEC, width * float(c["burst"]), dir)
	_draw_sparks(hit, width, float(c["burst"]))
	draw_set_transform(Vector2.ZERO)
	if now >= _SETTLE:
		_draw_glyph(_smooth((now - _SETTLE) / (_NORMAL_SEC - _SETTLE)))

## A stone with a tail of fire, thrown in an arc.
func _draw_stone(u: float, width: float) -> void:
	var colors: Array[Color] = [Color("b8b2c4"), Color("ffd27a"), Color("ff9a2e"), Color("e74c3c"), Color("8c3b6c")]
	for i in range(colors.size() - 1, -1, -1):
		var v := maxf(u - 0.06 * i, 0.0)
		var at := _from.lerp(_to, v) - Vector2(0, sin(PI * v) * width * 1.2)
		var side := width * (0.2 - 0.03 * i)
		draw_rect(Rect2((at - Vector2(side, side) * 0.5).round(), Vector2(side, side)), colors[i])

## A golden blade arc for close combat, a blast for the catapult.
func _draw_impact(u: float, reach: float, dir: Vector2) -> void:
	var fade := 1.0 - u
	if _kind == "artillery":
		for ring: Array in [[0.7, Color("ff9a2e")], [0.45, Color("ffd27a")], [0.22, Color("fff3c0")]]:
			var side: float = reach * float(ring[0]) * (0.6 + u)
			draw_rect(Rect2((_to - Vector2(side, side) * 0.5).round(), Vector2(side, side)), Color(ring[1], fade))
		return
	var start := dir.angle() - 1.7 + u * 1.2
	var sweep := 2.2 * minf(1.0, u * 2.4)
	draw_arc(_to, reach * 0.6, start, start + sweep, 24, Color(1.0, 0.74, 0.25, fade), 14.0)
	draw_arc(_to, reach * 0.5, start, start + sweep, 24, Color(1.0, 0.95, 0.7, fade), 7.0)

## Embers thrown from the point of impact; they arc and fall. Fixed pattern, no randomness.
func _draw_sparks(age: float, width: float, burst: float) -> void:
	if age < 0.0 or age >= 0.45:
		return
	for i in int(10 + burst * 8):
		var angle := i * 2.399963
		var speed := width * (0.9 + 0.45 * float((i * 7) % 5))
		var at := _to + Vector2(cos(angle), sin(angle) * 0.7 - 0.3) * speed * age + Vector2(0, width * 5.0 * age * age)
		var colors: Array[Color] = [Color("fff3c0"), Color("ffd27a"), Color("ff6b5b")]
		draw_rect(Rect2(at.round(), Vector2(6, 6)), Color(colors[i % 3], 1.0 - age / 0.45))

func _draw_glyph(u: float) -> void:
	var font := get_theme_default_font()
	if font == null or _glyph.is_empty():
		return
	var at := _to.lerp(_tray, u)
	var box := Rect2((at - Vector2(24, 24)).round(), Vector2(48, 48))
	draw_rect(box, Color(Palette.CREAM, 0.95))
	draw_rect(box, _ink, false, 3.0)
	draw_string(font, Vector2(box.position.x, box.position.y + 36), _glyph, HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 36, _ink)
