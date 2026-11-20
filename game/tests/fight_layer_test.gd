extends RefCounted

const Harness = preload("res://tests/harness.gd")
const FightLayer = preload("res://presentation/fights.gd")

const GENERAL := {"type": "general", "color": "red"}
const FOE := {"type": "general", "color": "black"}

func _layer(staged: bool):
	var layer = FightLayer.new()
	layer.size = Vector2(400, 300)
	if staged:
		for clip in layer.clips.clips:
			var strip := Image.create(24 * layer.clips.frames(clip), 32, false, Image.FORMAT_RGBA8)
			strip.fill(Color.WHITE)
			var tex := ImageTexture.create_from_image(strip)
			for side in ["red", "black"]:
				for rank in ["general", "advisor", "chariot", "horse", "cannon", "soldier"]:
					layer.clips.inject(rank, side, clip, tex)
	return layer

const KINDS := {
	"melee": ["chariot", "horse"],
	"artillery": ["cannon", "chariot"],
	"royal": ["general", "advisor"],
	"giant-slayer": ["soldier", "general"],
}
const CHOREO_KEYS := ["impact", "projectile", "fire", "flight", "lunge", "jump", "knock", "shake", "flash", "hitstop"]
var _kind := "melee"

func _play(layer, fast: bool, staged: bool) -> void:
	if staged:
		var pair: Array = KINDS[_kind]
		layer.play(_kind, Vector2(100, 100), Vector2(200, 100), Vector2(380, 20), "X", Color.WHITE, fast, {"type": pair[0], "color": "red"}, {"type": pair[1], "color": "black"})
	else:
		layer.play("melee", Vector2(100, 100), Vector2(200, 100), Vector2(380, 20), "X", Color.WHITE, fast, GENERAL, {"type": "undrawn", "color": "black"})

## Runs fixed 1/60 s steps until finished; returns simulated seconds, or -1 if unbounded.
func _drive(layer, limit: float, on_step: Callable = Callable()) -> float:
	var elapsed := 0.0
	while layer.playing and elapsed < limit:
		layer._process(1.0 / 60.0)
		elapsed += 1.0 / 60.0
		if on_step.is_valid():
			on_step.call(elapsed)
	return elapsed if not layer.playing else -1.0

func _cues(fast: bool, skip_at: float) -> Array:
	var layer = _layer(true)
	var got: Array = []
	layer.cue.connect(func(name: String): got.append(name))
	_play(layer, fast, true)
	if skip_at >= 0.0:
		layer._process(skip_at)
		layer.skip_now()
	_drive(layer, 5.0)
	return got

func run() -> Dictionary:
	var h = Harness.new()
	var probe = FightLayer.new()
	for kind in KINDS:
		var table: Dictionary = FightLayer.choreo(kind)
		for key in CHOREO_KEYS:
			h.ok(table.has(key), kind + " table has " + key)
		h.eq(bool(table["projectile"]), kind == "artillery", kind + " projectile only for artillery")
		h.eq(float(table["lunge"]) == 0.0, kind == "artillery", kind + " lunge only without projectile")
		probe._kind = kind
		var plan: Dictionary = probe._plan()
		h.ok(float(plan["imp"]) > 0.4 and float(plan["death_at"]) + float(plan["hs"]) < 1.7, kind + " plan fits the stage")
	probe.free()
	var royal: Dictionary = FightLayer.choreo("royal")
	var melee: Dictionary = FightLayer.choreo("melee")
	h.ok(float(royal["flash"]) > float(melee["flash"]) and float(royal["knock"]) > float(melee["knock"]), "royal hits harder than melee")
	var giant: Dictionary = FightLayer.choreo("giant-slayer")
	h.ok(float(giant["hitstop"]) > 0.0 and float(giant["flash"]) > float(royal["flash"]), "giant-slayer has hit-stop and the biggest flash")
	for kind in KINDS:
		_kind = kind
		h.eq(_cues(false, -1.0), ["swing", "hit", "fall", "slide"], kind + " normal fight cues in order")
		h.eq(_cues(true, -1.0), [], kind + " fast fight has no cues")
		h.ok(_cues(false, 0.3).size() <= 1, kind + " skip stops later cues")
		_check_kind(h, kind, true)
	_kind = "melee"
	_check_kind(h, "fallback", false)
	return h.report()

func _check_kind(h, kind: String, staged: bool) -> void:
	_kind = kind
	for _once in [0]:
		var tag := (kind + " ") if staged else "fallback "
		var layer = _layer(staged)
		var count := [0]
		layer.finished.connect(func(): count[0] += 1)
		_play(layer, false, staged)
		h.eq(layer._staged, staged, tag + "mode")
		var secs: float = _drive(layer, 5.0)
		h.ok(secs > 0.0, tag + "normal ends")
		if staged:
			h.ok(secs >= 2.0 and secs <= 3.0, tag + "normal 2-3 s")
		layer._process(1.0 / 60.0)
		h.ok(not layer.has_visuals(), tag + "normal leaves nothing")
		h.eq(count[0], 1, tag + "normal finished once")

		count[0] = 0
		_play(layer, true, staged)
		secs = _drive(layer, 1.0)
		h.ok(secs > 0.0 and secs <= 0.2, tag + "fast bounded")
		layer._process(1.0 / 60.0)
		h.ok(not layer.has_visuals(), tag + "fast leaves nothing")
		h.eq(count[0], 1, tag + "fast finished once")

		count[0] = 0
		_play(layer, false, staged)
		layer._process(0.5)
		layer.skip_now()
		layer.skip_now()
		secs = _drive(layer, 1.0)
		h.ok(secs > 0.0 and secs <= 0.2, tag + "skip bounded")
		layer._process(1.0 / 60.0)
		h.ok(not layer.has_visuals(), tag + "skip leaves nothing")
		h.eq(count[0], 1, tag + "skip finished once")

		count[0] = 0
		_play(layer, false, staged)
		layer._process(0.5)
		layer.abort()
		layer.abort()
		h.ok(not layer.playing and not layer.has_visuals(), tag + "abort leaves nothing")
		layer._process(1.0)
		h.eq(count[0], 1, tag + "abort finished once")
		layer.skip_now()
		h.eq(count[0], 1, tag + "skip after abort silent")
		layer.free()
