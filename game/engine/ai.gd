extends RefCounted

const Types = preload("res://engine/types.gd")
const Match = preload("res://engine/match.gd")

const MATERIAL := {
	"general": 30, "advisor": 10, "elephant": 8, "chariot": 12,
	"horse": 6, "cannon": 14, "soldier": 4,
}

static var clock: Callable = func() -> int: return Time.get_ticks_msec()
static var branches_started: int = 0

static func depth_for(state: Dictionary) -> int:
	match str(state.get("ai_difficulty", "")):
		"casual":
			return 1
		"challenging":
			return 3
		_:
			return 2

static func choose_ai_move(state: Dictionary, budget_ms: int = 500) -> Dictionary:
	var moves := _ordered(state)
	if moves.is_empty():
		push_error("no legal moves")
		return {}
	branches_started = 0
	var deadline := int(clock.call()) + maxi(1, budget_ms)
	var depth := depth_for(state)
	var best: Dictionary = moves[0]
	var best_score := -1000000000
	for move in moves:
		if int(clock.call()) > deadline:
			break
		branches_started += 1
		var applied: Dictionary = Match.apply_move(state, move)
		if not applied["ok"]:
			continue
		var score := -_search(applied["state"], depth - 1, -1000000000, 1000000000, deadline)
		if score > best_score:
			best_score = score
			best = move
	return best

static func _search(state: Dictionary, depth: int, alpha: int, beta: int, deadline: int) -> int:
	if state["status"] != "in_progress" or depth == 0 or int(clock.call()) > deadline:
		return _evaluate(state)
	var moves := _ordered(state)
	if moves.is_empty():
		return _evaluate(state)
	var best := -1000000000
	for move in moves:
		if int(clock.call()) > deadline:
			break
		var applied: Dictionary = Match.apply_move(state, move)
		if not applied["ok"]:
			continue
		var score := -_search(applied["state"], depth - 1, -beta, -alpha, deadline)
		if score > best:
			best = score
		if score > alpha:
			alpha = score
		if alpha >= beta:
			break
	return best

static func _evaluate(state: Dictionary) -> int:
	var side := str(state["turn"])
	if side == "":
		side = str(state.get("first_player_color", "red"))
	if side == "":
		side = "red"
	if state["status"] == "won":
		return 10000 if state["winner"] == side else -10000
	if state["status"] == "draw":
		return 0
	var score := 0
	for piece in state["board"]:
		if piece == null:
			continue
		var value := 2
		if piece["face_up"]:
			value = int(MATERIAL[piece["type"]]) + int(Types.RANKS[piece["type"]]) / 10
		score += value if piece["color"] == side else -value
	return score

static func _ordered(state: Dictionary) -> Array:
	var moves: Array = Match.legal_moves(state)
	moves.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _key(a) < _key(b))
	return moves

static func _key(move: Dictionary) -> String:
	match str(move["kind"]):
		"flip":
			return "f%02d" % int(move["square"])
		"slide":
			return "s%d-%d" % [int(move["from"]), int(move["to"])]
		"capture":
			return "c%d-%d" % [int(move["from"]), int(move["to"])]
		_:
			return "n%d-%d-%d" % [int(move["from"]), int(move["to"]), int(move.get("screen", 0))]
