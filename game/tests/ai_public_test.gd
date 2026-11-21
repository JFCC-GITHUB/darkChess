extends RefCounted

const Types = preload("res://engine/types.gd")
const Match = preload("res://engine/match.gd")
const Ai = preload("res://engine/ai.gd")
const AiPool = preload("res://engine/ai_pool.gd")
const AiLevels = preload("res://engine/ai_levels.gd")
const Harness = preload("res://tests/harness.gd")

## Plays `plies` deterministic pseudo-random legal moves from a seeded match.
func midgame(seed: int, plies: int, level: String = "standard") -> Dictionary:
	var state := Match.new_match({"seed": seed, "mode": "pvc", "ai_difficulty": level})
	var pick := seed * 7919 + 13
	for i in plies:
		var moves := Match.legal_moves(state)
		if moves.is_empty() or state["status"] != "in_progress":
			break
		pick = (pick * 1103515245 + 12345) & 0x7FFFFFFF
		state = Match.apply_move(state, moves[(pick >> 8) % moves.size()])["state"]
	return state

## Swaps two face-down pieces of different color or type; the public information is unchanged.
func swap_hidden(state: Dictionary) -> Dictionary:
	var other: Dictionary = state.duplicate(true)
	var hidden: Array[int] = []
	for i in 32:
		var p = other["board"][i]
		if p != null and not p["face_up"]:
			hidden.append(i)
	for a in hidden:
		for b in hidden:
			var pa: Dictionary = other["board"][a]
			var pb: Dictionary = other["board"][b]
			if a < b and (pa["type"] != pb["type"] or pa["color"] != pb["color"]):
				other["board"][a] = pb
				other["board"][b] = pa
				return other
	return other

func run() -> Dictionary:
	var h = Harness.new()
	_no_peeking(h)
	_pool(h)
	_view(h)
	return h.report()

func _pool(h) -> void:
	var fresh := Match.new_match({"seed": 2, "mode": "pvp"})
	var full := AiPool.unseen(fresh)
	h.eq(full.size(), 14, "pool keys")
	for color in ["red", "black"]:
		for type in Types.PIECE_TYPES:
			h.eq(full["%s_%s" % [color, type]], Types.PER_SIDE[type], "fresh pool %s %s" % [color, type])
	# Mid-game with captures: the pool equals the multiset of the real face-down pieces.
	var s := Match.new_match({"seed": 6, "mode": "pvc", "ai_difficulty": "standard"})
	var pick := 99
	var captures := 0
	for i in 70:
		var moves := Match.legal_moves(s)
		if moves.is_empty() or s["status"] != "in_progress":
			break
		pick = (pick * 1103515245 + 12345) & 0x7FFFFFFF
		s = Match.apply_move(s, moves[(pick >> 8) % moves.size()])["state"]
		captures = 0
		for r in s["history"]:
			if r["captured"] != null:
				captures += 1
		if captures >= 3 and i > 20:
			break
	h.ok(captures >= 3, "mid-game has captures")
	var real := {}
	for k in AiPool.keys():
		real[k] = 0
	for p in s["board"]:
		if p != null and not p["face_up"]:
			real["%s_%s" % [p["color"], p["type"]]] += 1
	h.eq(AiPool.unseen(s), real, "pool equals the hidden pieces")
	h.eq(AiPool.unseen(AiPool.public_view(s)), real, "pool from the public view")

func _view(h) -> void:
	var s := midgame(4, 14)
	var before := str(s)
	var v := AiPool.public_view(s)
	h.eq(str(s), before, "view leaves the state alone")
	h.ok(not v.has("rng_seed") and v["history"].is_empty(), "view has no seed or history")
	for i in 32:
		var p = s["board"][i]
		var q = v["board"][i]
		if p == null:
			h.ok(q == null, "view empty square")
		elif p["face_up"]:
			h.eq(q["type"], p["type"], "view keeps face-up piece")
		else:
			h.ok(q["type"] == "" and q["color"] == "" and q["id"] == "?", "view hides face-down piece")
	h.eq(Match.legal_moves(v).size(), Match.legal_moves(s).size(), "view has the same legal moves")
	h.ok(not str(v).contains("rng_seed"), "no seed text")

func _no_peeking(h) -> void:
	var calls := [0]
	Ai.clock = func() -> int:
		calls[0] += 1
		return calls[0]
	for seed in [3, 8]:
		for level in AiLevels.IDS:
			var a := midgame(seed, 9, level)
			if a["status"] != "in_progress":
				continue
			var b := swap_hidden(a)
			calls[0] = 0
			var move_a := Ai.choose_ai_move(a, 120)
			calls[0] = 0
			var move_b := Ai.choose_ai_move(b, 120)
			h.eq(str(move_a), str(move_b), "no peeking seed %d %s" % [seed, level])
	Ai.clock = func() -> int: return Time.get_ticks_msec()
