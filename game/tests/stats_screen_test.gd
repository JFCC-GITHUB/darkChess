extends RefCounted

const Harness = preload("res://tests/harness.gd")
const Stats = preload("res://engine/stats.gd")
const StatsScreen = preload("res://presentation/stats_screen.gd")

func _sum(kind: String, winner: String, mode: String = "pvc", diff: String = "standard") -> Dictionary:
	return {"kind": kind, "winner": winner, "moves": 10, "captured_red": 0, "captured_black": 0, "reason": "resign", "mode": mode, "difficulty": diff}

func run() -> Dictionary:
	var h = Harness.new()
	var tree := Engine.get_main_loop() as SceneTree
	var screen = StatsScreen.new()
	tree.root.add_child(screen)
	var s := Stats.empty()
	screen.open(s)
	var t: Array = screen.table()
	h.eq(t.size(), 6, "overall plus five levels")
	h.eq(t[0], PackedStringArray(["總計", "0", "0", "0", "0", "—", "0", "0"]), "empty overall with placeholder")
	h.eq([t[1][0], t[2][0], t[3][0], t[4][0], t[5][0]], ["入門", "休閒", "標準", "挑戰", "大師"], "level names")
	h.eq(t[3][5], "—", "empty level placeholder")
	h.eq(screen.pvp_text(), "兩人對弈  場數 0  紅方勝 0  黑方勝 0  和棋 0", "empty pvp")

	Stats.record(s, _sum("win", "red"), "red")
	Stats.record(s, _sum("win", "black"), "red")
	Stats.record(s, _sum("win", "red"), "red")
	Stats.record(s, _sum("win", "red"), "red")
	Stats.record(s, _sum("draw", ""), "red")
	Stats.record(s, _sum("win", "red", "pvp"), "")
	screen.refresh()
	t = screen.table()
	h.eq(t[0], PackedStringArray(["總計", "5", "3", "1", "1", "60%", "0", "2"]), "overall row")
	h.eq(t[3], PackedStringArray(["標準", "5", "3", "1", "1", "60%", "0", "2"]), "standard row")
	h.eq(t[1][1], "0", "other level empty")
	h.eq(screen.pvp_text(), "兩人對弈  場數 1  紅方勝 1  黑方勝 0  和棋 0", "pvp totals")

	var events: Array = []
	screen.closed.connect(func() -> void: events.append("closed"))
	screen.reset_confirmed.connect(func() -> void: events.append("reset"))
	# Cancel leaves everything unchanged.
	screen.on_key(KEY_ENTER)
	h.ok(screen.is_confirming(), "reset asks first")
	h.eq(screen.row_ids(), PackedStringArray(["confirm", "cancel"]), "confirm rows")
	screen.on_key(KEY_ENTER)
	h.ok(not screen.is_confirming(), "cancel leaves the prompt")
	h.eq(s["overall"]["games"], 5, "cancel keeps stats")
	# Esc in the prompt only cancels it.
	screen.on_key(KEY_ENTER)
	screen.on_key(KEY_ESCAPE)
	h.ok(screen.is_open() and not screen.is_confirming(), "esc cancels the prompt only")
	# Confirm resets.
	screen.on_key(KEY_ENTER)
	screen.on_key(KEY_UP)
	screen.on_key(KEY_ENTER)
	h.eq(events, ["reset"], "reset signalled")
	h.eq(s["overall"]["games"], 0, "reset zeroes")
	h.eq(screen.table()[0][5], "—", "placeholder after reset")
	h.eq(s["pvp"]["games"], 0, "reset clears pvp")
	# Back closes.
	screen.on_key(KEY_DOWN)
	screen.on_key(KEY_ENTER)
	h.eq(events, ["reset", "closed"], "back closes")
	h.ok(not screen.is_open(), "hidden")
	screen.open(s)
	screen.on_key(KEY_ESCAPE)
	h.ok(not screen.is_open(), "esc closes")
	screen.free()
	return h.report()
