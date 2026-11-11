extends RefCounted

const Match = preload("res://engine/match.gd")
const Ai = preload("res://engine/ai.gd")
const Harness = preload("res://tests/harness.gd")

func run() -> Dictionary:
	var h = Harness.new()
	var state := Match.new_match({"seed": 11, "mode": "pvc", "ai_difficulty": "standard"})
	var flip: Dictionary = Match.legal_moves(state)[0]
	var opened: Dictionary = Match.apply_move(state, flip)
	state = opened["state"]
	var start := Time.get_ticks_msec()
	var move := Ai.choose_ai_move(state, 500)
	h.ok(Time.get_ticks_msec() - start < 500, "within 500 ms")
	h.ok(_has(state, move), "legal")
	var again := Ai.choose_ai_move(state, 500)
	h.eq(_key(again), _key(move), "same move")
	h.eq(Ai.depth_for(state), 2, "standard depth")
	for difficulty in ["casual", "standard", "challenging"]:
		var s := Match.new_match({"seed": 4, "mode": "pvc", "ai_difficulty": difficulty})
		var o: Dictionary = Match.apply_move(s, Match.legal_moves(s)[0])
		h.eq(Ai.depth_for(o["state"]), 1 if difficulty == "casual" else (3 if difficulty == "challenging" else 2), difficulty)
		var m := Ai.choose_ai_move(o["state"], 200)
		h.ok(_has(o["state"], m), difficulty + " legal")
	var ticks := [0]
	Ai.clock = func() -> int:
		ticks[0] += 1
		return 0 if ticks[0] <= 2 else 10000
	Ai.choose_ai_move(state, 500)
	h.eq(Ai.branches_started, 1, "stops after deadline")
	Ai.clock = func() -> int: return Time.get_ticks_msec()
	var empty := Match.new_match({"seed": 1, "mode": "pvp"})
	empty["board"] = []
	empty["board"].resize(32)
	empty["turn"] = "red"
	empty["status"] = "in_progress"
	var none := Ai.choose_ai_move(empty, 10)
	h.ok(none.is_empty(), "empty legal moves raises")
	return h.report()

func _has(state: Dictionary, move: Dictionary) -> bool:
	for item in Match.legal_moves(state):
		if _key(item) == _key(move):
			return true
	return false

func _key(move: Dictionary) -> String:
	return str(move)
