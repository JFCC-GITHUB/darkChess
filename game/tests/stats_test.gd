extends RefCounted

const Stats = preload("res://engine/stats.gd")
const Harness = preload("res://tests/harness.gd")

func run() -> Dictionary:
	var h = Harness.new()
	_rate_and_streaks(h)
	_pvp(h)
	_unrecord(h)
	_files(h)
	_near(h)
	return h.report()

func _sum(kind: String, winner: String, mode: String = "pvc", diff: String = "standard") -> Dictionary:
	return {"kind": kind, "winner": winner, "moves": 10, "captured_red": 0, "captured_black": 0, "reason": "resign", "mode": mode, "difficulty": diff}

func _rate_and_streaks(h) -> void:
	var s := Stats.empty()
	h.eq(Stats.rate(s["overall"]), -1.0, "no games")
	Stats.record(s, _sum("win", "red"), "red")
	Stats.record(s, _sum("win", "black"), "red")
	Stats.record(s, _sum("win", "red"), "red")
	Stats.record(s, _sum("win", "red"), "red")
	Stats.record(s, _sum("draw", ""), "red")
	var o: Dictionary = s["overall"]
	h.eq([o["games"], o["wins"], o["losses"], o["draws"]], [5, 3, 1, 1], "counts")
	h.ok(is_equal_approx(Stats.rate(o), 0.6), "60 percent")
	h.eq(o["streak"], 0, "draw ends streak")
	h.eq(o["best"], 2, "best streak")
	h.eq(s["difficulty"]["standard"]["wins"], 3, "per difficulty")
	Stats.record(s, _sum("win", "black"), "black")
	Stats.record(s, _sum("win", "black", "pvc", "hard"), "black")
	h.eq(s["overall"]["streak"], 2, "current streak")
	h.eq(s["difficulty"]["hard"]["streak"], 1, "hard streak")

func _pvp(h) -> void:
	var s := Stats.empty()
	Stats.record(s, _sum("win", "red", "pvp", ""), "")
	Stats.record(s, _sum("win", "black", "pvp", ""), "")
	Stats.record(s, _sum("draw", "", "pvp", ""), "")
	h.eq(s["pvp"], {"games": 3, "red_wins": 1, "black_wins": 1, "draws": 1}, "pvp counters")
	h.eq(s["overall"]["games"], 0, "pvp leaves personal alone")
	h.eq(Stats.rate(s["overall"]), -1.0, "pvp leaves rate alone")

func _unrecord(h) -> void:
	var s := Stats.empty()
	Stats.record(s, _sum("win", "red"), "red")
	var before: Dictionary = s.duplicate(true)
	var token := Stats.record(s, _sum("win", "red"), "red")
	h.eq(s["overall"]["games"], 2, "recorded")
	Stats.unrecord(s, token)
	h.eq(s, before, "unrecord restores")
	Stats.record(s, _sum("win", "red"), "red")
	h.eq(s["overall"]["wins"], 2, "re-record counts once")

## The closest loss per level, kept through a save, an old file and a damaged value.
func _near(h) -> void:
	var s := Stats.empty()
	for taken in [9, 14, 11]:
		var lost := _sum("win", "black")
		lost["captured_black"] = taken
		Stats.record(s, lost, "red")
	var won := _sum("win", "red")
	won["captured_red"] = 15
	Stats.record(s, won, "red")
	h.eq(s["near"], {"standard": 2}, "only losses count, the closest stays")
	h.eq(Stats.from_json(Stats.to_json(s)), s, "near round trip")
	var old: Dictionary = s.duplicate(true)
	old.erase("near")
	var loaded := Stats.from_json(JSON.stringify(old))
	h.eq([loaded["overall"], loaded["near"]], [s["overall"], {}], "a file from 0.8.1 keeps its record")
	old["near"] = {"standard": "x", "casual": 99}
	loaded = Stats.from_json(JSON.stringify(old))
	h.eq([loaded["overall"], loaded["near"]], [s["overall"], {}], "a bad value costs nothing else")

func _files(h) -> void:
	var s := Stats.empty()
	Stats.record(s, _sum("win", "red"), "red")
	var path := "user://stats_test.json"
	h.ok(Stats.save_to(path, s), "saved")
	h.eq(Stats.load_from(path), s, "round trip")
	h.eq(Stats.from_json(Stats.to_json(s)), s, "json round trip")
	h.eq(Stats.load_from("user://no_such_stats.json"), Stats.empty(), "missing file")
	var bad := FileAccess.open(path, FileAccess.WRITE)
	bad.store_string("{not json")
	bad.close()
	h.eq(Stats.load_from(path), Stats.empty(), "damaged file")
	h.eq(Stats.from_json("{\"version\": 1, \"overall\": 5}"), Stats.empty(), "bad shape")
	h.eq(Stats.from_json("{\"version\": 9}"), Stats.empty(), "unknown version")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
