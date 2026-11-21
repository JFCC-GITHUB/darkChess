extends RefCounted

const Harness = preload("res://tests/harness.gd")
const AiLevels = preload("res://engine/ai_levels.gd")

func run() -> Dictionary:
	var h = Harness.new()
	h.eq(AiLevels.IDS, PackedStringArray(["beginner", "casual", "standard", "challenging", "master"]), "level ids")
	var last_budget := 0
	var last_depth := 0
	for id in AiLevels.IDS:
		var p := AiLevels.params(id)
		for key in ["depth", "budget_ms", "chance_limit", "features", "random"]:
			h.ok(p.has(key), "%s has %s" % [id, key])
		h.ok(AiLevels.is_level(id), "is_level " + id)
		h.ok(int(p["budget_ms"]) > last_budget, "budget increases at " + id)
		h.ok(int(p["depth"]) >= last_depth, "depth non-decreasing at " + id)
		last_budget = int(p["budget_ms"])
		last_depth = int(p["depth"])
	for bad in ["", "nope", "Master"]:
		h.eq(AiLevels.params(bad), AiLevels.params("standard"), "fallback for '%s'" % bad)
		h.ok(not AiLevels.is_level(bad), "not a level '%s'" % bad)
	return h.report()
