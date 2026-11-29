extends RefCounted

const Board = preload("res://engine/board.gd")
const Match = preload("res://engine/match.gd")
const Harness = preload("res://tests/harness.gd")

func run() -> Dictionary:
	var h = Harness.new()
	_first_flip(h)
	_slide(h)
	_equal(h)
	_soldier(h)
	_cannon(h)
	_illegal(h)
	_undo(h)
	_resign(h)
	_wipe(h)
	_stalemate(h)
	_quiet(h)
	_game_over_click(h)
	_summary(h)
	return h.report()

func _place(body: String, turn: String = "R") -> Dictionary:
	var chars := body.replace(" ", "")
	var mask := ""
	for i in chars.length():
		mask += "0"
	return Board.decode("%s %s %s" % [chars, mask, turn])

func _hidden(chars: String, hidden_idx: Array, turn: String = "-") -> Dictionary:
	var flat := chars.replace(" ", "")
	var mask := ""
	for i in 32:
		mask += "1" if hidden_idx.has(i) else "0"
	return Board.decode("%s %s %s" % [flat, mask, turn])

func _first_flip(h) -> void:
	var state := Match.new_match({"seed": 1, "mode": "pvc", "ai_difficulty": "standard"})
	var move: Dictionary = Match.legal_moves(state)[0]
	var applied: Dictionary = Match.apply_move(state, move)
	h.eq(applied["ok"], true, "flip ok")
	var piece = applied["state"]["board"][move["square"]]
	h.eq(piece["face_up"], true, "flipped")
	h.eq(applied["state"]["first_player_color"], piece["color"], "first color")
	h.eq(applied["state"]["turn"], "black" if piece["color"] == "red" else "red", "turn passed")
	h.eq(applied["state"]["ai_color"], applied["state"]["turn"], "ai is the other color")

func _slide(h) -> void:
	var state := _place("C" + "*".repeat(31))
	var applied: Dictionary = Match.apply_move(state, {"kind": "slide", "from": 0, "to": 1})
	h.eq(applied["ok"], true, "cannon slide")
	h.eq(applied["state"]["board"][1]["type"], "cannon", "cannon moved")
	h.eq(applied["state"]["board"][0], null, "origin empty")
	h.eq(applied["record"]["fight"], "", "slide has no fight")

func _equal(h) -> void:
	var state := _place("Hh" + "*".repeat(30))
	var applied: Dictionary = Match.apply_move(state, {"kind": "capture", "from": 0, "to": 1})
	h.eq(applied["ok"], true, "equal capture")
	h.eq(applied["state"]["board"][1]["color"], "red", "attacker stays")
	h.eq(applied["record"]["fight"], "melee", "melee")

func _soldier(h) -> void:
	var slayer := _place("Sk" + "*".repeat(30))
	var ok: Dictionary = Match.apply_move(slayer, {"kind": "capture", "from": 0, "to": 1})
	h.eq(ok["ok"], true, "soldier takes general")
	h.eq(ok["record"]["fight"], "giant-slayer", "giant-slayer")
	var royal := _place("Ks" + "*".repeat(30))
	var bad: Dictionary = Match.apply_move(royal, {"kind": "capture", "from": 0, "to": 1})
	h.eq(bad["ok"], false, "general cannot take soldier")
	h.eq(bad["reason"], "illegal-capture", "reason")
	h.eq(royal["board"][0]["type"], "general", "board unchanged")
	var royal_ok := _place("Ka" + "*".repeat(30))
	var took: Dictionary = Match.apply_move(royal_ok, {"kind": "capture", "from": 0, "to": 1})
	h.eq(took["record"]["fight"], "royal", "royal")

func _cannon(h) -> void:
	var state := _place("C*k" + "*".repeat(29), "R")
	var applied: Dictionary = Match.apply_move(state, {"kind": "cannon", "from": 0, "to": 2, "screen": 1})
	h.eq(applied["ok"], false, "empty screen rejected")
	var screened := _place("Cak" + "*".repeat(29), "R")
	var good: Dictionary = Match.apply_move(screened, {"kind": "cannon", "from": 0, "to": 2, "screen": 1})
	h.eq(good["ok"], true, "one screen")
	h.eq(good["record"]["fight"], "artillery", "artillery")
	var hidden_screen := _hidden("Cak" + "*".repeat(29), [1], "R")
	var over: Dictionary = Match.apply_move(hidden_screen, {"kind": "cannon", "from": 0, "to": 2, "screen": 1})
	h.eq(over["ok"], true, "hidden screen")
	var adjacent: Dictionary = Match.apply_move(_place("Ck" + "*".repeat(30)), {"kind": "cannon", "from": 0, "to": 1, "screen": 0})
	h.eq(adjacent["ok"], false, "adjacent cannon")
	h.eq(adjacent["reason"], "cannon-needs-one-screen", "screen reason")

func _illegal(h) -> void:
	var state := _place("K" + "*".repeat(31))
	var before := str(state["board"][0]["id"])
	var diagonal: Dictionary = Match.apply_move(state, {"kind": "slide", "from": 0, "to": 5})
	h.eq(diagonal["ok"], false, "diagonal")
	h.eq(diagonal["reason"], "not-adjacent", "not-adjacent")
	h.eq(state["board"][0]["id"], before, "unchanged")
	var empty: Dictionary = Match.apply_move(state, {"kind": "flip", "square": 3})
	h.eq(empty["reason"], "empty-square", "empty")
	var occupied: Dictionary = Match.apply_move(_place("KK" + "*".repeat(30)), {"kind": "slide", "from": 0, "to": 1})
	h.eq(occupied["reason"], "destination-occupied", "occupied")
	var face := _place("K" + "*".repeat(31))
	face["board"][0]["face_up"] = false
	var already := Match.apply_move(_place("K" + "*".repeat(31)), {"kind": "flip", "square": 0})
	h.eq(already["reason"], "already-face-up", "already")
	var not_yours: Dictionary = Match.apply_move(_place("k" + "*".repeat(31), "R"), {"kind": "slide", "from": 0, "to": 1})
	h.eq(not_yours["reason"], "not-your-piece", "not yours")
	var no_target: Dictionary = Match.apply_move(_place("K" + "*".repeat(31)), {"kind": "capture", "from": 0, "to": 1})
	h.eq(no_target["reason"], "no-target", "no target")

func _undo(h) -> void:
	var state := Match.new_match({"seed": 2, "mode": "pvp"})
	h.eq(Match.undo(state), null, "empty undo")
	var flip: Dictionary = Match.legal_moves(state)[0]
	var next: Dictionary = Match.apply_move(state, flip)
	var back = Match.undo(next["state"])
	h.eq(back["turn"], "", "turn cleared")
	h.eq(back["history"].size(), 0, "history cleared")
	h.eq(back["mode"], "pvp", "mode kept")
	h.eq(back["rng_seed"], 2, "seed kept")

func _resign(h) -> void:
	var state := Match.new_match({"seed": 3, "mode": "pvp"})
	var next := Match.resign(state, "red")
	h.eq(next["status"], "won", "resigned")
	h.eq(next["winner"], "black", "other wins")

func _wipe(h) -> void:
	var state := _place("Ss" + "*".repeat(30))
	var applied: Dictionary = Match.apply_move(state, {"kind": "capture", "from": 0, "to": 1})
	h.eq(Match.result(applied["state"]), {"kind": "win", "winner": "red"}, "16 captured")

func _stalemate(h) -> void:
	var boxed := _place("Shhhhk" + "*".repeat(26), "B")
	var slid: Dictionary = Match.apply_move(boxed, {"kind": "slide", "from": 5, "to": 6})
	h.eq(slid["ok"], true, "black steps aside")
	h.eq(Match.result(slid["state"]), {"kind": "win", "winner": "black"}, "no legal action")

func _quiet(h) -> void:
	var state := _place("K" + "*".repeat(30) + "k", "R")
	for i in 100:
		var from_sq := 0 if i % 2 == 0 else 31
		var to_sq := 1 if i % 2 == 0 else 30
		if state["board"][from_sq] == null:
			var swap := from_sq
			from_sq = to_sq
			to_sq = swap
		var applied: Dictionary = Match.apply_move(state, {"kind": "slide", "from": from_sq, "to": to_sq})
		h.eq(applied["ok"], true, "quiet %d" % i)
		state = applied["state"]
	h.eq(Match.result(state), {"kind": "draw", "reason": "quiet-ply-limit"}, "draw")

func _game_over_click(h) -> void:
	var state := _place("K" + "*".repeat(31))
	state["status"] = "draw"
	var applied: Dictionary = Match.apply_move(state, {"kind": "slide", "from": 0, "to": 1})
	h.eq(applied["reason"], "game-over", "game-over")
	h.eq(state["board"][0]["type"], "general", "still there")

func _summary(h) -> void:
	var wiped := _place("Ss" + "*".repeat(30))
	var applied: Dictionary = Match.apply_move(wiped, {"kind": "capture", "from": 0, "to": 1})
	var sum := Match.summary(applied["state"])
	h.eq(sum["kind"], "win", "summary win")
	h.eq(sum["winner"], "red", "summary winner")
	h.eq(sum["moves"], 1, "summary moves")
	h.eq(sum["captured_black"], 1, "summary black captured")
	h.eq(sum["captured_red"], 0, "summary red captured")
	h.eq(sum["reason"], "capture-out", "summary capture-out")
	var boxed := _place("Shhhhk" + "*".repeat(26), "B")
	var slid: Dictionary = Match.apply_move(boxed, {"kind": "slide", "from": 5, "to": 6})
	h.eq(Match.summary(slid["state"])["reason"], "no-moves", "summary no-moves")
	var quiet := _place("K" + "*".repeat(30) + "k", "R")
	for i in 100:
		var from_sq := 0 if i % 2 == 0 else 31
		var to_sq := 1 if i % 2 == 0 else 30
		if quiet["board"][from_sq] == null:
			var swap := from_sq
			from_sq = to_sq
			to_sq = swap
		quiet = Match.apply_move(quiet, {"kind": "slide", "from": from_sq, "to": to_sq})["state"]
	h.eq(Match.summary(quiet)["kind"], "draw", "summary draw")
	h.eq(Match.summary(quiet)["reason"], "quiet-ply-limit", "summary draw reason")
	var state := Match.new_match({"seed": 3, "mode": "pvp"})
	var resigned := Match.resign(state, "red")
	var rs := Match.summary(resigned)
	h.eq(rs["reason"], "resign", "summary resign")
	h.eq(rs["winner"], "black", "summary resign winner")
	h.eq(Match.summary(state)["kind"], "in-progress", "summary in progress")
	var played: Dictionary = Match.apply_move(state, Match.legal_moves(state)[0])["state"]
	played["status"] = "won"
	played["winner"] = "red"
	played["ended_by"] = "resign"
	h.eq(Match.undo(played).has("ended_by"), false, "undo clears ended_by")
