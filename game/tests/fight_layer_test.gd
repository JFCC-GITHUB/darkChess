extends RefCounted

const Harness = preload("res://tests/harness.gd")
const FightLayer = preload("res://presentation/fights.gd")
const Types = preload("res://engine/types.gd")

func _layer():
	var layer = FightLayer.new()
	layer.size = Vector2(400, 300)
	return layer

func _play(layer, rank: String, fast: bool, stays: bool = false, kind: String = "melee") -> void:
	layer.play(kind, Vector2(100, 100), Vector2(200, 100), Vector2(380, 20), "X", Color.WHITE, fast,
		{"type": rank, "color": "red"}, {"type": "horse", "color": "black"}, stays)

## Runs fixed 1/60 s steps until finished; returns simulated seconds, or -1 if unbounded.
func _drive(layer, limit: float) -> float:
	var elapsed := 0.0
	while layer.playing and elapsed < limit:
		layer._process(1.0 / 60.0)
		elapsed += 1.0 / 60.0
	return elapsed if not layer.playing else -1.0

func _cues(rank: String, fast: bool, skip_at: float) -> Array:
	var layer = _layer()
	var got: Array = []
	layer.cue.connect(func(name: String): got.append(name))
	_play(layer, rank, fast)
	if skip_at >= 0.0:
		layer._process(skip_at)
		layer.skip_now()
	_drive(layer, 5.0)
	layer.free()
	return got

func run() -> Dictionary:
	var h = Harness.new()
	for rank in Types.PIECE_TYPES:
		h.ok(FightLayer.CHOREO.has(rank), rank + " has its own move")
		var c: Dictionary = FightLayer.CHOREO[rank]
		h.ok(c["impact"] < c["settle"] and c["settle"] + 0.25 <= c["sec"], rank + " lands, then settles in time")
		if rank != "general":
			var general: Dictionary = FightLayer.CHOREO["general"]
			h.ok(general["sec"] > c["sec"] and general["shake"] > c["shake"] and general["burst"] > c["burst"], "the general outweighs the " + rank)
		h.eq(_cues(rank, false, -1.0), ["swing", "hit", "fall", "slide"], rank + " cues in order")
		h.eq(_cues(rank, true, -1.0), [], rank + " fast fight has no cues")
		h.ok(_cues(rank, false, 0.2).size() <= 1, rank + " skip stops later cues")
		var layer = _layer()
		var count := [0]
		layer.finished.connect(func(): count[0] += 1)
		_play(layer, rank, false)
		var secs := _drive(layer, 5.0)
		h.ok(secs >= 1.0 and secs <= 1.8, rank + " takes 1 to 1.8 s")
		_play(layer, rank, true)
		secs = _drive(layer, 1.0)
		h.ok(secs > 0.0 and secs <= 0.2, rank + " fast bounded")
		_play(layer, rank, false, true)
		layer._process(0.5)
		layer.skip_now()
		layer.skip_now()
		secs = _drive(layer, 1.0)
		h.ok(secs > 0.0 and secs <= 0.2, rank + " skip bounded")
		h.eq(count[0], 3, rank + " finished once per fight")
		_play(layer, rank, false)
		layer.abort()
		layer.abort()
		layer.skip_now()
		h.ok(not layer.playing, rank + " abort stops")
		h.eq(count[0], 4, rank + " abort finished once")
		layer.free()
	return h.report()
