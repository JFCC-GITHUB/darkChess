extends RefCounted

const Harness = preload("res://tests/harness.gd")
const Ai = preload("res://engine/ai.gd")
const AiLevels = preload("res://engine/ai_levels.gd")
const Selfplay = preload("res://tests/selfplay.gd")

## [higher level, games, budget scale]: short seeded self-play, kept small so the suite stays fast.
## The strong pairs get a smaller scale because their searches are slow.
const PAIRS := [
	["casual", 8, 0.1],
	["standard", 6, 0.1],
	["challenging", 4, 0.05],
	["master", 2, 0.02],
]

## Each level does not lose clearly against the next lower one. The clock is a deterministic
## call counter, so the games repeat and do not depend on wall time. Draws and ties never count.
func run() -> Dictionary:
	var h = Harness.new()
	var real := Ai.clock
	for p in PAIRS:
		var hi: String = p[0]
		var lo: String = AiLevels.IDS[AiLevels.IDS.find(hi) - 1]
		var r := Selfplay.pair(hi, lo, int(p[1]), float(p[2]))
		h.ok(int(r["higher"]) + 1 >= int(r["lower"]), "%s not clearly worse than %s %s" % [hi, lo, str(r)])
	Ai.clock = real
	return h.report()
