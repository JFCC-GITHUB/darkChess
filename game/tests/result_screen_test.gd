extends RefCounted

const Harness = preload("res://tests/harness.gd")
const Copy = preload("res://presentation/copy.gd")
const ResultScreen = preload("res://presentation/result_screen.gd")

func _sum(kind: String, winner: String, mode: String, reason: String) -> Dictionary:
	return {"kind": kind, "winner": winner, "moves": 42, "captured_red": 5, "captured_black": 7,
		"reason": reason, "mode": mode, "difficulty": "standard"}

func run() -> Dictionary:
	var h = Harness.new()
	var tree := Engine.get_main_loop() as SceneTree
	var screen = ResultScreen.new()
	tree.root.add_child(screen)
	h.ok(not screen.is_open(), "starts hidden")
	h.eq(screen.row_ids(), PackedStringArray(["new_match", "stats", "view_board"]), "row ids")
	h.eq([Copy.text("new_match"), Copy.text("stats"), Copy.text("view_board")], ["新局", "戰績", "看棋盤"], "row text")

	screen.open(_sum("win", "red", "pvc", "capture-out"), "red")
	h.ok(screen.is_open(), "opens")
	h.eq(screen.headline(), "你贏了", "pvc win from the player's side")
	h.eq(screen.line_texts(), PackedStringArray(["步數  42", "紅方吃子  5", "黑方吃子  7", "對方棋子全被吃光"]), "summary lines")
	screen.open(_sum("win", "red", "pvc", "resign"), "black")
	h.eq(screen.headline(), "你輸了", "pvc loss")
	h.eq(screen.line_texts()[3], "認輸", "resign reason")
	screen.open(_sum("win", "black", "pvp", "no-moves"), "")
	h.eq(screen.headline(), "黑方勝", "pvp names the side")
	h.eq(screen.line_texts()[3], "對方無棋可走", "no moves reason")
	screen.open(_sum("draw", "", "pvc", "quiet-ply-limit"), "red")
	h.eq(screen.headline(), "和棋", "draw")
	h.eq(screen.line_texts()[3], "未吃子步數已達上限", "draw reason")

	var got: Array = []
	screen.new_match_requested.connect(func() -> void: got.append("new"))
	screen.stats_requested.connect(func() -> void: got.append("stats"))
	screen.board_requested.connect(func() -> void: got.append("board"))
	screen.open(_sum("draw", "", "pvp", "quiet-ply-limit"), "")
	screen.on_key(KEY_ENTER)
	screen.on_key(KEY_UP)
	screen.on_key(KEY_DOWN)
	screen.on_key(KEY_ENTER)
	screen.on_key(KEY_DOWN)
	screen.on_key(KEY_DOWN)
	screen.on_key(KEY_ENTER)
	screen.on_key(KEY_ESCAPE)
	h.eq(got, ["new", "stats", "board", "board"], "keyboard rows and esc")
	h.ok(not screen.on_key(KEY_Q), "other keys ignored")
	screen.suspend()
	h.ok(not screen.is_open(), "suspend hides")
	screen.resume()
	h.ok(screen.is_open(), "resume shows")
	screen.free()
	return h.report()
