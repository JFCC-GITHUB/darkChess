class_name FightLayer
extends Control

signal finished
## Sound cue for a staged fight: "swing", "hit", "fall" or "slide", at its moment on the timeline.
signal cue(name: String)

var playing: bool = false

const Clips = preload("res://presentation/fighter_clips.gd")
const Palette = preload("res://presentation/theme.gd")

const _NORMAL_SEC := 1.2
const _FAST_SEC := 0.12
## Fighter fights: nominal length and stage timeline, in seconds at normal speed.
const _STAGE_SEC := 2.5
const _ATTACK_AT := 0.4
const _SLIDE_AT := 1.7
const _IMPACT := 0.5

var clips = Clips.new()
var _attacker: Dictionary = {}
var _defender: Dictionary = {}
var _staged := false
var _cues_on := false
var _next_cue := 0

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
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

## attacker and defender are {"type": rank, "color": side}; without them (or without
## strips for their rank) the block effect is played instead.
func play(kind: String, from_pos: Vector2, to_pos: Vector2, tray_pos: Vector2, glyph: String, ink: Color, fast: bool, attacker: Dictionary = {}, defender: Dictionary = {}) -> void:
	_kind = kind
	_from = from_pos
	_to = to_pos
	_tray = tray_pos
	_glyph = glyph
	_ink = ink
	_t = 0.0
	_attacker = attacker
	_defender = defender
	_staged = _can_stage()
	_cues_on = _staged and not fast
	_next_cue = 0
	var normal := _STAGE_SEC if _staged else _NORMAL_SEC
	_speed = 1.0 / (_FAST_SEC if fast else normal)
	_show_end = false
	playing = true
	set_process(true)
	queue_redraw()

func _can_stage() -> bool:
	for who in [_attacker, _defender]:
		if who.is_empty() or not clips.available(str(who["type"]), str(who["color"])):
			return false
	return true

## True while anything (fighters, effect or glyph) is on screen.
func has_visuals() -> bool:
	return playing or _show_end

## True when this fight reports its own sound cues, so the caller must not play a fight sound.
func uses_cues() -> bool:
	return _cues_on

## Per-kind choreography, in seconds unless noted. Fractions of the attack clip: `impact`
## (strike moment) and `fire` (projectile launch). Distances are in fighter widths.
## lunge/jump: attacker dash toward the defender and leap height; knock: defender pushed back;
## shake: screen shake in screen pixels; flash: impact flash scale; hitstop: freeze at impact.
const CHOREO := {
	"melee": {"impact": 0.5, "projectile": false, "fire": 0.0, "flight": 0.0, "lunge": 0.5, "jump": 0.0,
		"knock": 0.15, "shake": 0.0, "flash": 1.0, "hitstop": 0.0},
	"royal": {"impact": 0.6, "projectile": false, "fire": 0.0, "flight": 0.0, "lunge": 0.6, "jump": 0.0,
		"knock": 0.5, "shake": 5.0, "flash": 1.7, "hitstop": 0.08},
	"artillery": {"impact": 0.0, "projectile": true, "fire": 0.4, "flight": 0.4, "lunge": 0.0, "jump": 0.0,
		"knock": 0.15, "shake": 2.0, "flash": 1.2, "hitstop": 0.0},
	"giant-slayer": {"impact": 0.5, "projectile": false, "fire": 0.0, "flight": 0.0, "lunge": 0.9, "jump": 0.5,
		"knock": 0.8, "shake": 8.0, "flash": 2.2, "hitstop": 0.2},
}
const _SHAKE_SEC := 0.3
const _FLASH_SEC := 0.3
const _BACK_SEC := 0.25
const _KNOCK_SEC := 0.25

static func choreo(kind: String) -> Dictionary:
	return CHOREO.get(kind, CHOREO["melee"])

## Key moments of the staged fight in timeline seconds: launch (projectile), imp (the hit
## lands), hs (hit-stop length), death_at (defender falls, in fighter time, after hit-stop).
func _plan() -> Dictionary:
	var c := choreo(_kind)
	var atk := clips.duration("attack")
	var launch := _ATTACK_AT + atk * float(c["fire"])
	var imp := launch + float(c["flight"]) if bool(c["projectile"]) else _ATTACK_AT + atk * float(c["impact"])
	var hs := float(c["hitstop"])
	return {"launch": launch, "imp": imp, "hs": hs, "death_at": imp + clips.duration("hurt")}

func _cue_times() -> Array:
	var p := _plan()
	return [
		[_ATTACK_AT + 0.1, "swing"],
		[float(p["imp"]), "hit"],
		[float(p["death_at"]) + float(p["hs"]) + 0.2, "fall"],
		[_SLIDE_AT, "slide"],
	]

func _fire_cues() -> void:
	if not _cues_on:
		return
	var times := _cue_times()
	var ts := _t * _STAGE_SEC
	while _next_cue < times.size() and ts >= float(times[_next_cue][0]):
		cue.emit(str(times[_next_cue][1]))
		_next_cue += 1

func skip_now() -> void:
	if not playing:
		return
	_cues_on = false
	var remain := (1.0 - _t) / _speed
	if remain > _FAST_SEC:
		_speed = (1.0 - _t) / _FAST_SEC

func abort() -> void:
	if not playing:
		if _show_end:
			_show_end = false
			_glyph = ""
			queue_redraw()
		return
	playing = false
	_show_end = false
	_t = 0.0
	_glyph = ""
	_staged = false
	_cues_on = false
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
	_fire_cues()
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
	if not has_visuals():
		return
	if _staged:
		_draw_stage()
		return
	# No fighter sprites for this pair: just the glyph sliding to its tray.
	_draw_glyph()

func _draw_stage() -> void:
	var ts := _t * _STAGE_SEC
	var slide := clampf((ts - _SLIDE_AT) / (_STAGE_SEC - _SLIDE_AT), 0.0, 1.0)
	if playing:
		var fade := minf(ts / 0.2, 1.0) * (1.0 - clampf((slide - 0.5) / 0.5, 0.0, 1.0))
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.42 * fade))
		# Camera punch: the whole stage pushes in a little when the blow lands, then settles.
		var imp := float(_plan()["imp"])
		var zoom_u := clampf((ts - imp) / _FLASH_SEC, 0.0, 1.0)
		var zoom := 1.0
		if ts >= imp:
			zoom += 0.035 * float(choreo(_kind)["flash"]) * (1.0 - zoom_u) * (1.0 - zoom_u)
		var center := (_from + _to) * 0.5
		draw_set_transform(center * (1.0 - zoom), 0.0, Vector2(zoom, zoom))
		_draw_floor(center, fade)
		_draw_fighters(ts, slide)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if slide > 0.0:
		_draw_glyph(slide)

## Fighter size helpers shared by the floor, shadows and fighters.
func _stage_px() -> int:
	return maxi(2, int(minf(size.x, size.y) / 100.0))

## A floor in rough perspective: horizon line, rows that spread toward the viewer, and
## lines that converge on a vanishing point. Gives the flat sprites something to stand on.
func _draw_floor(center: Vector2, fade: float) -> void:
	var px := _stage_px()
	var fw := float(clips.frame_size.x * px)
	var feet := center.y + float(clips.frame_size.y * px) * 0.5
	var horizon := feet - fw * 0.3
	var bottom := feet + fw * 1.2
	draw_rect(Rect2(0.0, horizon, size.x, bottom - horizon), Color(Palette.INK, 0.5 * fade))
	for i in 6:
		var t := float(i + 1) / 6.0
		var y := floorf(horizon + (bottom - horizon) * t * t)
		draw_rect(Rect2(0.0, y, size.x, float(px)), Color(Palette.FRAME, 0.3 * fade))
	var vanish_y := horizon - fw * 1.2
	var reach := (horizon - vanish_y) / (bottom - vanish_y)
	for i in range(-8, 9):
		var base_x := center.x + float(i) * fw * 0.9
		var top_x := lerpf(center.x, base_x, reach)
		draw_line(Vector2(top_x, horizon), Vector2(base_x, bottom), Color(Palette.FRAME, 0.28 * fade), float(px))
	draw_rect(Rect2(0.0, horizon, size.x, float(px)), Color(Palette.FRAME, 0.75 * fade))

## Ground shadow in three pixel rows. It stays on the floor and shrinks as the fighter leaves it.
func _draw_shadow(x: float, feet_y: float, half_w: float, lift: float, px: int) -> void:
	var k := 1.0 - clampf(lift / (half_w * 2.0), 0.0, 0.5)
	var w := half_w * k
	var h := float(px)
	var col := Color(0, 0, 0, 0.4 * k)
	draw_rect(Rect2(x - w * 0.6, feet_y - h, w * 1.2, h), col)
	draw_rect(Rect2(x - w, feet_y, w * 2.0, h), col)
	draw_rect(Rect2(x - w * 0.6, feet_y + h, w * 1.2, h), col)

## Attacker offset from its rest spot at fighter time `vt`: a short pull-back, the lunge and
## the return. Also used to place the afterimages.
func _lunge_offset(vt: float, imp: float, fw: float, c: Dictionary, dir: Vector2) -> Vector2:
	var span := maxf(imp - _ATTACK_AT, 0.01)
	var u := clampf((vt - _ATTACK_AT) / span, 0.0, 1.0)
	var go := _smooth(u)
	var back := _smooth(clampf((vt - imp) / _BACK_SEC, 0.0, 1.0))
	var reach := go * (1.0 - back)
	var off := dir * (fw * float(c["lunge"]) * reach)
	off.y -= fw * float(c["jump"]) * sin(PI * reach)
	if u < 0.35 and float(c["lunge"]) > 0.0:
		off -= dir * (fw * 0.1 * sin(PI * u / 0.35))
	return off

func _draw_fighters(ts: float, slide: float) -> void:
	var c := choreo(_kind)
	var p := _plan()
	var imp := float(p["imp"])
	var hs := float(p["hs"])
	var death_at := float(p["death_at"])
	# Fighter time: stands still during the hit-stop, then carries on.
	var vt := ts if ts < imp else imp if ts < imp + hs else ts - hs
	var px := _stage_px()
	var fw := float(clips.frame_size.x * px)
	var feet_off := float(clips.frame_size.y * px) * 0.5
	var mid := (_from + _to) * 0.5
	var gap := Vector2(fw * 0.6, 0.0)
	var right := _from.x <= _to.x
	var dir := Vector2.RIGHT if right else Vector2.LEFT
	var a_rest := mid - gap if right else mid + gap
	var d_rest := mid + gap if right else mid - gap
	# Attacker: approach during the strike, then return. Defender: knocked back after the blow.
	var a_pos := a_rest + _lunge_offset(vt, imp, fw, c, dir)
	var d_pos := d_rest + dir * (fw * float(c["knock"]) * _smooth(clampf((vt - imp) / _KNOCK_SEC, 0.0, 1.0)))
	# Screen shake after the impact.
	var shake_u := clampf((ts - imp) / _SHAKE_SEC, 0.0, 1.0)
	var jolt := Vector2.ZERO
	if ts >= imp and shake_u < 1.0:
		jolt = Vector2(sin(ts * 90.0), cos(ts * 70.0)) * float(c["shake"]) * (1.0 - shake_u)
	a_pos += jolt
	d_pos += jolt
	var a_clip := "attack" if vt >= _ATTACK_AT else "idle"
	var a_time := vt - _ATTACK_AT if vt >= _ATTACK_AT else vt
	if vt >= _ATTACK_AT + clips.duration("attack"):
		a_clip = "idle"
		a_time = vt
	var d_clip := "idle"
	var d_time := vt
	if vt >= death_at:
		d_clip = "death"
		d_time = vt - death_at
	elif vt >= imp:
		d_clip = "hurt"
		d_time = vt - imp
	var feet_y := mid.y + feet_off
	if playing:
		_draw_shadow(a_pos.x, feet_y, fw * 0.45, maxf(a_rest.y + jolt.y - a_pos.y, 0.0), px)
		if slide <= 0.0:
			_draw_shadow(d_pos.x, feet_y, fw * 0.45, 0.0, px)
	# Afterimages while the attacker rushes in.
	if float(c["lunge"]) > 0.4 and vt > _ATTACK_AT + 0.03 and vt < imp + 0.08 and a_clip == "attack":
		for k in [2, 1]:
			var back_t := vt - 0.04 * float(k)
			var ghost := a_rest + _lunge_offset(back_t, imp, fw, c, dir)
			_draw_fighter(_attacker, a_clip, maxf(a_time - 0.04 * float(k), 0.0), ghost, px, not right, Color(1, 1, 1, 0.16 * float(3 - k)))
	_draw_fighter(_attacker, a_clip, a_time, a_pos, px, not right)
	if slide <= 0.0:
		# Struck fighter flushes red for a moment (it stays so through the hit-stop).
		var tint := Color.WHITE
		if vt >= imp and vt < death_at:
			var heat := 1.0 - clampf((vt - imp) / 0.2, 0.0, 1.0)
			tint = Color(1.0, 1.0 - 0.6 * heat, 1.0 - 0.6 * heat)
		_draw_fighter(_defender, d_clip, d_time, d_pos, px, right, tint)
	if bool(c["projectile"]):
		_draw_shot(ts, float(p["launch"]), imp, a_pos, d_pos, dir, px, fw)
	_draw_impact(ts, imp, d_pos, float(c["flash"]), px, dir, feet_y)

## Fireball with a short smoke-and-ember trail, flying the same arc as the old artillery effect.
func _draw_shot(ts: float, launch: float, imp: float, a_pos: Vector2, d_pos: Vector2, dir: Vector2, px: int, fw: float) -> void:
	if ts < launch or ts >= imp:
		return
	var muzzle := a_pos + dir * (fw * 0.45) + Vector2(0.0, -fw * 0.1)
	var target := d_pos + Vector2(0.0, -fw * 0.1)
	var u := (ts - launch) / maxf(imp - launch, 0.01)
	var side := float(px * 2)
	for i in range(3, -1, -1):
		var back_u := maxf(u - 0.06 * float(i), 0.0)
		var alpha := 1.0 - 0.22 * float(i)
		var color := Color("#FFD35A") if i == 0 else Color("#FF8A3D") if i == 1 else Color("#8E979C")
		_draw_block(_arc_point(muzzle, target, back_u).round(), side * (1.0 - 0.12 * float(i)), Color(color, alpha))
	_draw_block(_arc_point(muzzle, target, u).round(), float(px), Color("#FFF3D0"))

## Impact effect at the defender, different for each kind of attack. A big hit also whites out
## the stage for a moment.
func _draw_impact(ts: float, imp: float, at: Vector2, scale: float, px: int, dir: Vector2, feet_y: float) -> void:
	var u := (ts - imp) / _FLASH_SEC
	if u < 0.0 or u >= 1.0:
		return
	var alpha := 1.0 - u
	var unit := float(px * 4)
	match _kind:
		"artillery":
			_draw_blast(at, u, unit)
		"giant-slayer":
			_draw_dust(at.x, feet_y, u, px)
			_draw_ring(at, lerpf(unit, unit * 3.0 * scale, u), Color(Palette.RED, alpha), float(px * 2))
			_draw_block(at, unit * scale * (1.0 - u), Color("#FFF3D0", alpha * 0.9))
		"royal":
			_draw_ring(at, lerpf(unit, unit * 3.0 * scale, u), Color(Palette.RED, alpha), float(px * 2))
			_draw_ring(at, lerpf(unit * 0.5, unit * 2.0 * scale, u), Color("#FFD35A", alpha), float(px))
			_draw_block(at, unit * scale * (1.0 - u), Color("#FFF3D0", alpha * 0.9))
		_:
			# A bright diagonal slash that sweeps across, then fades.
			var reach := unit * 1.6
			var from_p := at + Vector2(-dir.x * reach, -reach)
			var to_p := at + Vector2(dir.x * reach, reach)
			draw_line(from_p, from_p.lerp(to_p, minf(u * 3.0, 1.0)), Color("#FFF3D0", alpha), float(px * 3))
			_draw_block(at, unit * (1.0 - u), Color("#FFF3D0", alpha * 0.8))
	_draw_sparks(at, u, scale, px)
	if scale > 2.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, 0.6 * alpha * alpha))

## Embers thrown out from the point of impact; they arc and fall. Fixed pattern, no randomness.
func _draw_sparks(at: Vector2, u: float, scale: float, px: int) -> void:
	var count := 6 + int(scale * 4.0)
	var unit := float(px) / 7.0
	for i in count:
		var ang := float(i) * 2.399963 + 0.7
		var speed := (40.0 + 26.0 * float((i * 7) % 5)) * unit
		var v := Vector2(cos(ang), sin(ang) * 0.8 - 0.6) * speed
		var pos := at + v * u + Vector2(0.0, 120.0 * unit * u * u)
		var color := Color("#FFD35A") if i % 2 == 0 else Color("#FFF3D0")
		_draw_block(pos.round(), float(px), Color(color, 1.0 - u))

## Artillery hit: a hot core, an orange ring and puffs of grey smoke drifting up.
func _draw_blast(at: Vector2, u: float, unit: float) -> void:
	var alpha := 1.0 - u
	_draw_block(at, unit * 1.6 * (1.0 - u * 0.5), Color("#FFD35A", alpha))
	_draw_block(at, unit * 0.9 * (1.0 - u), Color("#FFF3D0", alpha))
	_draw_ring(at, lerpf(unit * 0.8, unit * 2.6, u), Color("#FF8A3D", alpha), unit * 0.4)
	for i in 4:
		var puff := at + Vector2(sin(float(i) * 2.1) * unit * 0.9, -u * unit * (1.0 + float(i) * 0.5))
		_draw_block(puff.round(), unit * (0.6 + 0.5 * u), Color("#8E979C", alpha * 0.7))

## Dust thrown sideways along the ground by a heavy landing.
func _draw_dust(x: float, feet_y: float, u: float, px: int) -> void:
	var alpha := (1.0 - u) * 0.85
	for side in [-1.0, 1.0]:
		for i in 5:
			var along := float(px * 3) * (float(i) + 1.0) * (0.4 + 1.6 * u)
			var rise := float(px) * sin(PI * clampf(u * 1.4 - 0.1 * float(i), 0.0, 1.0)) * 3.0
			_draw_block(Vector2(x + side * along, feet_y - rise).round(), float(px * 2), Color(Palette.FRAME, alpha))

func _draw_fighter(who: Dictionary, clip: String, elapsed: float, pos: Vector2, px: int, flip: bool, tint: Color = Color.WHITE) -> void:
	var tex: Texture2D = clips.texture(str(who["type"]), str(who["color"]), clip)
	if tex == null:
		return
	var fs: Vector2i = clips.frame_size
	var src := Rect2(clips.frame_at(clip, elapsed) * fs.x, 0, fs.x, fs.y)
	var dst_size := Vector2(fs * px)
	var dst := Rect2((pos - dst_size * 0.5).round(), dst_size)
	if flip:
		src.position.x += fs.x
		src.size.x = -fs.x
	draw_texture_rect_region(tex, dst, src, tint)

func _draw_glyph(u_override: float = -1.0) -> void:
	if _glyph.is_empty():
		return
	var font := ThemeDB.fallback_font
	var font_size := 32
	var u := _t if u_override < 0.0 else u_override
	var pos := _tray if _t >= 1.0 else _to.lerp(_tray, _smooth(u))
	var text_size := font.get_string_size(_glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var baseline := pos - Vector2(text_size.x * 0.5, -text_size.y * 0.3)
	draw_string(font, baseline, _glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, _ink)

func _draw_block(center: Vector2, side: float, color: Color) -> void:
	draw_rect(Rect2(center - Vector2(side, side) * 0.5, Vector2(side, side)), color)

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
