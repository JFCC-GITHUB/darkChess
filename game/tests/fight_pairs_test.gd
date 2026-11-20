extends RefCounted

const Harness = preload("res://tests/harness.gd")
const FightLayer = preload("res://presentation/fights.gd")
const Types = preload("res://engine/types.gd")

## Every attacker/defender rank pair with the real sprite strips: staged, bounded, finishes once.
func run() -> Dictionary:
	var h = Harness.new()
	for a in Types.PIECE_TYPES:
		for d in Types.PIECE_TYPES:
			var layer = FightLayer.new()
			layer.size = Vector2(400, 300)
			var count := [0]
			layer.finished.connect(func(): count[0] += 1)
			var kind := "artillery" if a == "cannon" else ("giant-slayer" if a == "soldier" and d == "general" else ("royal" if a == "general" else "melee"))
			layer.play(kind, Vector2(100, 100), Vector2(200, 100), Vector2(380, 20), "X", Color.WHITE, false,
				{"type": a, "color": "red"}, {"type": d, "color": "black"})
			var tag := "%s vs %s" % [a, d]
			h.ok(layer._staged, tag + " staged with real strips")
			var secs := 0.0
			while layer.playing and secs < 5.0:
				layer._process(1.0 / 60.0)
				secs += 1.0 / 60.0
			h.ok(not layer.playing and secs >= 2.0 and secs <= 3.5, tag + " ends in 2-3.5 s")
			h.eq(count[0], 1, tag + " finished once")
	return h.report()
