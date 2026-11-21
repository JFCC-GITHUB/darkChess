extends RefCounted

## Position evaluation for the computer opponent.
## evaluate(state, pool, side, features) -> int, positive when `side` is better.
## `pool` maps "<color>_<type>" to the count of pieces not yet seen (face-down candidates).
## `features` is the ai_levels.gd feature dictionary (mobility, safety, cannon, tempo).
## The type/color of a face-down piece is never read: hidden squares count only as "occupied"
## (cannon screens, blocking) and through the pool.
##
## Terms (centipawn-like):
##  material: face-up pieces and the unseen pool, each valued by rank (BASE) plus dynamics:
##    soldier +12 while the enemy general lives (face-up or unseen), general -2 per enemy
##    soldier left (max -10), +1 for each enemy piece it can still beat (cannon: half of all).
##  mobility: 2 * (our moves - their moves), flips excluded (equal for both sides).
##  safety: pieces that an enemy face-up piece can capture next move (cannon jumps included),
##    weighted 3/4 when the attacker is to move and 1/4 otherwise; a protected piece (a
##    neighbour could recapture) loses max(value - attacker value, value / 4) instead of all.
##  cannon: +8 per cannon with a screened capture when its owner is to move, +3 otherwise.
##  tempo: the side to move gets min(face-down squares, 8) / 2 (at most 4).

const Types = preload("res://engine/types.gd")
const Rules = preload("res://engine/rules.gd")

const BASE := [0, 4, 14, 6, 12, 8, 10, 30]  # indexed by rank 1..7
const KEYS := [
	["", "red_soldier", "red_cannon", "red_horse", "red_chariot", "red_elephant", "red_advisor", "red_general"],
	["", "black_soldier", "black_cannon", "black_horse", "black_chariot", "black_elephant", "black_advisor", "black_general"],
]
const _DIRS := [[1, 0], [-1, 0], [0, 1], [0, -1]]

static var _can: PackedByteArray = _build_can()

static func _build_can() -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(64)
	for a in range(1, 8):
		for d in range(1, 8):
			var typ_a: String = ["", "soldier", "cannon", "horse", "chariot", "elephant", "advisor", "general"][a]
			var typ_d: String = ["", "soldier", "cannon", "horse", "chariot", "elephant", "advisor", "general"][d]
			out[a * 8 + d] = 1 if Rules.can_capture(typ_a, typ_d) else 0
	return out

static func evaluate(state: Dictionary, pool: Dictionary, side: String, features: Dictionary) -> int:
	var status: String = state["status"]
	if status == "won":
		return 10000 if state["winner"] == side else -10000
	if status == "draw":
		return 0
	var can := _can
	var sci := 0 if side == "red" else 1
	var turn: String = state["turn"]
	var ti := -1
	if turn == "red":
		ti = 0
	elif turn == "black":
		ti = 1
	var board: Array = state["board"]

	# Pass 1: public view of the board, counts per color/rank (face-up plus unseen pool).
	var col := PackedInt32Array()
	col.resize(32)
	var rk := PackedInt32Array()
	rk.resize(32)
	var cnt := PackedInt32Array()
	cnt.resize(16)
	var hidden := 0
	for s in 32:
		var p = board[s]
		if p == null:
			col[s] = -1
		elif not p["face_up"]:
			col[s] = -2
			hidden += 1
		else:
			var c := 0 if p["color"] == "red" else 1
			var r: int = Types.RANKS[p["type"]]
			col[s] = c
			rk[s] = r
			cnt[c * 8 + r] += 1
	var pool_n := PackedInt32Array()
	pool_n.resize(16)
	for c in 2:
		var names: Array = KEYS[c]
		for r in range(1, 8):
			var n := int(pool.get(names[r], 0))
			pool_n[c * 8 + r] = n
			cnt[c * 8 + r] += n

	# Value of a piece of (color, rank) given what the enemy still has.
	var val := PackedInt32Array()
	val.resize(16)
	for c in 2:
		var e := 1 - c
		var enemy_total := 0
		for d in range(1, 8):
			enemy_total += cnt[e * 8 + d]
		for r in range(1, 8):
			var v: int = BASE[r]
			if r == 1:
				if cnt[e * 8 + 7] > 0:
					v += 12
			elif r == 7:
				v -= mini(10, 2 * cnt[e * 8 + 1])
			if r == 2:
				v += enemy_total / 2
			else:
				for d in range(1, 8):
					if can[r * 8 + d] == 1:
						v += cnt[e * 8 + d]
			val[c * 8 + r] = maxi(v, 1)

	# Material: unseen pool (public expectation) plus face-up pieces.
	var score := 0
	for r in range(1, 8):
		score += val[sci * 8 + r] * pool_n[sci * 8 + r] - val[(1 - sci) * 8 + r] * pool_n[(1 - sci) * 8 + r]

	var want_mob: bool = features.get("mobility", false)
	var want_safe: bool = features.get("safety", false)
	var want_cannon: bool = features.get("cannon", false)
	var scan := want_mob or want_safe or want_cannon
	var mob := [0, 0]
	var cannon_hits := [0, 0]
	var tv := PackedInt32Array()  # cheapest attacker value per attacked square, 0 = none
	var ta := PackedInt32Array()  # that attacker's rank
	if scan:
		tv.resize(32)
		ta.resize(32)
	for s in 32:
		var c := col[s]
		if c < 0:
			continue
		var a := rk[s]
		var av := val[c * 8 + a]
		score += av if c == sci else -av
		if not scan:
			continue
		var row := s >> 2
		var cc := s & 3
		var nbrs := [-1, -1, -1, -1]
		if row > 0:
			nbrs[0] = s - 4
		if row < 7:
			nbrs[1] = s + 4
		if cc > 0:
			nbrs[2] = s - 1
		if cc < 3:
			nbrs[3] = s + 1
		for n in nbrs:
			if n < 0:
				continue
			var t := col[n]
			if t == -1:
				mob[c] += 1
			elif t >= 0 and t != c and can[a * 8 + rk[n]] == 1:
				mob[c] += 1
				if tv[n] == 0 or av < tv[n]:
					tv[n] = av
					ta[n] = a
		if a == 2:
			var hit := false
			for dir in _DIRS:
				var rr := row + int(dir[0])
				var c2 := cc + int(dir[1])
				var seen := false
				while rr >= 0 and rr < 8 and c2 >= 0 and c2 < 4:
					var q := rr * 4 + c2
					if col[q] != -1:
						if not seen:
							seen = true
						else:
							if col[q] >= 0 and col[q] != c:
								hit = true
								mob[c] += 1
								if tv[q] == 0 or av < tv[q]:
									tv[q] = av
									ta[q] = 2
							break
					rr += int(dir[0])
					c2 += int(dir[1])
			if hit:
				cannon_hits[c] += 1

	if want_mob:
		score += 2 * (mob[sci] - mob[1 - sci])
	if want_cannon:
		var bonus_me := 8 if ti == sci else 3
		var bonus_op := 8 if ti == 1 - sci else 3
		score += cannon_hits[sci] * bonus_me - cannon_hits[1 - sci] * bonus_op
	if want_safe:
		var against := [0, 0]
		for s in 32:
			if tv[s] == 0:
				continue
			var pc := col[s]
			var loss := val[pc * 8 + rk[s]]
			var protected := false
			var row := s >> 2
			var cc := s & 3
			var att := ta[s]
			if row > 0 and col[s - 4] == pc and can[rk[s - 4] * 8 + att] == 1:
				protected = true
			elif row < 7 and col[s + 4] == pc and can[rk[s + 4] * 8 + att] == 1:
				protected = true
			elif cc > 0 and col[s - 1] == pc and can[rk[s - 1] * 8 + att] == 1:
				protected = true
			elif cc < 3 and col[s + 1] == pc and can[rk[s + 1] * 8 + att] == 1:
				protected = true
			if protected:
				loss = maxi(loss - tv[s], loss / 4)
			against[pc] += loss * (3 if (1 - pc) == ti else 1)
		score += (against[1 - sci] - against[sci]) / 4
	if features.get("tempo", false) and ti >= 0:
		var t := mini(hidden, 8) / 2
		score += t if ti == sci else -t
	return score
