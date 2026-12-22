extends RefCounted

## 明棋連吃 ("chain") and 暗棋連吃 ("dark"): the rules, and the computer opponent playing them.

const Board = preload("res://engine/board.gd")
const Match = preload("res://engine/match.gd")
const Ai = preload("res://engine/ai.gd")
const AiLevels = preload("res://engine/ai_levels.gd")
const AiPool = preload("res://engine/ai_pool.gd")
const Harness = preload("res://tests/harness.gd")

func run() -> Dictionary:
	var h = Harness.new()
	_standard(h)
	_open_chain(h)
	_cannon_chain(h)
	_strike(h)
	_undo(h)
	_ai_route(h)
	_ai_risk(h)
	_ai_agrees_with_rules(h)
	return h.report()

## A position with `body` from square 0 (the rest empty); the squares in `down` are face down.
func _pos(body: String, rules: String, down: Array = [], turn: String = "R") -> Dictionary:
	var mask := ""
	for i in 32:
		mask += "1" if down.has(i) else "0"
	var state := Board.decode("%s %s %s" % [body + "*".repeat(32 - body.length()), mask, turn])
	state["rules"] = rules
	# Everything not on the board has been eaten, so the unseen pool is the face-down pieces.
	var gone := AiPool.full_set()
	for piece in state["board"]:
		if piece != null:
			gone["%s_%s" % [piece["color"], piece["type"]]] -= 1
	state["captured_pieces"] = []
	for key in gone:
		for i in int(gone[key]):
			state["captured_pieces"].append({"color": key.get_slice("_", 0), "type": key.get_slice("_", 1)})
	return state

func _eat(from_sq: int, to_sq: int) -> Dictionary:
	return {"kind": "capture", "from": from_sq, "to": to_sq}

func _strike_at(from_sq: int, to_sq: int) -> Dictionary:
	return {"kind": "strike", "from": from_sq, "to": to_sq}

func _standard(h) -> void:
	var out: Dictionary = Match.apply_move(_pos("Kaa", "standard"), _eat(0, 1))
	h.eq([out["state"]["chain"], out["state"]["turn"]], [-1, "black"], "standard: one capture ends the turn")
	h.eq(Match.apply_move(_pos("Ks", "standard", [1]), _strike_at(0, 1))["reason"], "illegal-capture", "standard: no strike")
	h.eq(Match.apply_move(_pos("Ks", "chain", [1]), _strike_at(0, 1))["reason"], "illegal-capture", "chain: no strike")
	h.eq(Match.apply_move(_pos("Kaa", "chain"), {"kind": "stop"})["reason"], "no-chain", "nothing to stop")

func _open_chain(h) -> void:
	# Red general on 0; black advisors on 1 and 2, black cannon far away keeps the game going.
	var first: Dictionary = Match.apply_move(_pos("Kaa" + "*".repeat(8) + "c", "chain"), _eat(0, 1))
	var s: Dictionary = first["state"]
	h.eq([s["chain"], s["turn"]], [1, "red"], "chain stays with the eater")
	h.eq(Match.legal_moves(s), [_eat(1, 2), {"kind": "stop"}], "only further captures, or stop")
	h.eq(Match.apply_move(s, {"kind": "slide", "from": 1, "to": 5})["reason"], "chain-active", "no step after eating")
	h.eq(Match.chain_count(s), 1, "one eaten")
	var second: Dictionary = Match.apply_move(s, _eat(1, 2))
	h.eq(Match.chain_count(second["state"]), 2, "two eaten")
	h.eq([second["state"]["chain"], second["state"]["turn"]], [-1, "black"], "ends by itself with nothing left")
	h.eq(Match.summary(second["state"])["moves"], 1, "a chain is one move")
	var stopped: Dictionary = Match.apply_move(s, {"kind": "stop"})["state"]
	h.eq([stopped["chain"], stopped["turn"], stopped["quiet_plies"]], [-1, "black", 0], "stop passes the turn")
	h.eq(stopped["board"][1]["type"], "general", "stop moves nothing")
	h.eq(Match.chain_count(stopped), 0, "stop eats nothing")

func _cannon_chain(h) -> void:
	# Cannon on 0 jumps the screen on 1 to 2, then needs a screen again: 3 is adjacent, 10 is over 6.
	var s := _pos("Chaa**h***h", "chain")
	s = Match.apply_move(s, {"kind": "cannon", "from": 0, "to": 2, "screen": 1})["state"]
	h.eq(s["chain"], 2, "cannon chains")
	h.eq(Match.legal_moves(s), [{"kind": "cannon", "from": 2, "to": 10, "screen": 6}, {"kind": "stop"}],
		"cannon still needs one screen: not the neighbour on 3")

func _strike(h) -> void:
	var take: Dictionary = Match.apply_move(_pos("Kaa", "dark", [1]), _strike_at(0, 1))
	h.eq([take["state"]["chain"], take["state"]["turn"]], [1, "red"], "strike that wins chains on")
	h.eq(take["record"]["captured"]["type"], "advisor", "strike captures")
	h.eq(Match.chain_count(take["state"]), 1, "strike counts")
	var lost: Dictionary = Match.apply_move(_pos("Ks" + "*".repeat(8) + "H", "dark", [1]), _strike_at(0, 1))
	var s: Dictionary = lost["state"]
	h.eq([s["board"][0], s["board"][1]["type"], s["board"][1]["face_up"]], [null, "soldier", true], "strike that fails: attacker out, enemy stays face up")
	h.eq([lost["record"]["captured"]["color"], lost["record"]["fight"]], ["red", "giant-slayer"], "the soldier takes the general")
	h.eq([s["chain"], s["turn"], Match.chain_count(s)], [-1, "black", 0], "a failed strike ends the turn")
	var own: Dictionary = Match.apply_move(_pos("KHaa", "dark", [1]), _strike_at(0, 1))
	s = own["state"]
	h.eq([s["board"][0]["type"], s["board"][1]["face_up"], own["record"]["captured"]], ["general", true, null], "own piece is only revealed")
	h.eq([s["chain"], s["turn"], s["quiet_plies"]], [-1, "black", 0], "revealing own ends the turn")
	# Mixed: an open capture, then a strike, by the same piece.
	s = Match.apply_move(_pos("Kaas", "dark", [2]), _eat(0, 1))["state"]
	h.ok(Match.legal_moves(s).has(_strike_at(1, 2)), "open capture then strike")
	h.eq(Match.apply_move(s, {"kind": "flip", "square": 2})["reason"], "chain-active", "no flip mid-chain")
	h.eq(Match.apply_move(_pos("Cs", "dark", [1]), _strike_at(0, 1))["reason"], "illegal-capture", "a cannon never strikes a neighbour")
	var last: Dictionary = Match.apply_move(_pos("Ks", "dark", [1]), _strike_at(0, 1))["state"]
	h.eq(Match.result(last), {"kind": "win", "winner": "black"}, "losing the last piece loses")

func _undo(h) -> void:
	var start := _pos("Kaaa", "dark")
	var one: Dictionary = Match.apply_move(start, _eat(0, 1))["state"]
	var two: Dictionary = Match.apply_move(one, _eat(1, 2))["state"]
	var back: Dictionary = Match.undo(two)
	h.eq([back["chain"], back["rules"], back["turn"], Board.encode(back)], [1, "dark", "red", Board.encode(one)], "undo one step of a chain")
	var lost: Dictionary = Match.apply_move(_pos("Ks*H", "dark", [1]), _strike_at(0, 1))["state"]
	h.eq(Board.encode(Match.undo(lost)), Board.encode(_pos("Ks*H", "dark", [1])), "undo a failed strike")

func _ai_route(h) -> void:
	# Both first captures take an advisor; only going through 1 also takes the two pieces behind it.
	for level in ["beginner", "standard", "master"]:
		var s := _pos("aKa*" + "h***" + "h***" + "*".repeat(16) + "***c", "chain")
		s["mode"] = "pvc"
		s["ai_difficulty"] = level
		s["ai_color"] = "red"
		var eaten := 0
		for step in 8:
			if s["turn"] != "red" or s["status"] != "in_progress":
				break
			var move := Ai.choose_ai_move(s, 2000)
			var out: Dictionary = Match.apply_move(s, move)
			h.ok(out["ok"], "ai chain step legal " + level)
			s = out["state"]
			if out["record"]["captured"] != null:
				eaten += 1
		h.eq(eaten, 3, "ai takes the longest route " + level)

func _ai_risk(h) -> void:
	# The only face-down piece is black's soldier: striking it would lose the general.
	var bad := _pos("Ks" + "*".repeat(29) + "h", "dark", [1])
	bad["ai_difficulty"] = "standard"
	h.ok(Ai.choose_ai_move(bad, 2000)["kind"] != "strike", "ai does not strike into a certain loss")
	# The only face-down piece is black's advisor, which the general beats.
	var good := _pos("Ka" + "*".repeat(29) + "h", "dark", [1])
	good["ai_difficulty"] = "standard"
	h.eq(Ai.choose_ai_move(good, 2000), _strike_at(0, 1), "ai strikes a certain capture")

## Random games: at every position the search generates the same moves as the rules, playing a
## move leaves both on the same board, side and chain, and taking it back restores the search.
func _ai_agrees_with_rules(h) -> void:
	var bad: Array[String] = []
	var strikes := 0
	var chains := 0
	for rules in ["chain", "dark"]:
		for seed in 30:
			var state := Match.new_match({"seed": seed, "mode": "pvp", "rules": rules})
			var pick := seed * 7919 + 13
			for ply in 120:
				if state["status"] != "in_progress":
					break
				var moves := Match.legal_moves(state)
				pick = (pick * 1103515245 + 12345) & 0x7FFFFFFF
				# Prefer captures and strikes so that chains actually happen.
				var eager := moves.filter(func(m: Dictionary) -> bool: return m["kind"] != "flip" and m["kind"] != "slide")
				var pool: Array = eager if not eager.is_empty() and (pick >> 4) % 4 != 0 else moves
				var move: Dictionary = pool[(pick >> 8) % pool.size()]
				var out: Dictionary = Match.apply_move(state, move)
				if str(state["turn"]) != "":
					_compare(state, move, out["state"], "%s %d/%d" % [rules, seed, ply], bad)
				strikes += 1 if move["kind"] == "strike" else 0
				chains += 1 if state["chain"] >= 0 else 0
				state = out["state"]
	h.eq(bad.slice(0, 5), [], "search agrees with the rules")
	h.ok(strikes > 50 and chains > 100, "games exercised strikes %d and chains %d" % [strikes, chains])

func _search(state: Dictionary) -> Ai.Search:
	var search := Ai.Search.new()
	search.setup(AiPool.public_view(state), AiLevels.params("master"))
	return search

func _compare(state: Dictionary, move: Dictionary, next: Dictionary, label: String, bad: Array[String]) -> void:
	var search := _search(state)
	var mine: Array[String] = []
	var code := -1
	for m in search.gen(-1):
		mine.append(str(Ai._to_dict(m)))
		if str(Ai._to_dict(m)) == str(move):
			code = m
	var theirs: Array[String] = []
	for m in Match.legal_moves(state):
		theirs.append(str(m))
	mine.sort()
	theirs.sort()
	if mine != theirs or code < 0:
		bad.append("%s moves %s / %s" % [label, mine, theirs])
		return
	var before := _snapshot(search)
	var f := (code >> 2) & 31
	var t := (code >> 7) & 31
	var side: int = search.turn
	var c: int = search.chain
	var q: int = search.quiet
	var hsh: int = search.hash
	var cell: int = search.cells[t]
	var attacker: int = search.cells[f]
	var reveal := (code & 3) == 0
	var ki := -1
	if reveal:
		var piece: Dictionary = state["board"][t]
		ki = AiPool.keys().find("%s_%s" % [piece["color"], piece["type"]])
		search.do_reveal(f, t, ki)
	else:
		search.do_move(code)
	var want := _search(next)
	# A finished game has no chain or legal moves to compare, only the board.
	if search.cells != want.cells or search.up != want.up or search.poolc != want.poolc:
		bad.append("%s board after %s" % [label, move])
	elif next["status"] == "in_progress" and (search.turn != want.turn or search.chain != want.chain or search.hash != want.hash):
		bad.append("%s turn/chain/hash after %s" % [label, move])
	if reveal:
		search.undo_reveal(f, t, ki, attacker, side, c, q, hsh)
	else:
		search.undo_move(code, cell, side, c, q, hsh)
	if _snapshot(search) != before:
		bad.append("%s undo of %s" % [label, move])

func _snapshot(search: Ai.Search) -> String:
	return str([search.cells, search.up, search.poolc, search.pool_color, search.pool_total,
		search.turn, search.chain, search.quiet, search.hash])
