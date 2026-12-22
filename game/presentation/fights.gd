class_name FightLayer
extends Control

## A capture played on the board. Each rank has its own way of taking a piece (see CHOREO); the
## loser then flies apart in slices and its name goes to the tray. The board draws the pieces, so
## both looks share the timeline. Positions are square centres; `w` is one square's width.

signal finished
## Sound cue: "swing", "hit", "fall" or "slide", at its moment on the timeline.
signal cue(name: String)

const Palette = preload("res://presentation/theme.gd")

const _FAST_SEC := 0.12
const _FLASH_SEC := 0.3
const _GOLD := Color("ffd27a")
const _WHITE := Color("fff3c0")
const _FIRE := Color("ff9a2e")
const _STEEL := Color("d8e0ee")
const _DUST := Color("cdbfa6")
const _JADE := Color("7dffc0")
const _SOIL := Color("1a1020")
## Seconds: the whole fight, the moment the blow lands and when the winner starts for its square.
## shake is in screen pixels, burst scales the sparks.
const CHOREO := {
	# a gathered aura, a great leap and a sword from the sky
	"general": {"sec": 1.75, "impact": 0.85, "settle": 1.25, "shake": 16.0, "burst": 2.4},
	# stays put and raises the eight trigrams under the foe, then a whirlwind
	"advisor": {"sec": 1.4, "impact": 0.7, "settle": 0.98, "shake": 4.0, "burst": 0.8},
	# rears up and stamps: the ground breaks
	"elephant": {"sec": 1.4, "impact": 0.65, "settle": 0.98, "shake": 14.0, "burst": 1.0},
	# backs up, then drives straight over and past the foe
	"chariot": {"sec": 1.3, "impact": 0.48, "settle": 0.8, "shake": 7.0, "burst": 1.2},
	# one high leap that lands on the foe
	"horse": {"sec": 1.3, "impact": 0.6, "settle": 0.9, "shake": 8.0, "burst": 1.3},
	# hurls a burning boulder from its own square
	"cannon": {"sec": 1.45, "impact": 0.72, "settle": 1.0, "shake": 11.0, "burst": 1.8},
	# three quick spear thrusts
	"soldier": {"sec": 1.15, "impact": 0.58, "settle": 0.78, "shake": 3.0, "burst": 0.6},
}

var playing: bool = false
## The board on screen; it draws the pieces. Without one only the effects show.
var board: Control = null

var _rank := "soldier"
var _slayer := false # a soldier taking a general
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
	_rank = str(attacker.get("type", "soldier"))
	_slayer = kind == "giant-slayer"
	_from = from_pos
	_to = to_pos
	_end = from_pos if stays else to_pos
	_tray = tray_pos
	_glyph = glyph
	_ink = ink
	_attacker = attacker
	_defender = defender
	_t = 0.0
	_speed = 1.0 / (_FAST_SEC if fast else float(CHOREO[_rank]["sec"]))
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

func _cue_times() -> Array:
	var c: Dictionary = CHOREO[_rank]
	return [[0.1, "swing"], [c["impact"], "hit"], [float(c["impact"]) + 0.18, "fall"], [float(c["settle"]) + 0.05, "slide"]]

func _process(delta: float) -> void:
	if not playing:
		return
	_t = minf(1.0, _t + _speed * delta)
	var now := _t * float(CHOREO[_rank]["sec"])
	var cues := _cue_times()
	while _cues_on and _next_cue < cues.size() and now >= float(cues[_next_cue][0]):
		cue.emit(str(cues[_next_cue][1]))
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

## 0 before `a`, 1 after `b`, eased between.
static func _ease(now: float, a: float, b: float) -> float:
	var x := clampf((now - a) / (b - a), 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)

## A hump from 0 up to 1 and back between `a` and `b`.
static func _hump(now: float, a: float, b: float) -> float:
	return sin(PI * clampf((now - a) / (b - a), 0.0, 1.0))

static func _chance(i: int) -> float:
	return fposmod(sin(i * 12.9898) * 43758.5453, 1.0) # fixed per index, no randomness

## Where the winner is while it attacks.
func _attack_path(now: float, w: float, dir: Vector2) -> Vector2:
	var impact: float = CHOREO[_rank]["impact"]
	var up := Vector2.UP * w
	match _rank:
		"general":
			return _from.lerp(_from.lerp(_to, 0.6), _ease(now, 0.45, impact)) + up * (1.3 * _hump(now, 0.45, impact))
		"advisor":
			return _from + up * (0.12 * _hump(now, 0.1, impact))
		"elephant":
			return _from.lerp(_from.lerp(_to, 0.55), _ease(now, 0.0, 0.35)) + up * (0.9 * pow(clampf((now - 0.3) / (impact - 0.3), 0.0, 1.0), 0.5) * (1.0 - _ease(now, impact - 0.08, impact)))
		"chariot":
			if now < 0.22:
				return _from - dir * (w * 0.3 * _ease(now, 0.0, 0.22))
			var back := _from - dir * w * 0.3
			if now < impact:
				return back.lerp(_to, pow((now - 0.22) / (impact - 0.22), 2.0))
			return _to.lerp(_to + dir * w * 0.6, _ease(now, impact, impact + 0.16))
		"horse":
			return _from.lerp(_to, _ease(now, 0.16, impact)) + up * (1.6 * _hump(now, 0.16, impact)) - dir * (w * 0.2 * _hump(now, 0.0, 0.16))
		"cannon":
			return _from - dir * (w * 0.18 * _hump(now, 0.16, 0.34))
		_: # soldier: hold at spear's length, then three thrusts
			var at := _from.lerp(_from.lerp(_to, 0.15), _ease(now, 0.0, 0.15))
			for jab: float in [0.18, 0.32, impact - 0.08]:
				at += dir * (w * 0.22 * _hump(now, jab, jab + 0.12))
			if _slayer:
				at += up * (1.0 * _hump(now, 0.36, impact))
			return at

func _draw() -> void:
	if not playing:
		return
	var c: Dictionary = CHOREO[_rank]
	var sec: float = c["sec"]
	var impact: float = c["impact"]
	var settle: float = c["settle"]
	var now := _t * sec
	var hit := now - impact
	var w: float = board.piece_width() if board != null else 100.0
	var dir := (_to - _from).normalized()
	var shake: float = float(c["shake"]) * (1.6 if _slayer else 1.0)
	var jolt := Vector2.ZERO
	if hit >= 0.0 and hit < 0.3:
		# The stamp shakes up and down; everything else shakes all ways.
		jolt = Vector2(0.0 if _rank == "elephant" else sin(now * 90.0), cos(now * 70.0)) * shake * (1.0 - hit / 0.3)
	draw_set_transform(jolt)
	var dark := 0.5 if _rank == "general" or _slayer else 0.3
	draw_rect(Rect2(Vector2(-30, -30), size + Vector2(60, 60)), Color(0.02, 0.01, 0.06, dark * _ease(now, 0.0, 0.15) * (1.0 - _ease(now, sec - 0.3, sec))))
	_draw_ground(now, hit, w, dir)

	var at := _attack_path(now, w, dir)
	if now >= settle:
		at = _attack_path(settle, w, dir).lerp(_end, _ease(now, settle, settle + 0.25))
	if board != null:
		if hit < 0.0:
			board.draw_piece_at(self, _defender, _to + _defender_offset(now, w), -dir, 0)
		else:
			board.draw_shards(self, _defender, _to, hit)
		var walking := now < impact and _rank != "advisor" and _rank != "cannon" or at.distance_to(_end) > 2.0 and now >= settle
		var step: int = 1 + int(now * 14.0) % 2 if walking else 0
		board.draw_piece_at(self, _attacker, at, dir, step)

	_draw_air(now, hit, w, dir, at)
	_draw_sparks(hit, w, float(c["burst"]) * (1.6 if _slayer else 1.0))
	draw_set_transform(Vector2.ZERO)
	if _rank == "general" or _slayer:
		if hit >= 0.0 and hit < 0.2:
			draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 0.95, 0.8, 0.45 * (1.0 - hit / 0.2)))
	if now >= settle:
		_draw_glyph(_ease(now, settle, sec))

## What happens to the piece about to be taken.
func _defender_offset(now: float, w: float) -> Vector2:
	var impact: float = CHOREO[_rank]["impact"]
	if _rank == "advisor": # lifted by the wind
		var u := _ease(now, 0.4, impact)
		return Vector2(sin(now * 40.0) * w * 0.08 * u, -w * 0.45 * u)
	if _rank == "soldier": # jerks at each thrust
		for jab: float in [0.24, 0.38, impact - 0.02]:
			if now >= jab and now < jab + 0.06:
				return (_to - _from).normalized() * w * 0.08
	return Vector2.ZERO

## Marks on the ground, drawn under the pieces.
func _draw_ground(now: float, hit: float, w: float, dir: Vector2) -> void:
	var c: Dictionary = CHOREO[_rank]
	var fade := 1.0 - _ease(now, float(c["sec"]) - 0.35, float(c["sec"]))
	match _rank:
		"general":
			if hit >= 0.0:
				_draw_cracks(_to, w * 1.1 * _ease(hit, 0.0, 0.15), _GOLD, fade)
		"advisor":
			_draw_trigrams(_to, w * 0.75 * _ease(now, 0.1, 0.45), now * 2.2, fade)
		"elephant":
			if hit >= 0.0:
				_draw_cracks(_to, w * 1.5 * _ease(hit, 0.0, 0.2), _SOIL, fade)
		"chariot": # two wheel ruts
			var head := _attack_path(minf(now, float(c["impact"]) + 0.16), w, dir)
			var start := _from - dir * w * 0.3
			if now > 0.22:
				var side := dir.orthogonal() * w * 0.17
				var length := start.distance_to(head)
				var d := 0.0
				while d < length:
					var p := start + dir * d
					for rut: Vector2 in [side, -side]:
						draw_line(p + rut, p + rut + dir * w * 0.07, Color(_SOIL, 0.75 * fade), w * 0.06)
					d += w * 0.12
		"cannon": # the crater
			if hit >= 0.0:
				draw_set_transform(_to, 0.0, Vector2(1.0, 0.6))
				draw_circle(Vector2.ZERO, w * 0.45, Color(_SOIL, 0.65 * fade))
				draw_set_transform(Vector2.ZERO)

## Weapons, blasts and wind, drawn over the pieces.
func _draw_air(now: float, hit: float, w: float, dir: Vector2, at: Vector2) -> void:
	var impact: float = CHOREO[_rank]["impact"]
	var after := clampf(hit / _FLASH_SEC, 0.0, 1.0)
	match _rank:
		"general":
			if now < 0.5: # aura closing in
				for ring in 3:
					var u := fposmod(now * 2.6 + ring / 3.0, 1.0)
					draw_arc(_from, w * (1.0 - u * 0.75), 0.0, TAU, 32, Color(_GOLD, u * 0.9), 5.0)
				for i in 10:
					var x := _from.x + (_chance(i) - 0.5) * w
					var y := _from.y - fposmod(now * 2.0 + _chance(i + 3), 1.0) * w * 1.2
					draw_rect(Rect2(x, y, 6, w * 0.14), Color(_GOLD, 0.8))
			if now > 0.55 and hit < 0.45: # the great sword falls
				var drop := pow(clampf((now - 0.55) / (impact - 0.55), 0.0, 1.0), 3.0)
				_draw_sword(_to - Vector2(0, w * 2.6 * (1.0 - drop)), w, 1.0 - _ease(hit, 0.2, 0.45))
			if hit >= 0.0 and hit < 0.55:
				for delay: float in [0.0, 0.14]:
					var u := clampf((hit - delay) / 0.4, 0.0, 1.0)
					if u > 0.0 and u < 1.0:
						draw_set_transform(_to, 0.0, Vector2(1.0, 0.55))
						draw_arc(Vector2.ZERO, w * (0.3 + 2.0 * u), 0.0, TAU, 48, Color(_GOLD, 1.0 - u), w * 0.1 * (1.0 - u) + 3.0)
						draw_set_transform(Vector2.ZERO)
		"advisor":
			if now > 0.35 and hit < 0.35: # whirlwind with feathers
				var strength := _ease(now, 0.35, impact) * (1.0 - _ease(hit, 0.1, 0.35))
				for i in 34:
					var h := fposmod(_chance(i) + now * 1.3, 1.0)
					var angle := now * 16.0 + i * 1.7
					var p := _to + Vector2(cos(angle) * w * (0.15 + 0.4 * h), sin(angle) * w * 0.12 - h * w * 1.3 + w * 0.2)
					var white := i % 4 == 0
					draw_rect(Rect2(p.round(), Vector2(w * 0.11, w * 0.035) if white else Vector2(7, 7)), Color(Color.WHITE if white else _JADE, strength))
			if now > 0.12 and now < 0.5: # the fan's gusts leave the advisor
				for i in 3:
					var u := clampf((now - 0.12 - i * 0.07) / 0.24, 0.0, 1.0)
					if u > 0.0 and u < 1.0:
						draw_arc(_from.lerp(_to, u), w * 0.3, dir.angle() - 1.0, dir.angle() + 1.0, 12, Color(_JADE, 1.0 - u * 0.6), 8.0)
		"elephant":
			if hit >= 0.0 and hit < 0.5:
				_draw_dust(_to + Vector2(0, w * 0.25), hit / 0.5, w * 1.6)
				for i in 10: # rocks thrown up
					var p := _to + Vector2((_chance(i) - 0.5) * w * 2.2 * (0.4 + hit * 2.0), -w * (2.6 + _chance(i + 7)) * hit + w * 7.0 * hit * hit)
					var side := w * (0.07 + 0.07 * _chance(i + 2))
					draw_rect(Rect2(p.round(), Vector2(side, side)), Color("c4bcd0", 1.0 - hit / 0.5))
		"chariot":
			if now > 0.22 and now < impact + 0.3:
				_draw_dust(at - dir * w * 0.45 + Vector2(0, w * 0.2), fposmod(now * 5.0, 1.0), w * 0.7)
				for i in 4: # speed lines
					var off := dir.orthogonal() * w * (i - 1.5) * 0.16
					draw_line(at - dir * w * 0.35 + off, at - dir * w * (0.8 + 0.25 * _chance(i)) + off, Color(_STEEL, 0.75), 5.0)
			if hit >= 0.0 and hit < 0.25: # ground sparks off the wheels
				for i in 12:
					var p := _to - dir * w * 0.2 + dir.orthogonal() * w * (_chance(i) - 0.5) + dir * w * 3.0 * hit * _chance(i + 5)
					draw_line(p, p + dir * w * 0.14, Color(_GOLD, 1.0 - hit / 0.25), 4.0)
		"horse":
			if now > 0.16 and hit < 0.0: # the arc of the leap
				for i in range(1, 7):
					var p := _attack_path(maxf(now - 0.035 * i, 0.16), w, dir)
					var side := w * 0.13 * (1.0 - i / 8.0)
					draw_rect(Rect2((p + Vector2(0, w * 0.15) - Vector2(side, side) * 0.5).round(), Vector2(side, side)), Color(_WHITE, 0.8 - i * 0.11))
			if hit >= 0.0 and hit < 0.4:
				_draw_dust(_to + Vector2(0, w * 0.25), hit / 0.4, w)
				for hoof: Vector2 in [Vector2(-0.45, -0.1), Vector2(0.45, -0.25), Vector2(-0.25, 0.35), Vector2(0.35, 0.3)]:
					var p := _to + hoof * w
					draw_arc(p, w * 0.12, 0.35, PI * 2.0 - 0.35 - PI * 0.25, 12, Color(_WHITE, 1.0 - hit / 0.4), 8.0)
				_draw_slash(after, w * 0.8, dir)
		"cannon":
			if now > 0.2 and hit < 0.0:
				_draw_boulder((now - 0.2) / (impact - 0.2), w)
			if hit >= 0.0 and hit < 0.55:
				var u := hit / 0.55
				for ring: Array in [[1.5, _FIRE], [1.0, _GOLD], [0.55, _WHITE]]:
					var radius: float = w * float(ring[0]) * (0.25 + 0.75 * sqrt(u)) * 0.6
					draw_circle(_to, radius, Color(ring[1], maxf(0.0, 1.0 - u * 1.8)))
				for i in 14: # smoke
					var angle := i * 2.4
					var p := _to + Vector2(cos(angle), sin(angle) * 0.6) * w * (0.2 + 0.7 * _chance(i)) * sqrt(u) - Vector2(0, w * u * 0.8)
					draw_circle(p, w * (0.08 + 0.1 * u), Color("8e879c", 0.75 * (1.0 - u)))
		"soldier":
			for i in 3: # one spear line per thrust
				var jab: float = [0.18, 0.32, impact - 0.08][i]
				var u := (now - jab) / 0.13
				if u > 0.0 and u < 1.0:
					var off := dir.orthogonal() * w * (i - 1) * 0.13
					var tip := _from.lerp(_to, 0.55 + 0.55 * sin(PI * minf(u, 0.5))) + off
					_draw_spear(tip, dir, w, 1.0 - maxf(u - 0.6, 0.0) * 2.5)
					if u > 0.4:
						_draw_star(_to + off, w * 0.22, Color(_WHITE, 1.0 - u))
			if _slayer and hit >= 0.0 and hit < 0.4: # the small fells the great
				_draw_star(_to, w * (0.5 + 2.0 * hit), Color(Palette.RED, 1.0 - hit / 0.4))
				_draw_slash(after, w * 1.3, dir)

func _draw_slash(u: float, reach: float, dir: Vector2) -> void:
	if u >= 1.0:
		return
	var start := dir.angle() - 1.7 + u * 1.2
	var sweep := 2.2 * minf(1.0, u * 2.4)
	draw_arc(_to, reach * 0.6, start, start + sweep, 24, Color(1.0, 0.74, 0.25, 1.0 - u), 14.0)
	draw_arc(_to, reach * 0.5, start, start + sweep, 24, Color(1.0, 0.95, 0.7, 1.0 - u), 7.0)

## Point down, its tip at `tip`.
func _draw_sword(tip: Vector2, w: float, alpha: float) -> void:
	var half := w * 0.14
	var blade := PackedVector2Array([tip, tip + Vector2(half, -half * 1.8), tip + Vector2(half, -w * 1.2),
		tip + Vector2(-half, -w * 1.2), tip + Vector2(-half, -half * 1.8)])
	draw_colored_polygon(blade, Color(_STEEL, alpha))
	draw_line(tip + Vector2(0, -half), tip + Vector2(0, -w * 1.2), Color(Color.WHITE, alpha), w * 0.04)
	draw_rect(Rect2(tip + Vector2(-half * 2.4, -w * 1.3), Vector2(half * 4.8, w * 0.1)), Color(_GOLD, alpha))
	draw_rect(Rect2(tip + Vector2(-half * 0.5, -w * 1.62), Vector2(half, w * 0.32)), Color("7a1d28", alpha))
	draw_rect(Rect2(tip + Vector2(-half * 0.8, -w * 1.72), Vector2(half * 1.6, w * 0.1)), Color(_GOLD, alpha))
	draw_polyline(blade + PackedVector2Array([tip]), Color(_GOLD, alpha), 4.0)

func _draw_spear(tip: Vector2, dir: Vector2, w: float, alpha: float) -> void:
	var side := dir.orthogonal()
	draw_line(tip - dir * w * 1.25, tip - dir * w * 0.25, Color(_SOIL, alpha), w * 0.11)
	draw_line(tip - dir * w * 1.23, tip - dir * w * 0.25, Color("c8924c", alpha), w * 0.07)
	draw_line(tip - dir * w * 0.42 - side * w * 0.14, tip - dir * w * 0.42 + side * w * 0.14, Color(Palette.RED, alpha), w * 0.11) # tassel
	var head := PackedVector2Array([tip, tip - dir * w * 0.32 + side * w * 0.14, tip - dir * w * 0.25, tip - dir * w * 0.32 - side * w * 0.14])
	draw_colored_polygon(head, Color(_STEEL, alpha))
	draw_polyline(head + PackedVector2Array([tip]), Color(_SOIL, alpha), 3.0)

func _draw_star(at: Vector2, reach: float, color: Color) -> void:
	for i in 8:
		var ray := Vector2.from_angle(i * PI / 4.0) * reach * (1.0 if i % 2 == 0 else 0.55)
		draw_line(at + ray * 0.25, at + ray, color, 6.0)

## The eight trigrams turning on the ground around a taiji.
func _draw_trigrams(center: Vector2, radius: float, turn: float, alpha: float) -> void:
	if radius <= 1.0:
		return
	draw_set_transform(center + Vector2(0, radius * 0.2), 0.0, Vector2(1.0, 0.62))
	draw_circle(Vector2.ZERO, radius * 1.15, Color(0.05, 0.25, 0.2, 0.55 * alpha))
	draw_arc(Vector2.ZERO, radius * 1.15, 0.0, TAU, 48, Color(_JADE, alpha), 4.0)
	for i in 8:
		var out := Vector2.from_angle(turn + i * PI / 4.0)
		var side := out.orthogonal() * radius * 0.17
		for line in 3:
			var p := out * radius * (0.68 + 0.14 * line)
			if (i >> line) & 1: # broken line
				draw_line(p - side, p - side * 0.2, Color(_JADE, alpha), radius * 0.07)
				draw_line(p + side * 0.2, p + side, Color(_JADE, alpha), radius * 0.07)
			else:
				draw_line(p - side, p + side, Color(_JADE, alpha), radius * 0.07)
	draw_circle(Vector2.ZERO, radius * 0.3, Color(Color.WHITE, alpha))
	draw_circle(Vector2.from_angle(turn) * radius * 0.13, radius * 0.17, Color(_SOIL, alpha))
	draw_set_transform(Vector2.ZERO)

## Jagged cracks running out from `center`.
func _draw_cracks(center: Vector2, reach: float, color: Color, alpha: float) -> void:
	for i in 9:
		var points := PackedVector2Array([center])
		var angle := i * TAU / 9.0 + _chance(i)
		for part in range(1, 5):
			var bend := angle + (_chance(i * 5 + part) - 0.5) * 0.9
			var p := Vector2.from_angle(bend) * reach * part / 4.0 * (0.7 + 0.5 * _chance(i + 11))
			points.append(center + Vector2(p.x, p.y * 0.65))
		draw_polyline(points, Color(color, alpha), 8.0)

## Puffs rolling out sideways along the ground, `u` from 0 to 1.
func _draw_dust(at: Vector2, u: float, reach: float) -> void:
	for side: float in [-1.0, 1.0]:
		for i in 5:
			var odd := _chance(i * 2 + int(side) + 3)
			var p := at + Vector2(side * reach * (0.1 + 0.15 * i) * (0.4 + u), (odd - 0.5) * reach * 0.16 - reach * 0.2 * odd * sin(PI * u))
			draw_circle(p, reach * (0.04 + 0.09 * odd) * (0.6 + u), Color(_DUST, (0.5 + 0.4 * odd) * (1.0 - u)))

## A burning boulder in a high arc, smoke behind it.
func _draw_boulder(u: float, w: float) -> void:
	for i in range(8, 0, -1):
		var v := maxf(u - 0.045 * i, 0.0)
		var p := _from.lerp(_to, v) - Vector2(0, sin(PI * v) * w * 1.7)
		draw_circle(p, w * (0.06 + 0.012 * i), Color(_FIRE if i < 4 else Color("6d6478"), 1.0 - i * 0.1))
	var at := _from.lerp(_to, u) - Vector2(0, sin(PI * u) * w * 1.7)
	draw_circle(at, w * 0.19, _FIRE)
	draw_circle(at, w * 0.14, Color("8f879c"))
	draw_circle(at - Vector2(w, w) * 0.04, w * 0.05, Color("b8b2c4"))

## Embers thrown from the point of impact; they arc and fall.
func _draw_sparks(age: float, w: float, burst: float) -> void:
	if age < 0.0 or age >= 0.45:
		return
	for i in int(8 + burst * 9):
		var angle := i * 2.399963
		var speed := w * (0.8 + 0.4 * float((i * 7) % 5)) * sqrt(burst)
		var at := _to + Vector2(cos(angle), sin(angle) * 0.7 - 0.3) * speed * age + Vector2(0, w * 5.0 * age * age)
		var colors: Array[Color] = [_WHITE, _GOLD, Palette.RED]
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
