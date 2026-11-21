extends RefCounted

const Match = preload("res://engine/match.gd")
const Ai = preload("res://engine/ai.gd")
const AiPool = preload("res://engine/ai_pool.gd")
const AiEval = preload("res://engine/ai_eval.gd")
const AiLevels = preload("res://engine/ai_levels.gd")
const Harness = preload("res://tests/harness.gd")
const PublicTest = preload("res://tests/ai_public_test.gd")

func run() -> Dictionary:
	var h = Harness.new()
	var helper = PublicTest.new()
	var state := Match.new_match({"seed": 11, "mode": "pvc", "ai_difficulty": "standard"})
	var flip: Dictionary = Match.legal_moves(state)[0]
	var opened: Dictionary = Match.apply_move(state, flip)
	state = opened["state"]
	var start := Time.get_ticks_msec()
	var move := Ai.choose_ai_move(state, 500)
	h.ok(Time.get_ticks_msec() - start < 500, "within 500 ms")
	h.ok(_has(state, move), "legal")
	h.eq(Ai.depth_for(state), AiLevels.params("standard")["depth"], "standard depth")
	for difficulty in AiLevels.IDS:
		var s := Match.new_match({"seed": 4, "mode": "pvc", "ai_difficulty": difficulty})
		var o: Dictionary = Match.apply_move(s, Match.legal_moves(s)[0])
		h.eq(Ai.depth_for(o["state"]), AiLevels.params(difficulty)["depth"], difficulty)
		var m := Ai.choose_ai_move(o["state"], 200)
		h.ok(_has(o["state"], m), difficulty + " legal")
	# The deadline stops the search after the first root move.
	var ticks := [0]
	Ai.clock = func() -> int:
		ticks[0] += 1
		return 0 if ticks[0] <= 2 else 10000
	var cut := Ai.choose_ai_move(state, 500)
	h.eq(Ai.branches_started, 1, "stops after deadline")
	h.ok(_has(state, cut), "legal when cut")
	Ai.clock = func() -> int: return Time.get_ticks_msec()
	var empty := Match.new_match({"seed": 1, "mode": "pvp"})
	empty["board"] = []
	empty["board"].resize(32)
	empty["turn"] = "red"
	empty["status"] = "in_progress"
	var none := Ai.choose_ai_move(empty, 10)
	h.ok(none.is_empty(), "empty legal moves raises")
	_legal_tiny_budget(h, helper)
	_deterministic(h, helper)
	_move_generation(h, helper)
	_flip_valued_by_pool(h, helper)
	_ordering_and_cutoffs(h, helper)
	_beginner_random(h, helper)
	return h.report()

func _legal_tiny_budget(h, helper) -> void:
	for seed in [2, 6]:
		for level in AiLevels.IDS:
			for plies in [1, 12]:
				var s: Dictionary = helper.midgame(seed, plies, level)
				if s["status"] != "in_progress":
					continue
				var m := Ai.choose_ai_move(s, 1)
				h.ok(_has(s, m), "tiny budget legal %s seed %d plies %d" % [level, seed, plies])

func _deterministic(h, helper) -> void:
	var calls := [0]
	Ai.clock = func() -> int:
		calls[0] += 1
		return calls[0]
	for level in AiLevels.IDS:
		var s: Dictionary = helper.midgame(5, 10, level)
		calls[0] = 0
		var a := Ai.choose_ai_move(s, 120)
		calls[0] = 0
		var b := Ai.choose_ai_move(s, 120)
		h.eq(str(a), str(b), "same move twice " + level)
	Ai.clock = func() -> int: return Time.get_ticks_msec()
	# Real clock with a budget the shallow level finishes in: same depth, same move.
	var casual: Dictionary = helper.midgame(5, 10, "casual")
	h.eq(str(Ai.choose_ai_move(casual, 5000)), str(Ai.choose_ai_move(casual, 5000)), "same move real clock")

## The compact move generator agrees with the rules engine.
func _move_generation(h, helper) -> void:
	for seed in [1, 2, 3, 4]:
		for plies in [0, 6, 14, 24]:
			var s: Dictionary = helper.midgame(seed, plies)
			if s["status"] != "in_progress" or str(s["turn"]) == "":
				continue
			var view := AiPool.public_view(s)
			var search := Ai.Search.new()
			search.setup(view, AiLevels.params("standard"))
			var mine: Array[String] = []
			for m in search.gen(-1):
				mine.append(str(Ai._to_dict(m)))
			var theirs: Array[String] = []
			for m in Match.legal_moves(s):
				theirs.append(str(m))
			mine.sort()
			theirs.sort()
			h.eq(mine, theirs, "moves match rules seed %d plies %d" % [seed, plies])

## The value of a flip is the pool-weighted average of the position after each identity.
func _flip_valued_by_pool(h, helper) -> void:
	var s: Dictionary = helper.midgame(3, 12)
	var view := AiPool.public_view(s)
	var params := AiLevels.params("master")
	var search := Ai.Search.new()
	search.setup(view, params)
	var pool := AiPool.unseen(view)
	var total := 0
	for k in pool:
		total += int(pool[k])
	var sq := -1
	for i in 32:
		var p = s["board"][i]
		if p != null and not p["face_up"]:
			sq = i
			break
	var expected := 0.0
	for key in pool:
		if int(pool[key]) == 0:
			continue
		var parts: PackedStringArray = str(key).split("_")
		var after: Dictionary = s.duplicate(true)
		after["board"][sq] = {"id": "x", "color": parts[0], "type": parts[1], "face_up": true, "captured": false}
		after["turn"] = Types_opposite(str(s["turn"]))
		var rest := pool.duplicate()
		rest[key] = int(rest[key]) - 1
		var v := float(AiEval.evaluate(AiPool.public_view(after), rest, str(after["turn"]), params["features"]))
		expected += float(pool[key]) / float(total) * clampf(v, -9000.0, 9000.0)
	var got: float = search.move_value((sq << 2) | (sq << 7), 1, -10001.0, 10001.0, 0)
	h.ok(absf(got + expected) < 1e-6, "flip valued by pool: got %s expected %s" % [got, -expected])

func Types_opposite(color: String) -> String:
	return "black" if color == "red" else "red"

func _ordering_and_cutoffs(h, helper) -> void:
	var s: Dictionary = helper.midgame(3, 30, "standard")
	var ordered := Ai.analyze(s, 3, true, true, true)
	var unordered := Ai.analyze(s, 3, false, true, true)
	h.eq(str(ordered["move"]), str(unordered["move"]), "ordering keeps the move")
	h.ok(absf(float(ordered["score"]) - float(unordered["score"])) < 1e-6, "ordering keeps the score")
	h.ok(int(ordered["nodes"]) < int(unordered["nodes"]), "ordering searches fewer nodes: %d vs %d" % [ordered["nodes"], unordered["nodes"]])
	var pruned := Ai.analyze(s, 2, true, true, false)
	var plain := Ai.analyze(s, 2, true, false, false)
	h.eq(str(pruned["move"]), str(plain["move"]), "cutoffs keep the move")
	h.ok(absf(float(pruned["score"]) - float(plain["score"])) < 1e-6, "cutoffs keep the score")
	h.ok(int(pruned["nodes"]) < int(plain["nodes"]), "cutoffs search fewer nodes: %d vs %d" % [pruned["nodes"], plain["nodes"]])

## Beginner: seeded and repeatable, always legal.
func _beginner_random(h, helper) -> void:
	var s: Dictionary = helper.midgame(9, 8, "beginner")
	var moves: Dictionary = {}
	for ply_seed in 6:
		s["rng_seed"] = ply_seed
		var a := Ai.choose_ai_move(s, 400)
		var b := Ai.choose_ai_move(s, 400)
		h.eq(str(a), str(b), "beginner repeatable seed %d" % ply_seed)
		h.ok(_has(s, a), "beginner legal")
		moves[str(a)] = true

func _has(state: Dictionary, move: Dictionary) -> bool:
	for item in Match.legal_moves(state):
		if _key(item) == _key(move):
			return true
	return false

func _key(move: Dictionary) -> String:
	return str(move)
