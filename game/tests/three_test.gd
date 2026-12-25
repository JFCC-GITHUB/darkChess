extends RefCounted

## 三方混戰: three colors on 6 x 8, the rules that differ from the two-sided game, and its computer.

const Types = preload("res://engine/types.gd")
const Board = preload("res://engine/board.gd")
const Match = preload("res://engine/match.gd")
const Rules = preload("res://engine/rules.gd")
const Ai = preload("res://engine/ai.gd")
const AiThree = preload("res://engine/ai_three.gd")
const AiPool = preload("res://engine/ai_pool.gd")
const AiLevels = preload("res://engine/ai_levels.gd")
const Harness = preload("res://tests/harness.gd")

func run() -> Dictionary:
	var h = Harness.new()
	_deal(h)
	_geometry(h)
	_turns(h)
	_ends(h)
	_resign(h)
	_random_games(h)
	_ai(h)
	_ai_games(h)
	return h.report()

func _pos(spots: Dictionary, turn: String = "R", down: Array = [], rules: String = "standard") -> Dictionary:
	var body := ""
	var mask := ""
	for i in 48:
		body += spots.get(i, "*")
		mask += "1" if down.has(i) else "0"
	var state := Board.decode("%s %s %s" % [body, mask, turn])
	state["rules"] = rules
	# Everything not on the board has been eaten, so the unseen pool is the face-down pieces.
	var left := AiPool.full_set(Types.COLORS)
	for piece in state["board"]:
		if piece != null:
			left["%s_%s" % [piece["color"], piece["type"]]] -= 1
	state["captured_pieces"] = []
	for key in left:
		for i in int(left[key]):
			state["captured_pieces"].append({"color": key.get_slice("_", 0), "type": key.get_slice("_", 1)})
	return state

func _deal(h) -> void:
	for mode in ["pvp", "pvc"]:
		var state := Match.new_match({"seed": 3, "mode": mode, "ai_difficulty": "casual", "three": true})
		var per := {}
		for piece in state["board"]:
			per[piece["color"]] = per.get(piece["color"], 0) + 1
		h.eq(per, {"red": 16, "black": 16, "green": 16}, "sixteen each " + mode)
		h.eq(Match.legal_moves(state).size(), 48, "48 flips")
		h.eq(Board.encode(Board.decode(Board.encode(state))), Board.encode(state), "notation round trip")
		var flipped: Dictionary = Match.apply_move(state, {"kind": "flip", "square": 47})["state"]
		var first: String = flipped["first_player_color"]
		h.eq(first, state["board"][47]["color"], "the first flip gives the color")
		h.eq(flipped["turn"], Types.COLORS[(Types.COLORS.find(first) + 1) % 3], "then the next color")
		h.eq(Match.is_ai_turn(flipped), mode == "pvc", "both others are computers in pvc")
	h.eq(Match.new_match({"seed": 3, "mode": "pvp"})["board"].size(), 32, "the two-sided board is unchanged")

func _geometry(h) -> void:
	h.ok(Rules.is_adjacent(0, 6, 6) and not Rules.is_adjacent(5, 6, 6), "six to a row")
	# Red cannon on 0: over 1 to 5 in its row, over 6 to 42 down its column.
	var state := _pos({0: "C", 1: "s", 5: "7", 6: "1", 42: "k"})
	h.eq(Match.legal_moves(state).filter(func(m: Dictionary) -> bool: return m["kind"] == "cannon"),
		[{"kind": "cannon", "from": 0, "to": 42, "screen": 6}, {"kind": "cannon", "from": 0, "to": 5, "screen": 1}], "cannon lines on 6 x 8")

func _turns(h) -> void:
	var state := _pos({0: "K", 20: "k", 40: "7"})
	var seen: Array = []
	for m in [[0, 1], [20, 21], [40, 41], [1, 0]]:
		seen.append(state["turn"])
		state = Match.apply_move(state, {"kind": "slide", "from": m[0], "to": m[1]})["state"]
	h.eq(seen, ["red", "black", "green", "red"], "turn order")
	# Any side eats any other, green included.
	state = Match.apply_move(_pos({0: "6", 1: "a", 6: "A", 40: "K"}, "G"), {"kind": "capture", "from": 0, "to": 1})
	h.ok(state["ok"], "green eats black")
	# Black has just lost its last piece, so after green comes red, and after red green.
	h.eq(state["state"]["turn"], "red", "red after green")
	state = Match.apply_move(state["state"], {"kind": "slide", "from": 40, "to": 41})["state"]
	h.eq(state["turn"], "green", "a side without pieces is passed over")
	# Black's only piece is walled in while three sides live: it is passed over, not beaten.
	var walled := {0: "s", 1: "A", 6: "A", 20: "K", 40: "7"}
	state = Match.apply_move(_pos(walled), {"kind": "slide", "from": 20, "to": 21})["state"]
	h.eq([state["turn"], state["status"]], ["green", "in_progress"], "a stuck side waits")

func _ends(h) -> void:
	var state: Dictionary = Match.apply_move(_pos({0: "K", 1: "a", 40: "7"}), {"kind": "capture", "from": 0, "to": 1})["state"]
	h.eq([state["status"], state["turn"]], ["in_progress", "green"], "two left play on")
	state = Match.apply_move(_pos({0: "K", 1: "6"}), {"kind": "capture", "from": 0, "to": 1})["state"]
	h.eq([Match.result(state), Match.summary(state)["reason"]], [{"kind": "win", "winner": "red"}, "last-standing"], "last one standing wins")
	state = Match.apply_move(_pos({0: "s", 1: "A", 6: "A", 20: "K"}), {"kind": "slide", "from": 20, "to": 21})["state"]
	h.eq([state["winner"], Match.summary(state)["reason"]], ["red", "no-moves"], "stuck with two left loses")
	state = _pos({0: "K", 20: "k", 40: "7"})
	state["quiet_plies"] = 148
	state = Match.apply_move(state, {"kind": "slide", "from": 0, "to": 1})["state"]
	h.eq(state["status"], "in_progress", "149 quiet plies")
	h.eq(Match.apply_move(state, {"kind": "slide", "from": 20, "to": 21})["state"]["status"], "draw", "150 quiet plies draw")

func _resign(h) -> void:
	var start := _pos({0: "K", 20: "k", 40: "7"})
	var state := Match.resign(start, "red")
	h.eq([state["status"], state["turn"], state["out"]], ["in_progress", "black", ["red"]], "the others play on")
	h.eq(state["board"][0]["type"], "general", "the pieces stay")
	h.eq(Match.resign(state, "red"), state, "only once")
	var over := Match.resign(state, "green")
	h.eq([over["winner"], Match.summary(over)["reason"]], ["black", "resign"], "the last one left wins")
	var moved: Dictionary = Match.apply_move(start, {"kind": "slide", "from": 0, "to": 1})["state"]
	var back: Dictionary = Match.undo(Match.resign(moved, "red"))
	h.eq([back["out"], back["turn"], Board.encode(back)], [[], "red", Board.encode(start)], "undo takes a resignation back")

## Random games under all three rules: the state stays sound and every step can be taken back.
func _random_games(h) -> void:
	var bad: Array = []
	var ended := 0
	for rules in Types.RULES:
		for seed in 6:
			var state := Match.new_match({"seed": seed, "mode": "pvp", "rules": rules, "three": true})
			var rng := RandomNumberGenerator.new()
			rng.seed = seed
			for ply in 600:
				if state["status"] != "in_progress":
					ended += 1
					break
				var moves := Match.legal_moves(state)
				var eager := moves.filter(func(m: Dictionary) -> bool: return m["kind"] not in ["slide", "stop"])
				if not eager.is_empty():
					moves = eager
				var next: Dictionary = Match.apply_move(state, moves[rng.randi_range(0, moves.size() - 1)])["state"]
				var back: Dictionary = Match.undo(next)
				if Board.encode(back) != Board.encode(state) or back["chain"] != state["chain"] or back["quiet_plies"] != state["quiet_plies"]:
					bad.append([rules, seed, ply])
				var taken: int = next["history"].filter(func(r: Dictionary) -> bool: return r["captured"] != null).size()
				if next["board"].filter(func(p: Variant) -> bool: return p != null).size() + taken != 48:
					bad.append([rules, seed, ply, "count"])
				if next["status"] == "in_progress" and not Match.alive_sides(next).has(next["turn"]):
					bad.append([rules, seed, ply, "turn"])
				state = next
	h.eq(bad.slice(0, 3), [], "random games stay sound")
	h.ok(ended >= 12, "random games end (%d of 18)" % ended)

func _ai(h) -> void:
	for level in ["casual", "standard", "challenging", "master"]:
		var free := _pos({0: "R", 1: "h", 30: "k", 47: "7"})
		free["ai_difficulty"] = level
		h.eq(Ai.choose_ai_move(free, 1000), {"kind": "capture", "from": 0, "to": 1}, "takes a free piece " + level)
		# The horse on 1 is bait: green's advisor on 7 takes back.
		var bait := _pos({0: "R", 1: "h", 7: "6", 27: "S", 41: "k", 47: "7"})
		bait["ai_difficulty"] = level
		if level != "casual": # looks one side ahead only
			h.ok(Ai.choose_ai_move(bait, 1000) != {"kind": "capture", "from": 0, "to": 1}, "sees the third side take back " + level)
	var chain := _pos({6: "K", 0: "a", 7: "a", 8: "h", 9: "h", 47: "7", 45: "c"}, "R", [], "chain")
	chain["ai_difficulty"] = "standard"
	h.eq(Ai.choose_ai_move(chain, 1000), {"kind": "capture", "from": 6, "to": 7}, "takes the longer route")
	var trap := _pos({0: "K", 1: "1", 30: "k", 40: "6"}, "R", [1], "dark")
	trap["ai_difficulty"] = "standard"
	h.ok(Ai.choose_ai_move(trap, 1000)["kind"] != "strike", "does not strike into a certain loss")
	# The search must hand its board back as it found it.
	var s := AiThree.new()
	s.setup(AiPool.public_view(Match.new_match({"seed": 1, "mode": "pvp", "three": true})))
	var view := _pos({0: "K", 1: "6", 2: "a", 8: "C", 9: "s", 10: "3", 30: "1", 31: "h"}, "R", [30, 31], "dark")
	s = AiThree.new()
	s.setup(AiPool.public_view(view))
	s.clock = func() -> int: return 0
	var before := str([s.cells, s.count, s.pool, s.hidden])
	s.pick(Match.legal_moves(view), 3, 0.0)
	h.eq(str([s.cells, s.count, s.pool, s.hidden]), before, "search restores the board")

## Whole games between computers, on a counting clock: every move legal, no peeking.
func _ai_games(h) -> void:
	var saved := Ai.clock
	var ticks := [0]
	Ai.clock = func() -> int:
		ticks[0] += 1
		return ticks[0]
	for rules in Types.RULES:
		var state := Match.new_match({"seed": 11, "mode": "pvc", "ai_difficulty": "casual", "rules": rules, "three": true})
		var bad: Array = []
		for ply in 200:
			if state["status"] != "in_progress":
				break
			var move := Ai.choose_ai_move(state, 60)
			if ply == 30:
				var other: Dictionary = state.duplicate(true)
				var down: Array = range(48).filter(func(i: int) -> bool: return other["board"][i] != null and not other["board"][i]["face_up"])
				var swap = other["board"][down[0]]
				other["board"][down[0]] = other["board"][down[-1]]
				other["board"][down[-1]] = swap
				h.eq(Ai.choose_ai_move(other, 60), move, "no peeking " + rules)
			var out: Dictionary = Match.apply_move(state, move)
			if not out["ok"]:
				bad.append([ply, move, out["reason"]])
				break
			state = out["state"]
		h.eq(bad, [], "computer plays legal moves " + rules)
		h.ok(state["history"].size() > 60, "a real game " + rules)
	Ai.clock = saved
