extends RefCounted

const Harness = preload("res://tests/harness.gd")
const FightLayer = preload("res://presentation/fights.gd")

const KINDS: PackedStringArray = ["melee", "artillery", "royal", "giant-slayer"]

func _layer():
	var layer = FightLayer.new()
	layer.size = Vector2(400, 300)
	return layer

func _play(layer, kind: String, fast: bool, stays: bool = false) -> void:
	layer.play(kind, Vector2(100, 100), Vector2(200, 100), Vector2(380, 20), "X", Color.WHITE, fast,
		{"type": "chariot", "color": "red"}, {"type": "horse", "color": "black"}, stays)

## Runs fixed 1/60 s steps until finished; returns simulated seconds, or -1 if unbounded.
func _drive(layer, limit: float) -> float:
	var elapsed := 0.0
	while layer.playing and elapsed < limit:
		layer._process(1.0 / 60.0)
		elapsed += 1.0 / 60.0
	return elapsed if not layer.playing else -1.0

func _cues(kind: String, fast: bool, skip_at: float) -> Array:
	var layer = _layer()
	var got: Array = []
	layer.cue.connect(func(name: String): got.append(name))
	_play(layer, kind, fast)
	if skip_at >= 0.0:
		layer._process(skip_at)
		layer.skip_now()
	_drive(layer, 5.0)
	layer.free()
	return got

func run() -> Dictionary:
	var h = Harness.new()
	for kind in KINDS:
		h.ok(FightLayer.CHOREO.has(kind), kind + " has a timing")
		h.eq(_cues(kind, false, -1.0), ["swing", "hit", "fall", "slide"], kind + " cues in order")
		h.eq(_cues(kind, true, -1.0), [], kind + " fast fight has no cues")
		h.ok(_cues(kind, false, 0.2).size() <= 1, kind + " skip stops later cues")
		var layer = _layer()
		var count := [0]
		layer.finished.connect(func(): count[0] += 1)
		_play(layer, kind, false)
		var secs := _drive(layer, 5.0)
		h.ok(secs >= 1.0 and secs <= 1.4, kind + " takes about 1.2 s")
		_play(layer, kind, true)
		secs = _drive(layer, 1.0)
		h.ok(secs > 0.0 and secs <= 0.2, kind + " fast bounded")
		_play(layer, kind, false, true)
		layer._process(0.5)
		layer.skip_now()
		layer.skip_now()
		secs = _drive(layer, 1.0)
		h.ok(secs > 0.0 and secs <= 0.2, kind + " skip bounded")
		h.eq(count[0], 3, kind + " finished once per fight")
		_play(layer, kind, false)
		layer.abort()
		layer.abort()
		layer.skip_now()
		h.ok(not layer.playing, kind + " abort stops")
		h.eq(count[0], 4, kind + " abort finished once")
		layer.free()
	return h.report()
