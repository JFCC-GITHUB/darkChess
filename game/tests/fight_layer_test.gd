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
		var swings := ["swing_" + rank]
		if rank == "soldier":
			swings = [swings[0], swings[0], swings[0]]
		h.eq(_cues(rank, false, -1.0), swings + ["hit_" + rank, "fall", "slide"], rank + " cues in order")
		h.eq(_cues(rank, true, -1.0), [], rank + " fast fight has no cues")
		h.ok(_cues(rank, false, 0.1).size() <= 1, rank + " skip stops later cues")
		var layer = _layer()
		var count := [0]
		layer.finished.connect(func(): count[0] += 1)
		_play(layer, rank, false)
		var secs := _drive(layer, 5.0)
		h.ok(secs >= 0.9 and secs <= 1.5, rank + " takes 0.9 to 1.5 s")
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
	_stays_on_screen(h)
	return h.report()

## Every rank, on both boards, wide and tall, attacking every neighbour from every square: the
## attacker is wholly on screen at every moment.
func _stays_on_screen(h) -> void:
	for script: String in ["res://presentation/board_view.gd", "res://presentation/sanguo_board_view.gd"]:
		for shape: Array in [[Vector2(960, 720), false], [Vector2(1170, 720), false], [Vector2(720, 1118), true], [Vector2(720, 612), true]]:
			var board = load(script).new()
			board.size = shape[0]
			board.portrait = shape[1]
			var layer = FightLayer.new()
			layer.size = shape[0]
			layer.board = board
			var out: Array = []
			for rank in Types.PIECE_TYPES:
				for from in 32:
					for to in [from - 4, from + 4, from - 1 if from % 4 > 0 else -1, from + 1 if from % 4 < 3 else -1]:
						if to < 0 or to > 31:
							continue
						var piece := {"type": rank, "color": "red"}
						layer.play("melee", board.square_center(from), board.square_center(to), Vector2.ZERO, "X", Color.WHITE, false, piece, {"type": "horse", "color": "black"})
						var dir: Vector2 = (layer._to - layer._from).normalized()
						var area := Rect2(Vector2.ZERO, layer.size).grow(0.5)
						for i in 30:
							var now := float(FightLayer.CHOREO[rank]["settle"]) * i / 29.0
							var at: Vector2 = layer._attack_path(now, board.piece_width(), dir)
							var rect: Rect2 = board.piece_rect(piece)
							rect.position += at
							if not area.encloses(rect):
								out.append([rank, from, to, now])
						layer.abort()
			h.eq(out.slice(0, 3), [], "%s %s %s attackers stay on screen" % [script.get_file(), shape[0], shape[1]])
			layer.free()
			board.free()
