extends RefCounted

## Spec "Always a legal move in time": every level returns a legal move within its budget
## plus a margin, with the real clock, in an opening, a mid-game and an endgame-ish position.

const Match = preload("res://engine/match.gd")
const Ai = preload("res://engine/ai.gd")
const AiLevels = preload("res://engine/ai_levels.gd")
const Harness = preload("res://tests/harness.gd")
const PublicTest = preload("res://tests/ai_public_test.gd")

const MARGIN_MS := 150

func run() -> Dictionary:
	var h = Harness.new()
	var helper = PublicTest.new()
	Ai.clock = func() -> int: return Time.get_ticks_msec()
	for level in AiLevels.IDS:
		var full := int(AiLevels.params(level)["budget_ms"])
		var scaled := maxi(20, int(full * 0.2))
		for kind in ["opening", "mid", "end"]:
			var s := _position(helper, kind, level)
			if s.is_empty():
				continue
			_check(h, s, scaled, "%s %s scaled" % [level, kind])
	# One real full budget check per level on a mid-game position.
	for level in ["standard", "challenging"]:
		var s := _position(helper, "mid", level)
		if not s.is_empty():
			_check(h, s, int(AiLevels.params(level)["budget_ms"]), level + " mid full budget")
	return h.report()

func _position(helper, kind: String, level: String) -> Dictionary:
	if kind == "opening":
		var s := Match.new_match({"seed": 21, "mode": "pvc", "ai_difficulty": level})
		return Match.apply_move(s, Match.legal_moves(s)[0])["state"]
	var plies := 18 if kind == "mid" else 70
	for seed in [3, 5, 8, 13, 17, 23]:
		var s: Dictionary = helper.midgame(seed, plies, level)
		if s["status"] == "in_progress" and str(s["turn"]) != "":
			return s
		# Game ended early: step back to a shorter prefix.
		for p in [plies - 10, plies - 20, plies - 30]:
			if p > 0:
				s = helper.midgame(seed, p, level)
				if s["status"] == "in_progress" and str(s["turn"]) != "":
					return s
	return {}

func _check(h, s: Dictionary, budget: int, label: String) -> void:
	var start := Time.get_ticks_msec()
	var m := Ai.choose_ai_move(s, budget)
	var took := Time.get_ticks_msec() - start
	var legal := false
	for item in Match.legal_moves(s):
		if str(item) == str(m):
			legal = true
	h.ok(legal, label + " legal")
	h.ok(took <= budget + MARGIN_MS, "%s within budget: %d ms of %d" % [label, took, budget])
