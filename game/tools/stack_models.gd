# The ninja-courtyard cast as code: seven ranks per side, the face-down coin and the scenery.
# Palette of a fighter: 1 suit, 2 suit dark, 3 trim, 4 skin, 5 gold, 6 steel, 7 ink, 8 white, 9 wood, 10 horse.
# pose: 0 standing, 1 / -1 the two halves of a walk.
extends RefCounted

const StackModel := preload("res://tools/stack_model.gd")
const RANKS := ["general", "advisor", "elephant", "chariot", "horse", "cannon", "soldier"]
const TEAM := {
	"red": ["c23840", "7a1d28", "f2e3d0", "f0c39a", "f2c230", "aab4bd", "14141f", "ffffff", "7a4a2a", "8a5636"],
	"black": ["39405e", "1e2236", "8fd0ff", "f0c39a", "cfd6ea", "8d99ab", "0c0c14", "ffffff", "5a3a2a", "4a4258"],
}
const PROPS := ["bamboo", "sakura", "pine", "lantern", "torii"] # scenery never turns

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

static func _face(m: StackModel, hw: int, f: int, z0: int) -> void:
	m.box(1 - hw, hw - 1, f - 1, f, z0, z0 + 3, 4)
	for s: int in [-1, 1]:
		m.box(s * hw, s * hw, f - 2, f - 1, z0, z0 + 3, 4)
		m.box(s * 2, s * 2, f - 1, f, z0 + 1, z0 + 2, 7)

static func _hood(m: StackModel, r: int, z0: int, z1: int, c: int) -> void:
	m.round_box(-r, r, -r, r, z0, z1, c)
	m.round_box(1 - r, r - 1, 1 - r, r - 1, z1 + 1, z1 + 1, c)

static func fighter(rank: String, side: String, pose: int) -> StackModel:
	var c: Array = TEAM[side]
	match rank:
		"general": return _general(c, pose)
		"advisor": return _advisor(c)
		"elephant": return _elephant(c, pose)
		"chariot": return _chariot(c, pose)
		"horse": return _horse(c, pose)
		"cannon": return _cannon(c, pose)
		_: return _soldier(c, pose)

static func _general(c: Array, p: int) -> StackModel:
	var m := _model(19, 15, 40, c)
	_body(m, p, 7, 19, 5, 3, 1, 1)
	m.box(-5, 5, -3, 3, 9, 10, 5)
	for z: int in [13, 16]:
		m.box(-5, 5, -3, 3, z, z, 5)
	for s: int in [-1, 1]:
		m.box(s * 5, s * 8, -3, 3, 16, 20, 5)
	m.box(-6, 6, -5, -4, 3, 19, 2)             # cape
	_hood(m, 5, 21, 31, 1)
	_face(m, 5, 5, 24)
	m.round_box(-6, 6, -6, 6, 29, 30, 5)
	for s: int in [-1, 1]:
		m.box(s * 3, s * 4, 3, 4, 33, 35, 5)
		m.box(s * 5, s * 6, 3, 4, 35, 37, 5)
	m.box(0, 0, 3, 4, 33, 39, 5)
	for t in 18:                               # great sword on the back
		m.box(7 - t * 13 / 18, 8 - t * 13 / 18, -7, -6, 27 - t, 28 - t, 6 if t > 4 else 5)
	return m

static func _advisor(c: Array) -> StackModel:
	var m := _model(15, 13, 37, c)
	for z in 18:                               # robe, narrowing upwards
		var r := 5 - z / 6
		m.round_box(-r - 1, r + 1, -r, r, z, z, 5 if z < 2 else 1)
	m.box(0, 0, 3, 5, 2, 15, 5)
	for s: int in [-1, 1]:
		m.box(s * 4, s * 6, 0, 2, 9, 15, 2)
	_hood(m, 4, 17, 25, 8)
	_face(m, 4, 4, 19)
	m.box(-4, 4, -4, 4, 25, 26, 5)
	m.round_box(-3, 3, -3, 3, 27, 33, 2)       # scholar's hat
	m.box(-3, 3, -3, 3, 29, 29, 5)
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
	_hood(m, 5, 18, 28, 6)
	_face(m, 5, 5, 20)
	for s: int in [-1, 1]:
		m.box(s * 6, s * 8, -2, 1, 21, 27, 1)  # ears
		m.box(s * 3, s * 3, 6, 6, 16, 20, 8)   # tusks
		m.box(s * 4, s * 4, 7, 7, 15, 17, 8)
	m.box(0, 0, 6, 6, 15, 22, 6)               # trunk guard
	m.box(0, 0, 7, 7, 14, 15, 6)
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
	_hood(m, 3, 20, 27, 2)
	_face(m, 3, 3, 22)
	m.round_box(-4, 4, -4, 4, 26, 26, 5)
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
	m.round_box(-3, 3, -5, 1, 25, 31, 1)
	_face(m, 3, 1, 26)
	m.round_box(-4, 4, -6, 2, 30, 30, 5)
	m.box(0, 0, -5, -3, 33, 36, 3)
	for t in 10:                               # sabre
		m.put(6, -1 + t / 2, 20 + t, 5 if t < 3 else 6)
	return m

static func _cannon(c: Array, p: int) -> StackModel:
	var m := _model(19, 19, 27, c)
	for s: int in [-1, 1]:
		_wheel(m, s * 3 + 2, 0, 5, 5, 9, 5)
	for y in range(-4, 9):                     # barrel
		m.round_box(0, 4, y, y, 8, 12, 5 if y % 4 == 0 or y == 8 else 6)
	m.box(1, 3, 9, 9, 9, 11, 7)
	for s: int in [-1, 1]:                     # gunner
		m.box(-6 + s, -5 + s, -3 + s * p, -2 + s * p, 0, 5, 2)
	m.box(-8, -3, -4, -1, 6, 14, 1)
	m.round_box(-9, -2, -6, 1, 15, 21, 2)
	m.box(-7, -4, 1, 1, 16, 19, 4)
	for x: int in [-7, -4]:
		m.box(x, x, 1, 2, 17, 18, 7)
	m.round_box(-9, -2, -6, 1, 20, 21, 3)
	m.box(-2, -1, 1, 5, 11, 12, 9)
	m.put(-1, 6, 12, 5)
	m.put(-1, 6, 13, 3)
	return m

static func _soldier(c: Array, p: int) -> StackModel:
	var m := _model(15, 11, 27, c)
	_body(m, p, 4, 11, 3, 2, 1, 1)
	m.box(-3, 3, -2, 2, 5, 5, 5)
	_hood(m, 3, 12, 18, 2)
	_face(m, 3, 3, 13)
	for r in 4:                                # straw hat
		_disc(m, 0, 0, 6 - r * 2 + int(r > 2), 19 + r, 19 + r, 9 if r else 5)
	m.box(5, 5, 1, 1, 0, 22, 9)                # spear
	m.box(5, 5, 1, 1, 23, 25, 6)
	m.put(5, 1, 26, 8)
	m.box(4, 6, 1, 1, 22, 22, 3)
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

static func prop(name: String) -> StackModel:
	match name:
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
		"sakura":
			var m := _model(35, 29, 44, ["5a3a34", "f2a0bf", "ffd0de", "d9779f"])
			m.box(-1, 1, -1, 1, 0, 20, 1)
			for t in 9:
				m.box(2 + t / 2, 3 + t / 2, 0, 1, 14 + t, 15 + t, 1)
				m.box(-3 - t / 2, -2 - t / 2, 0, 1, 12 + t, 13 + t, 1)
			_leaves(m, -8, 0, 26, 8.5, 6.0, 2, 4)
			_leaves(m, 8, 1, 28, 8.5, 6.0, 2, 4)
			_leaves(m, 0, -3, 34, 10.0, 7.0, 2, 3)
			_leaves(m, 1, 6, 25, 7.0, 5.0, 2, 3)
			return m
		"pine":
			var m := _model(27, 25, 52, ["4d3630", "2f5a4a", "3f7558"])
			m.box(-1, 1, -1, 1, 0, 46, 1)
			for p: Array in [[-3, 1, 15, 9.0], [3, -1, 24, 8.5], [-2, 0, 33, 7.0], [1, 0, 41, 5.0], [0, 0, 47, 3.0]]:
				_leaves(m, p[0], p[1], p[2], p[3], 3.0, 2, 3)
			return m
		"lantern":
			var m := _model(11, 11, 24, ["8d8a9c", "6c687e", "ffd98a", "ffb347"])
			m.box(-4, 4, -4, 4, 0, 2, 2)
			m.box(-1, 1, -1, 1, 3, 10, 1)
			m.box(-3, 3, -3, 3, 11, 12, 2)
			m.box(-3, 3, -3, 3, 13, 17, 1)
			m.box(-2, 2, -3, 3, 13, 16, 3)
			m.box(-3, 3, -2, 2, 13, 16, 3)
			m.box(-5, 5, -5, 5, 18, 18, 2)
			m.box(-4, 4, -4, 4, 19, 19, 1)
			m.box(-2, 2, -2, 2, 20, 21, 1)
			m.box(0, 0, 0, 0, 22, 23, 2)
			return m
		_: # torii
			var m := _model(47, 9, 44, ["d8402c", "1d1a28", "a82c22", "f2c230"])
			for s: int in [-1, 1]:
				m.box(s * 14, s * 17, -1, 2, 0, 36, 1)
				m.box(s * 13, s * 18, -2, 3, 0, 4, 2)
			m.box(-19, 19, -1, 1, 26, 29, 1)
			m.box(-1, 1, 0, 2, 29, 36, 4)
			m.box(-21, 21, -2, 2, 36, 38, 1)
			for x in range(-23, 24):
				var up := maxi(0, (absi(x) - 14) / 4)
				m.box(x, x, -3, 3, 39 + up, 41 + up, 2)
			return m
