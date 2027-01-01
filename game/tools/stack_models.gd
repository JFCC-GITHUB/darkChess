# The Three Kingdoms cast as code: seven ranks per side, the face-down coin and the scenery.
# Palette of a fighter: 1 suit, 2 suit dark, 3 trim, 4 skin, 5 gold, 6 steel, 7 ink, 8 white, 9 wood, 10 horse.
# pose: 0 standing, 1 / -1 the two halves of a walk.
extends RefCounted

const StackModel := preload("res://tools/stack_model.gd")
const RANKS := ["general", "advisor", "elephant", "chariot", "horse", "cannon", "soldier"]
const TEAM := {
	"red": ["c23840", "7a1d28", "f2e3d0", "f0c39a", "f2c230", "aab4bd", "14141f", "ffffff", "7a4a2a", "8a5636"],
	"black": ["39405e", "1e2236", "8fd0ff", "f0c39a", "cfd6ea", "8d99ab", "0c0c14", "ffffff", "5a3a2a", "4a4258"],
	# Lighter than the other two, so that red and green stay apart for a colour-blind player.
	"green": ["6cc862", "2f8a4c", "f4efc2", "f0c39a", "e0b84a", "a3b4a8", "0c1410", "ffffff", "6a4a28", "6e5a34"],
}
const PROPS := ["gate", "willow", "pine", "bamboo"] # scenery never turns
const MOVING := ["banner_red", "banner_black", "banner_green", "brazier"] # scenery with a second and third frame

static func _model(w: int, l: int, h: int, colors: Array) -> StackModel:
	var m := StackModel.new(w, l, h)
	for c: String in colors:
		m.palette.append(Color(c))
	return m

static func _disc(m: StackModel, cx: int, cy: int, r: int, z0: int, z1: int, c: int) -> void:
	for x in range(-r, r + 1):
		for y in range(-r, r + 1):
			if x * x + y * y <= r * r + r * 0.6:
				m.box(cx + x, cx + x, cy + y, cy + y, z0, z1, c)

# An upright wheel in the y-z plane.
static func _wheel(m: StackModel, x: int, cy: int, cz: int, r: int, rim: int, hub: int) -> void:
	for y in range(-r, r + 1):
		for z in range(-r, r + 1):
			var d := Vector2(y, z).length()
			if d <= r + 0.3:
				m.put(x, cy + y, cz + z, rim if d > r - 1.4 or y == 0 or z == 0 else hub)

# Legs up to z = lh, torso up to tz, arms swinging against the legs.
static func _body(m: StackModel, pose: int, lh: int, tz: int, tw: int, td: int, suit: int, sleeve: int) -> void:
	for s: int in [-1, 1]:
		var o := s * pose * 2
		m.box(s, s * (tw - 1), o - 1, o + 1, 0, lh, 2)
		m.box(s, s * (tw - 1), o - 1, o + 2, 0, 1, 7)
		m.box(s * (tw + 1), s * (tw + 2), -s * pose - 1, -s * pose + 1, tz - 7, tz, sleeve)
		m.box(s * (tw + 1), s * (tw + 2), -s * pose - 1, -s * pose + 1, tz - 8, tz - 6, 4)
	m.box(-tw, tw, -td, td, lh + 1, tz, suit)

# A bare head with eyes, z0 its chin.
static func _head(m: StackModel, r: int, z0: int) -> void:
	m.round_box(-r, r, -r, r, z0, z0 + r * 2 - 1, 4)
	for s: int in [-1, 1]:
		m.box(s * (r - 2), s * (r - 2), r - 1, r, z0 + r, z0 + r + 1, 7)

# Iron helmet over the head: brim, cheek and neck guards, dome, knob and a tassel of colour `tassel`.
static func _helmet(m: StackModel, r: int, z0: int, metal: int, tassel: int) -> void:
	var top := z0 + r * 2
	m.round_box(-r - 1, r + 1, -r - 1, r + 1, top - 2, top, metal)
	m.box(-r - 1, r + 1, r + 1, r + 1, top - 2, top - 2, 5)
	for s: int in [-1, 1]:
		m.box(s * (r + 1), s * (r + 1), -r, 0, z0 + 1, top - 3, metal)
	m.box(-r, r, -r - 1, -r - 1, z0 + 1, top - 3, metal)
	m.round_box(1 - r, r - 1, 1 - r, r - 1, top + 1, top + 1, metal)
	m.box(0, 0, 0, 0, top + 2, top + 3, 5)
	if tassel > 0:
		m.round_box(-1, 1, -1, 1, top + 4, top + 5, tassel)
		m.box(0, 0, -2, -1, top + 3, top + 4, tassel)

static func _beard(m: StackModel, r: int, z0: int, length: int, c: int) -> void:
	for i in length:
		var half := maxi(0, r - 3 - i / 4)
		m.box(-half, half, r + 1, r + 1, z0 + 1 - i, z0 + 1 - i, c)

static func fighter(rank: String, side: String, pose: int) -> StackModel:
	var c: Array = TEAM[side]
	match rank:
		"general": return _general(c, pose)
		"advisor": return _advisor(c, pose)
		"elephant": return _elephant(c, pose)
		"chariot": return _chariot(c, pose)
		"horse": return _horse(c, pose)
		"cannon": return _cannon(c, pose)
		_: return _soldier(c, pose)

static func _general(c: Array, p: int) -> StackModel:
	var m := _model(19, 17, 47, c)
	_body(m, p, 7, 19, 5, 3, 1, 1)
	m.box(-5, 5, -3, 3, 9, 10, 5)
	for z: int in [13, 16]:
		m.box(-5, 5, -3, 3, z, z, 5)
	for s: int in [-1, 1]:
		m.box(s * 5, s * 8, -3, 3, 16, 20, 5)
	m.box(-6, 6, -5, -4, 3, 19, 2)             # cape
	_head(m, 4, 20)
	_helmet(m, 4, 20, 5, 1)
	_beard(m, 4, 20, 9, 7)
	for s: int in [-1, 1]:                     # two long pheasant feathers
		for t in 16:
			var z := 29 + t - t * t / 28
			m.box(s * (3 + t / 3), s * (3 + t / 3), -t / 3 - 1, -t / 3, z, z + 1, 3 if t % 4 < 2 else 1)
	for t in 18:                               # great sword on the back
		m.box(7 - t * 13 / 18, 8 - t * 13 / 18, -7, -6, 27 - t, 28 - t, 6 if t > 4 else 5)
	return m

static func _advisor(c: Array, p: int) -> StackModel:
	var m := _model(15, 13, 37, c)
	for z in 18:                               # robe, narrowing upwards
		var r := 5 - z / 6
		var sway := p if z < 7 else 0          # the hem swings, a shoe shows under it
		m.round_box(-r - 1 + sway, r + 1 + sway, -r, r, z, z, 5 if z < 2 else 1)
	if p != 0:
		m.box(p * 2, p * 3, 6, 6, 0, 1, 7)
	m.box(0, 0, 3, 5, 2, 15, 5)
	for s: int in [-1, 1]:
		m.box(s * 4, s * 6, -s * p, 2 - s * p, 9, 15, 2)
	_head(m, 4, 18)
	_beard(m, 4, 18, 7, 7)
	m.round_box(-5, 5, -5, 4, 24, 26, 2)       # silk headcloth with two ribbons
	m.round_box(-4, 4, -4, 3, 27, 30, 2)
	m.box(-4, 4, 4, 4, 24, 24, 5)
	for s: int in [-1, 1]:
		m.box(s * 2, s * 3, -6, -5, 17, 25, 2)
	for r in 4:                                # fan
		m.box(5 - r, 5 + r, 3, 3, 13 + r, 13 + r, 8)
	m.box(5, 5, 3, 3, 9, 12, 9)
	return m

static func _elephant(c: Array, p: int) -> StackModel:
	var m := _model(21, 15, 33, c)
	_body(m, p, 6, 17, 6, 4, 1, 3)
	m.box(-6, 6, -4, 4, 8, 9, 5)
	m.box(-3, 3, 5, 5, 10, 16, 6)
	m.box(-1, 1, 6, 6, 12, 14, 5)
	for s: int in [-1, 1]:
		m.box(s * 6, s * 9, -3, 3, 15, 19, 6)
	_head(m, 4, 19)
	_helmet(m, 4, 19, 6, 0)
	_beard(m, 4, 19, 4, 7)
	for s: int in [-1, 1]:
		m.box(s * 6, s * 8, -2, 1, 21, 27, 1)  # ears
		m.box(s * 5, s * 6, 4, 5, 25, 27, 8)   # tusks curving up from the helm
		m.box(s * 6, s * 7, 5, 6, 27, 30, 8)
	m.box(0, 0, -5, 4, 29, 32, 1)
	return m

static func _chariot(c: Array, p: int) -> StackModel:
	var m := _model(19, 17, 34, c)
	for s: int in [-1, 1]:
		_wheel(m, s * 8, p, 6, 6, 9, 5)
		m.put(s * 9, p, 6, 6)
	m.box(-6, 6, -5, 5, 6, 8, 9)
	m.box(-6, 6, 4, 5, 9, 14, 1)
	m.box(-6, 6, 5, 5, 14, 15, 5)
	m.box(-1, 1, 6, 6, 10, 12, 5)
	for s: int in [-1, 1]:
		m.box(s * 6, s * 6, -3, 4, 9, 12, 1)
	m.box(-3, 3, -2, 1, 9, 19, 1)
	for s: int in [-1, 1]:
		m.box(s * 4, s * 5, -1, 1, 13, 19, 3)
	_head(m, 3, 20)
	_helmet(m, 3, 20, 6, 1)
	m.box(5, 5, -3, -3, 8, 33, 9)              # banner pole
	m.box(6, 8, -3, -3, 26, 31, 1)
	m.box(7, 7, -3, -3, 28, 29, 5)
	return m

static func _horse(c: Array, p: int) -> StackModel:
	var m := _model(13, 23, 37, c)
	for s: int in [-1, 1]:
		for f: int in [-6, 5]:
			var o := f + (s if f > 0 else -s) * p * 2
			m.box(s * 2, s * 3, o, o + 1, 0, 7, 10)
			m.box(s * 2, s * 3, o, o + 1, 0, 1, 7)
	m.round_box(-3, 3, -8, 7, 7, 14, 10)
	m.box(-3, 3, -4, 2, 14, 15, 1)
	m.box(-3, 3, -4, 2, 13, 13, 5)
	m.box(-2, 2, 6, 8, 12, 21, 10)             # neck and head
	m.box(-2, 2, 7, 10, 19, 23, 10)
	m.box(-1, 1, 11, 11, 19, 21, 9)
	for s: int in [-1, 1]:
		m.box(s * 2, s * 2, 7, 8, 24, 25, 10)
		m.box(s * 2, s * 2, 9, 9, 22, 22, 7)
	m.box(0, 0, 4, 6, 14, 25, 7)
	m.box(-1, 1, -11, -9, 8, 13, 7)
	m.box(-3, 3, -4, 0, 16, 24, 1)             # rider
	for s: int in [-1, 1]:
		m.box(s * 4, s * 4, -3, 0, 9, 17, 2)
		m.box(s * 4, s * 5, -2, 0, 18, 23, 3)
	_head(m, 3, 25)
	_helmet(m, 3, 25, 6, 1)
	m.box(6, 6, 0, 0, 10, 31, 9)               # polearm with a crescent blade
	m.box(6, 6, -1, 1, 32, 36, 6)
	m.box(6, 6, 2, 2, 33, 35, 6)
	m.box(6, 6, -1, 1, 31, 31, 1)
	return m

static func _cannon(c: Array, p: int) -> StackModel:
	var m := _model(23, 27, 34, c)
	for x: int in [-6, 4]:
		for y: int in [-7, 7]:
			_wheel(m, x - 1 if x < 0 else x + 1, y, 3, 3, 9, 5)
		m.box(x, x, -9, 9, 4, 5, 9)            # base beams
		for t in 13:                           # A frame
			m.box(x, x, -6 + t / 2, -5 + t / 2, 6 + t, 6 + t, 9)
			m.box(x, x, 5 - t / 2, 6 - t / 2, 6 + t, 6 + t, 9)
	for y: int in [-8, 8]:
		m.box(-6, 4, y, y, 4, 5, 9)
	m.box(-7, 5, -1, 0, 18, 19, 6)             # axle
	for t in 22:                               # throwing arm
		var y := -9 + t
		var z := 13 + t * 2 / 3
		m.box(-2, 0, y, y, z, z + 1, 9)
	m.round_box(-4, 2, -12, -8, 8, 13, 2)      # counterweight
	m.box(-4, 2, -12, -8, 11, 11, 1)
	m.round_box(-3, 1, 10, 13, 27, 30, 6)      # the stone, ready
	for s: int in [-1, 1]:                     # crewman
		m.box(8 + s, 9 + s, -3 + s * p, -2 + s * p, 0, 5, 2)
	m.box(7, 10, -4, -1, 6, 13, 1)
	m.round_box(7, 10, -4, -1, 14, 18, 4)
	m.box(8, 8, -1, -1, 16, 17, 7)
	m.round_box(6, 11, -5, 0, 18, 19, 3)
	return m

static func _soldier(c: Array, p: int) -> StackModel:
	var m := _model(15, 11, 27, c)
	_body(m, p, 4, 11, 3, 2, 1, 1)
	m.box(-3, 3, -2, 2, 5, 5, 5)
	_head(m, 3, 12)
	_helmet(m, 3, 12, 6, 1)
	m.box(5, 5, 1, 1, 0, 22, 9)                # spear
	m.box(5, 5, 1, 1, 23, 25, 6)
	m.put(5, 1, 26, 8)
	m.box(4, 6, 1, 1, 22, 22, 3)
	for z in range(4, 14):                     # round shield
		var half := 3 - int(z < 6 or z > 11)
		m.box(-6, -6, 1 - half, 1 + half, z, z, 9)
	m.box(-7, -7, 0, 2, 8, 9, 5)
	return m

# The face-down piece: a sealed stone coin with a shuriken on top.
static func coin() -> StackModel:
	var m := _model(19, 19, 8, ["4b5a86", "2c3352", "d4a237", "e9eef7"])
	_disc(m, 0, 0, 8, 0, 5, 1)
	_disc(m, 0, 0, 8, 1, 1, 3)
	_disc(m, 0, 0, 8, 6, 6, 2)
	_disc(m, 0, 0, 6, 6, 6, 1)
	for t in range(-5, 6):
		var w := maxi(0, 2 - absi(t) / 2)
		m.box(t, t, -w, w, 7, 7, 4)
		m.box(-w, w, t, t, 7, 7, 4)
	m.put(0, 0, 7, 2)
	return m

# --- scenery -----------------------------------------------------------------

static func _hash(a: int, b: int) -> float:
	return fposmod(sin(a * 127.1 + b * 311.7) * 43758.5453, 1.0)

# A lump of leaves: a flattened ball with a rough edge, mixing two colours.
static func _leaves(m: StackModel, cx: int, cy: int, cz: int, r: float, rz: float, c1: int, c2: int) -> void:
	for x in range(floori(-r), ceili(r) + 1):
		for y in range(floori(-r), ceili(r) + 1):
			for z in range(floori(-rz), ceili(rz) + 1):
				if (x * x + y * y) / (r * r) + z * z / (rz * rz) + _hash(x + cx + z, y + cy) * 0.35 < 1.1:
					m.put(cx + x, cy + y, cz + z, c2 if _hash(x + cx, (z + cz) / 2 + y + cy) > 0.72 else c1)

static func prop(name: String, pose: int = 0) -> StackModel:
	match name:
		"gate": return _gate()
		"willow": return _willow()
		"banner_red": return _banner(TEAM["red"], pose)
		"banner_black": return _banner(TEAM["black"], pose)
		"banner_green": return _banner(TEAM["green"], pose)
		"brazier": return _brazier(pose)
		"bamboo":
			var m := _model(23, 17, 54, ["5f9a3f", "a9c95a", "3f7a3a", "6fae48"])
			for s: Array in [[-6, -3, 44], [-2, 3, 51], [3, -4, 48], [6, 2, 40], [0, -1, 36]]:
				var x: int = s[0]
				var y: int = s[1]
				var top: int = s[2]
				for z in top:
					m.box(x, x + 1, y, y + 1, z, z, 2 if z % 8 == 7 else 1)
					if z > top * 0.45 and z % 5 == 0:
						var side := -1 if (z / 5) % 2 else 1
						for t in 5:
							m.box(x + side * t, x + side * t, y - 1, y + 1, z + 1 - t / 2, z + 2 - t / 2, 4 if t % 2 else 3)
				_leaves(m, x, y, top - 1, 3.0, 3.0, 4, 3)
			return m
		_: # pine
			var m := _model(27, 25, 52, ["4d3630", "2f5a4a", "3f7558"])
			m.box(-1, 1, -1, 1, 0, 46, 1)
			for p: Array in [[-3, 1, 15, 9.0], [3, -1, 24, 8.5], [-2, 0, 33, 7.0], [1, 0, 41, 5.0], [0, 0, 47, 3.0]]:
				_leaves(m, p[0], p[1], p[2], p[3], 3.0, 2, 3)
			return m

# A city gate tower: rammed-earth wall with an arch, red pillars and a tiled hip roof with raised corners.
static func _gate() -> StackModel:
	var m := _model(65, 13, 58, ["8a8076", "a79c8e", "b03426", "201a20", "3f5a58", "e8b830", "2c4442", "6e1f18"])
	m.box(-30, 30, -4, 4, 0, 17, 1)
	for z in [5, 11]:
		m.box(-30, 30, 4, 4, z, z, 2)
	for x in range(-30, 30, 7):
		m.box(x, x + 3, 2, 4, 18, 21, 2)       # crenellations
	for z in 15:                               # arched doorway
		var half := 7 if z < 10 else 7 - (z - 9)
		m.box(-half, half, -4, 4, z, z, 4)
	m.box(-22, 22, -3, 3, 18, 20, 8)
	m.box(-20, 20, -2, 2, 21, 31, 8)
	for x: int in [-20, -12, -4, 4, 12, 20]:
		m.box(x - 1, x, 2, 4, 21, 31, 3)
	m.box(-5, 5, 4, 5, 26, 31, 4)              # name board
	m.box(-3, 3, 5, 5, 28, 29, 6)
	m.box(-22, 22, -4, 4, 32, 33, 8)
	for k in 9:                                # roof rows, alternately dark and lit
		var e := 29 - k * 2
		var d := 6 - k / 2
		m.box(-e, e, -d, d, 34 + k, 34 + k, 5 if k % 2 == 0 else 7)
	for s: int in [-1, 1]:                     # raised eave corners
		for k in 5:
			m.box(s * (26 + k), s * (27 + k), -6, 6, 34 + k / 2, 34 + k, 7)
		m.box(s * 10, s * 12, -1, 1, 43, 46, 6)
	m.box(-10, 10, -1, 1, 43, 43, 6)           # ridge
	return m

static func _willow() -> StackModel:
	var m := _model(33, 29, 46, ["5a4634", "6f9a3f", "9cbf55", "47702f"])
	for z in 26:
		m.box(-1 + z / 14, 1 + z / 14, -1, 1, z, z, 1)
	_leaves(m, 1, 0, 34, 10.0, 7.0, 2, 3)
	for i in 46:                               # hanging strands
		var a := float(i) * 2.399963
		var r := 5.0 + float(i % 7) * 1.4
		var x := roundi(cos(a) * r)
		var y := roundi(sin(a) * r * 0.85)
		var low := 14 + (i * 5) % 16
		for z in range(low, 36):
			m.put(x, y, z, 2 + (z / 3 + i) % 3)
	return m

# A war banner: a pole with a swallow-tailed flag that ripples.
static func _banner(c: Array, pose: int) -> StackModel:
	var m := _model(19, 7, 50, c)
	m.box(-7, -7, 0, 0, 0, 47, 9)
	m.box(-7, -7, 0, 0, 48, 49, 5)
	m.box(-7, 6, 0, 0, 46, 46, 9)
	for x in range(-6, 7):
		var y := roundi(sin((x + 6) * 0.7 + pose * 2.1) * minf(2.0, (x + 6) * 0.3))
		var low := 26 + (maxi(0, 3 - absi(x - 1)) if x > -3 else 0) * 2
		for z in range(low, 46):
			var edge := z > 43 or x > 4 or z < low + 2
			var emblem := absi(x) <= 2 and absi(z - 37) <= 3 and (x + z) % 2 == 0
			m.put(x, y, z, 5 if edge else (8 if emblem else 1))
	return m

# A bronze fire basin on three legs.
static func _brazier(pose: int) -> StackModel:
	var m := _model(13, 13, 24, ["8a6a2c", "b8903c", "ff8a2a", "ffd25a", "d8402c"])
	for leg: Vector2i in [Vector2i(-3, -2), Vector2i(3, -2), Vector2i(0, 3)]:
		m.box(leg.x, leg.x, leg.y, leg.y, 0, 7, 1)
	_disc(m, 0, 0, 4, 8, 11, 1)
	_disc(m, 0, 0, 5, 12, 12, 2)
	for i in 11:                               # flames
		var a := float(i) * 2.399963 + pose * 1.3
		var x := roundi(cos(a) * (i % 4))
		var y := roundi(sin(a) * (i % 4))
		var top := 16 + (i * 3 + pose * 2 + 8) % 7
		m.box(x, x, y, y, 13, top, 5 if i % 3 == 0 else 3)
		m.box(x, x, y, y, 13, 14, 4)
	return m
