extends RefCounted

const Types = preload("res://engine/types.gd")
const Rules = preload("res://engine/rules.gd")
const Board = preload("res://engine/board.gd")

static func new_match(options: Dictionary) -> Dictionary:
	var mode: String = options["mode"]
	if mode == "pvc" and str(options.get("ai_difficulty", "")) == "":
		push_error("ai_difficulty is required when mode is pvc")
	var seed := int(options["seed"])
	var pieces := Board.standard_pieces(seed)
	var board := Board.empty_board()
	for i in pieces.size():
		board[i] = pieces[i]
	return {
		"board": board,
		"turn": "",
		"first_player_color": "",
		"mode": mode,
		"ai_difficulty": options.get("ai_difficulty", "") if mode == "pvc" else "",
		"ai_color": "",
		"history": [],
		"quiet_plies": 0,
		"status": "in_progress",
		"winner": "",
		"rng_seed": seed,
	}

static func apply_move(state: Dictionary, move: Dictionary) -> Dictionary:
	var reason := _validate(state, move)
	if reason != "":
		return {"ok": false, "reason": reason}
	var next: Dictionary = state.duplicate(true)
	var record := _apply_effects(next, move)
	return {"ok": true, "state": next, "record": record}

static func undo(state: Dictionary) -> Variant:
	var history: Array = state["history"]
	if history.is_empty():
		return null
	var record: Dictionary = history[history.size() - 1]
	var restored := Board.decode(str(record["before"]))
	restored["mode"] = state["mode"]
	restored["ai_difficulty"] = state["ai_difficulty"]
	restored["rng_seed"] = state["rng_seed"]
	if history.size() == 1:
		restored["ai_color"] = ""
		restored["first_player_color"] = ""
	else:
		restored["ai_color"] = state["ai_color"]
		restored["first_player_color"] = state["first_player_color"]
	var kept: Array = history.slice(0, history.size() - 1)
	restored["history"] = kept
	restored["quiet_plies"] = _quiet_from(kept)
	restored["status"] = "in_progress"
	restored["winner"] = ""
	restored.erase("ended_by")
	return restored

static func resign(state: Dictionary, color: String) -> Dictionary:
	var next: Dictionary = state.duplicate(true)
	next["status"] = "won"
	next["winner"] = Types.opposite(color)
	next["ended_by"] = "resign"
	return next

static func summary(state: Dictionary) -> Dictionary:
	var res := result(state)
	var captured := {"red": 0, "black": 0}
	for record in state["history"]:
		if record["captured"] != null:
			captured[str(record["captured"]["color"])] += 1
	var reason := ""
	if res["kind"] == "draw":
		reason = "quiet-ply-limit"
	elif res["kind"] == "win":
		var loser := Types.opposite(str(res["winner"]))
		if str(state.get("ended_by", "")) == "resign":
			reason = "resign"
		else:
			reason = "capture-out"
			for piece in state["board"]:
				if piece != null and not piece["captured"] and piece["color"] == loser:
					reason = "no-moves"
					break
	return {
		"kind": res["kind"],
		"winner": str(state["winner"]),
		"moves": state["history"].size(),
		"captured_red": captured["red"],
		"captured_black": captured["black"],
		"reason": reason,
		"mode": str(state["mode"]),
		"difficulty": str(state["ai_difficulty"]),
	}

static func legal_moves(state: Dictionary) -> Array:
	return _generate(state)

static func is_legal(state: Dictionary, move: Dictionary) -> bool:
	return _validate(state, move) == ""

static func side_to_move(state: Dictionary) -> Variant:
	var turn := str(state["turn"])
	return null if turn == "" else turn

static func result(state: Dictionary) -> Dictionary:
	if state["status"] == "won" and str(state["winner"]) != "":
		return {"kind": "win", "winner": state["winner"]}
	if state["status"] == "draw":
		return {"kind": "draw", "reason": "quiet-ply-limit"}
	return {"kind": "in-progress"}

static func _piece_at(state: Dictionary, square: int) -> Variant:
	if square < 0 or square > 31:
		return null
	return state["board"][square]

static func _fight_for(attacker: Dictionary, defender: Dictionary, cannon: bool) -> String:
	if cannon:
		return "artillery"
	if attacker["type"] == "soldier" and defender["type"] == "general":
		return "giant-slayer"
	if attacker["type"] == "general":
		return "royal"
	return "melee"

static func _validate(state: Dictionary, move: Dictionary) -> String:
	if state["status"] != "in_progress":
		return "game-over"
	var kind := str(move["kind"])
	if kind == "flip":
		var target = _piece_at(state, int(move["square"]))
		if target == null:
			return "empty-square"
		if target["face_up"]:
			return "already-face-up"
		return ""
	var attacker = _piece_at(state, int(move["from"]))
	if attacker == null:
		return "empty-square"
	if not attacker["face_up"] or (str(state["turn"]) != "" and attacker["color"] != state["turn"]):
		return "not-your-piece"
	if str(state["turn"]) == "":
		return "not-your-piece"
	var target = _piece_at(state, int(move["to"]))
	if kind == "slide":
		if not Rules.is_adjacent(int(move["from"]), int(move["to"])):
			return "not-adjacent"
		if target != null:
			return "destination-occupied"
		return ""
	if kind == "capture":
		if not Rules.is_adjacent(int(move["from"]), int(move["to"])):
			return "not-adjacent"
		if target == null:
			return "no-target"
		if not target["face_up"] or target["color"] == attacker["color"]:
			return "illegal-capture"
		if not Rules.can_capture(attacker["type"], target["type"]):
			return "illegal-capture"
		return ""
	if Rules.is_adjacent(int(move["from"]), int(move["to"])):
		return "cannon-needs-one-screen"
	if attacker["type"] != "cannon":
		return "illegal-capture"
	var span = Rules.between(int(move["from"]), int(move["to"]))
	if span == null:
		return "no-target"
	var screens: Array = []
	for sq in span:
		if state["board"][sq] != null:
			screens.append(sq)
	if screens.size() != 1 or int(screens[0]) != int(move.get("screen", -1)):
		return "cannon-needs-one-screen"
	if target == null or not target["face_up"] or target["color"] == attacker["color"]:
		return "no-target"
	return ""

static func _finish(state: Dictionary) -> void:
	var on_board := {"red": 0, "black": 0}
	for piece in state["board"]:
		if piece != null and not piece["captured"]:
			on_board[piece["color"]] += 1
	if on_board["red"] == 0:
		state["status"] = "won"
		state["winner"] = "black"
		return
	if on_board["black"] == 0:
		state["status"] = "won"
		state["winner"] = "red"
		return
	if int(state["quiet_plies"]) >= 100:
		state["status"] = "draw"
		state["winner"] = ""
		return
	if str(state["turn"]) != "" and _generate(state).is_empty():
		state["status"] = "won"
		state["winner"] = Types.opposite(state["turn"])

static func _apply_effects(state: Dictionary, move: Dictionary) -> Dictionary:
	var before := Board.encode(state)
	var captured = null
	var fight := ""
	var kind := str(move["kind"])
	if kind == "flip":
		var piece: Dictionary = state["board"][int(move["square"])]
		piece["face_up"] = true
		if str(state["turn"]) == "":
			state["first_player_color"] = piece["color"]
			state["turn"] = piece["color"]
			if state["mode"] == "pvc":
				state["ai_color"] = Types.opposite(piece["color"])
		state["quiet_plies"] = 0
	else:
		var attacker: Dictionary = state["board"][int(move["from"])]
		if kind == "slide":
			state["board"][int(move["to"])] = attacker
			state["board"][int(move["from"])] = null
			state["quiet_plies"] = int(state["quiet_plies"]) + 1
		else:
			var defender: Dictionary = state["board"][int(move["to"])]
			defender["captured"] = true
			captured = defender.duplicate(true)
			fight = _fight_for(attacker, defender, kind == "cannon")
			state["board"][int(move["to"])] = attacker
			state["board"][int(move["from"])] = null
			state["quiet_plies"] = 0
	if str(state["turn"]) != "":
		state["turn"] = Types.opposite(state["turn"])
	var record := {"move": move.duplicate(true), "captured": captured, "fight": fight, "before": before}
	state["history"].append(record)
	_finish(state)
	return record

static func _generate(state: Dictionary) -> Array:
	if state["status"] != "in_progress":
		return []
	var moves: Array = []
	for i in 32:
		var piece = state["board"][i]
		if piece != null and not piece["face_up"]:
			moves.append({"kind": "flip", "square": i})
	if str(state["turn"]) == "":
		return moves
	for from_sq in 32:
		var piece = state["board"][from_sq]
		if piece == null or not piece["face_up"] or piece["color"] != state["turn"]:
			continue
		for to_sq in _neighbors(from_sq):
			var target = state["board"][to_sq]
			if target == null:
				moves.append({"kind": "slide", "from": from_sq, "to": to_sq})
			elif target["face_up"] and target["color"] != piece["color"] and Rules.can_capture(piece["type"], target["type"]):
				moves.append({"kind": "capture", "from": from_sq, "to": to_sq})
		if piece["type"] == "cannon":
			for to_sq in _ray_targets(state, from_sq):
				var span: Array = Rules.between(from_sq, to_sq)
				var screen := -1
				for sq in span:
					if state["board"][sq] != null:
						screen = sq
						break
				moves.append({"kind": "cannon", "from": from_sq, "to": to_sq, "screen": screen})
	return moves

static func _neighbors(square: int) -> Array[int]:
	var out: Array[int] = []
	var r := int(square / 4)
	var c := square % 4
	if r > 0:
		out.append(square - 4)
	if r < 7:
		out.append(square + 4)
	if c > 0:
		out.append(square - 1)
	if c < 3:
		out.append(square + 1)
	return out

static func _ray_targets(state: Dictionary, from_sq: int) -> Array[int]:
	var targets: Array[int] = []
	var r := int(from_sq / 4)
	var c := from_sq % 4
	for dir in [[1, 0], [-1, 0], [0, 1], [0, -1]]:
		var rr := r + int(dir[0])
		var cc := c + int(dir[1])
		var seen := 0
		while rr >= 0 and rr < 8 and cc >= 0 and cc < 4:
			var sq := rr * 4 + cc
			var occ = state["board"][sq]
			if seen == 0:
				if occ != null:
					seen = 1
			else:
				if occ != null:
					if occ["face_up"] and occ["color"] != state["turn"]:
						targets.append(sq)
					break
			rr += int(dir[0])
			cc += int(dir[1])
	return targets

static func _quiet_from(history: Array) -> int:
	var n := 0
	for record in history:
		if record["move"]["kind"] == "slide":
			n += 1
		else:
			n = 0
	return n
