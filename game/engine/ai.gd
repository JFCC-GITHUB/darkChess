extends RefCounted

## Computer opponent: expectiminimax over public information only. A flip is a chance node
## weighted by the unseen pool (see ai_pool.gd); other nodes use negamax alpha-beta with
## move ordering and a transposition table, deepened iteratively inside a time budget.

const Types = preload("res://engine/types.gd")
const Match = preload("res://engine/match.gd")
const AiPool = preload("res://engine/ai_pool.gd")
const AiEval = preload("res://engine/ai_eval.gd")
const AiLevels = preload("res://engine/ai_levels.gd")

const BOUND := 10000.0
const HUGE := 1.0e9
const EVAL_CLAMP := 9000.0
const MIN_PROB := 0.02
const NEAR_BEST := 10.0
const NEAR_COUNT := 3
## Piece value by rank, used for ordering only.
const VAL: Array[int] = [0, 4, 14, 6, 12, 8, 10, 30]
const SIDES: Array[String] = ["red", "black"]

static var clock: Callable = func() -> int: return Time.get_ticks_msec()
## Root moves started by the last choose_ai_move, and nodes searched.
static var branches_started: int = 0
static var nodes_searched: int = 0

static func depth_for(state: Dictionary) -> int:
	return int(AiLevels.params(str(state.get("ai_difficulty", "")))["depth"])

static func choose_ai_move(state: Dictionary, budget_ms: int = 0) -> Dictionary:
	branches_started = 0
	nodes_searched = 0
	var view := AiPool.public_view(state)
	var legal := Match.legal_moves(view)
	if legal.is_empty():
		push_error("no legal moves")
		return {}
	if str(state["turn"]) == "" or legal.size() == 1:
		return legal[0]
	var params := AiLevels.params(str(state.get("ai_difficulty", "")))
	var budget := budget_ms if budget_ms > 0 else int(params["budget_ms"])
	var s := _build(view, params)
	s.clock = clock
	s.deadline = int(clock.call()) + maxi(1, budget - 5)  # margin for the last node batch
	var best := -1
	var scores := {}
	var order := s.gen(-1)
	for d in range(1, int(params["depth"]) + 1):
		var r: Dictionary = s.root(order, d, float(params["random"]) > 0.0)
		if s.aborted:
			# The previous best move is searched first, so the best of the moves finished so far is sound.
			if r["best"] >= 0:
				best = r["best"]
				scores = r["scores"]
			break
		best = r["best"]
		scores = r["scores"]
		if float(r["value"]) >= BOUND - 100.0 or float(r["value"]) <= -BOUND + 100.0:
			break
		order = s.gen(best)
	branches_started = s.branches
	nodes_searched = s.nodes
	if best < 0:
		return legal[0]
	if float(params["random"]) > 0.0 and scores.size() > 1:
		best = _beginner_pick(state, scores, best, float(params["random"]))
	return _to_dict(best)

## Fixed-depth search for tests and tuning: {move, score, nodes}. Ignores time.
static func analyze(state: Dictionary, depth: int, ordered: bool = true, cutoffs: bool = true,
		use_tt: bool = true, level: String = "") -> Dictionary:
	var view := AiPool.public_view(state)
	var params := AiLevels.params(level if level != "" else str(state.get("ai_difficulty", "")))
	var s := _build(view, params)
	s.clock = clock
	s.deadline = 1 << 60
	s.ordered = ordered
	s.cutoffs = cutoffs
	s.use_tt = use_tt
	var r: Dictionary = s.root(s.gen(-1), depth, false)
	return {"move": _to_dict(int(r["best"])), "score": float(r["value"]), "nodes": s.nodes}

static func _beginner_pick(state: Dictionary, scores: Dictionary, best: int, chance: float) -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([int(state.get("rng_seed", 0)), (state["history"] as Array).size()])
	var top: float = scores[best]
	var ranked: Array = []
	for m in scores:
		if float(scores[m]) >= top - NEAR_BEST:
			ranked.append([-float(scores[m]), m])
	ranked.sort()
	if ranked.size() > NEAR_COUNT:
		ranked.resize(NEAR_COUNT)
	var roll := rng.randf()
	var pick := rng.randi_range(0, ranked.size() - 1)
	return int(ranked[pick][1]) if roll < chance else best

static func _to_dict(m: int) -> Dictionary:
	var f := (m >> 2) & 31
	var t := (m >> 7) & 31
	match m & 3:
		0:
			return {"kind": "flip", "square": f}
		1:
			return {"kind": "slide", "from": f, "to": t}
		2:
			return {"kind": "capture", "from": f, "to": t}
		_:
			return {"kind": "cannon", "from": f, "to": t, "screen": ((m >> 12) & 63) - 1}

static func _build(view: Dictionary, params: Dictionary) -> Search:
	var s := Search.new()
	s.setup(view, params)
	return s

## Move codes: kind (0 flip, 1 slide, 2 capture, 3 cannon) | from << 2 | to << 7 | (screen + 1) << 12.
## Cells: -1 empty, 0 face-down, otherwise color * 8 + rank (red 0, black 1).
class Search extends RefCounted:
	const AiPool = preload("res://engine/ai_pool.gd")
	const AiEval = preload("res://engine/ai_eval.gd")
	const Types = preload("res://engine/types.gd")

	var clock: Callable
	var deadline := 0
	var aborted := false
	var nodes := 0
	var branches := 0
	var ordered := true
	var cutoffs := true
	var use_tt := true
	var chance_limit := 5
	var features := {}
	var cells: Array = []
	var board: Array = []
	var face: Array = []
	var view := {}
	var pool := {}
	var poolc: Array = []
	var pool_color: Array = [0, 0]
	var pool_total := 0
	var up: Array = [0, 0]
	var turn := 0
	var quiet := 0
	var hash := 0
	var tt := {}
	var nb: Array
	var rays: Array
	var can: Array
	var z: Array
	var zp: Array
	var zt := 0
	var names: Array[String] = []

	func setup(v: Dictionary, params: Dictionary) -> void:
		var t := AiPool.tables()
		nb = t["nb"]
		rays = t["rays"]
		can = t["can"]
		z = t["z"]
		zp = t["zp"]
		zt = t["zt"]
		chance_limit = int(params["chance_limit"])
		features = params["features"]
		names = AiPool.keys()
		face.resize(16)
		for ki in 14:
			var color := ki / 7
			var rank := 7 - ki % 7
			var type: String = Types.PIECE_TYPES[ki % 7]
			face[color * 8 + rank] = {
				"id": "%s-%s" % ["R" if color == 0 else "B", Types.LETTERS[type]],
				"color": SIDES_[color], "type": type, "face_up": true, "captured": false,
			}
		pool = AiPool.unseen(v)
		poolc.resize(14)
		for ki in 14:
			poolc[ki] = int(pool[names[ki]])
			pool_color[ki / 7] += poolc[ki]
			pool_total += poolc[ki]
		var hidden := {"id": "?", "color": "", "type": "", "face_up": false, "captured": false}
		for sq in 32:
			var p = v["board"][sq]
			if p == null:
				cells.append(-1)
				board.append(null)
			elif not p["face_up"]:
				cells.append(0)
				board.append(hidden)
				hash ^= z[sq * 16]
			else:
				var code: int = (0 if p["color"] == "red" else 8) + int(Types.RANKS[p["type"]])
				cells.append(code)
				board.append(face[code])
				up[code >> 3] += 1
				hash ^= z[sq * 16 + code]
		turn = 1 if str(v["turn"]) == "black" else 0
		if turn == 1:
			hash ^= zt
		quiet = int(v.get("quiet_plies", 0))
		for ki in 14:
			hash ^= zp[ki * 8 + poolc[ki]]
		view = {"board": board, "turn": SIDES_[turn], "status": "in_progress", "winner": "",
			"quiet_plies": quiet, "history": [], "mode": v.get("mode", "pvp"),
			"ai_difficulty": v.get("ai_difficulty", ""), "ai_color": v.get("ai_color", ""),
			"first_player_color": v.get("first_player_color", ""), "captured_pieces": v.get("captured_pieces", [])}

	const SIDES_: Array[String] = ["red", "black"]
	const VAL_: Array[int] = [0, 4, 14, 6, 12, 8, 10, 30]

	func gen(tt_move: int) -> Array:
		var keys: Array = []
		for f in 32:
			var code: int = cells[f]
			if code < 0:
				continue
			if code == 0:
				if pool_total > 0:
					var m: int = (f << 2) | (f << 7)
					keys.append((((100 + (100000 if m == tt_move else 0)) if ordered else 0) << 18) | m)
				continue
			if (code >> 3) != turn:
				continue
			var rank := code & 7
			for t in nb[f]:
				var target: int = cells[t]
				var m := 0
				var score := 0
				if target == -1:
					m = 1 | (f << 2) | (t << 7)
					if ordered:
						score = 500
						for t2 in nb[t]:
							var o: int = cells[t2]
							if o > 0 and (o >> 3) != turn and can[rank * 8 + (o & 7)]:
								score += 20
								break
				elif target > 0 and (target >> 3) != turn and can[rank * 8 + (target & 7)]:
					m = 2 | (f << 2) | (t << 7)
					score = 1000 + VAL_[target & 7] * 10 - VAL_[rank]
				else:
					continue
				if m == tt_move:
					score += 100000
				keys.append((score << 18) | m)
			if rank == 2:
				for line in rays[f]:
					var screen := -1
					for sq in line:
						var occ: int = cells[sq]
						if occ == -1:
							continue
						if screen == -1:
							screen = sq
							continue
						if occ > 0 and (occ >> 3) != turn:
							var m: int = 3 | (f << 2) | (sq << 7) | ((screen + 1) << 12)
							var score: int = 1000 + VAL_[occ & 7] * 10 + (100000 if m == tt_move else 0)
							keys.append(((score if ordered else 0) << 18) | m)
						break
		if ordered:
			keys.sort()
			keys.reverse()
		var out: Array = []
		out.resize(keys.size())
		for i in keys.size():
			out[i] = int(keys[i]) & 0x3FFFF
		return out

	func do_move(m: int) -> void:
		var f := (m >> 2) & 31
		var t := (m >> 7) & 31
		var code: int = cells[f]
		if (m & 3) == 1:
			quiet += 1
		else:
			var victim: int = cells[t]
			hash ^= z[t * 16 + victim]
			up[victim >> 3] -= 1
			quiet = 0
		hash ^= z[f * 16 + code] ^ z[t * 16 + code] ^ zt
		cells[t] = code
		cells[f] = -1
		board[t] = board[f]
		board[f] = null
		turn ^= 1

	func undo_move(m: int, victim: int, q: int, h: int) -> void:
		var f := (m >> 2) & 31
		var t := (m >> 7) & 31
		cells[f] = cells[t]
		board[f] = board[t]
		if (m & 3) == 1:
			cells[t] = -1
			board[t] = null
		else:
			cells[t] = victim
			board[t] = face[victim]
			up[victim >> 3] += 1
		turn ^= 1
		quiet = q
		hash = h

	func do_flip(sq: int, ki: int) -> void:
		var color := ki / 7
		var code := color * 8 + 7 - ki % 7
		var c: int = poolc[ki]
		hash ^= z[sq * 16] ^ z[sq * 16 + code] ^ zp[ki * 8 + c] ^ zp[ki * 8 + c - 1] ^ zt
		poolc[ki] = c - 1
		pool[names[ki]] = c - 1
		pool_color[color] -= 1
		pool_total -= 1
		up[color] += 1
		cells[sq] = code
		board[sq] = face[code]
		quiet = 0
		turn ^= 1

	func undo_flip(sq: int, ki: int, q: int, h: int) -> void:
		var color := ki / 7
		poolc[ki] += 1
		pool[names[ki]] = poolc[ki]
		pool_color[color] += 1
		pool_total += 1
		up[color] -= 1
		cells[sq] = 0
		board[sq] = {"id": "?", "color": "", "type": "", "face_up": false, "captured": false}
		turn ^= 1
		quiet = q
		hash = h

	func evaluate() -> float:
		view["turn"] = SIDES_[turn]
		view["quiet_plies"] = quiet
		var v := float(AiEval.evaluate(view, pool, SIDES_[turn], features))
		return clampf(v, -EVAL_CLAMP, EVAL_CLAMP)

	func tick() -> void:
		nodes += 1
		if (nodes & 31) == 0 and int(clock.call()) > deadline:
			aborted = true

	## Value of playing move m for the side to move, searched to `depth` more plies.
	func move_value(m: int, depth: int, alpha: float, beta: float, ply: int) -> float:
		if (m & 3) == 0:
			return chance((m >> 2) & 31, depth, alpha, beta, ply)
		var q := quiet
		var h := hash
		var victim: int = cells[(m >> 7) & 31]
		do_move(m)
		var v := -search(depth - 1, -beta, -alpha, ply + 1)
		undo_move(m, victim, q, h)
		return v

	## Flip at `sq`: weighted average over the unseen identities. Star1-style cutoffs.
	func chance(sq: int, depth: int, alpha: float, beta: float, ply: int) -> float:
		var idx: Array = []
		for ki in 14:
			if poolc[ki] > 0:
				idx.append((poolc[ki] << 8) | (255 - ki))
		idx.sort()
		idx.reverse()
		if idx.size() > chance_limit:
			idx.resize(chance_limit)
		var total := 0
		for e in idx:
			total += int(e) >> 8
		var kept: Array = []
		var kept_total := 0
		for e in idx:
			if kept.is_empty() or float(int(e) >> 8) / float(total) >= MIN_PROB:
				kept.append(e)
				kept_total += int(e) >> 8
		var lo := -beta
		var hi := -alpha
		var acc := 0.0
		var done := 0.0
		var q := quiet
		var h := hash
		for e in kept:
			var ki := 255 - (int(e) & 255)
			var p := float(int(e) >> 8) / float(kept_total)
			var rem := 1.0 - done - p
			var a := -BOUND
			var b := BOUND
			if cutoffs:
				a = clampf((lo - acc - rem * BOUND) / p, -BOUND, BOUND)
				b = clampf((hi - acc + rem * BOUND) / p, -BOUND, BOUND)
			do_flip(sq, ki)
			var v := search(depth - 1, a, b, ply + 1)
			undo_flip(sq, ki, q, h)
			if aborted:
				return 0.0
			acc += p * v
			done += p
			if cutoffs:
				var upper := acc + (1.0 - done) * BOUND
				var lower := acc - (1.0 - done) * BOUND
				if upper <= lo + 1e-6:
					return -upper
				if lower >= hi - 1e-6:
					return -lower
		return -acc

	func search(depth: int, alpha: float, beta: float, ply: int) -> float:
		tick()
		if aborted:
			return 0.0
		if quiet >= 100:
			return 0.0
		if up[turn] == 0 and pool_color[turn] == 0:
			return -(BOUND - ply)
		if depth <= 0:
			return evaluate()
		if not cutoffs:
			alpha = -HUGE
			beta = HUGE
		var tt_move := -1
		if use_tt:
			var e = tt.get(hash)
			if e != null:
				tt_move = e[3]
				if e[0] >= depth:
					if e[1] == 0 or (e[1] == 1 and e[2] >= beta) or (e[1] == 2 and e[2] <= alpha):
						return e[2]
		var moves := gen(tt_move)
		if moves.is_empty():
			return -(BOUND - ply)
		var alpha0 := alpha
		var best := -HUGE
		var best_move := -1
		for m in moves:
			var v := move_value(m, depth, alpha, beta, ply)
			if aborted:
				return 0.0
			if v > best:
				best = v
				best_move = m
			if v > alpha:
				alpha = v
			if cutoffs and alpha >= beta:
				break
		if use_tt:
			tt[hash] = [depth, 2 if best <= alpha0 else (1 if best >= beta else 0), best, best_move]
		return best

	## One iteration at the root. `full` searches every move with a full window (exact scores).
	func root(moves: Array, depth: int, full: bool) -> Dictionary:
		var alpha := -BOUND - 1.0
		var best := -1
		var best_value := -HUGE
		var scores := {}
		for m in moves:
			if int(clock.call()) > deadline:
				aborted = true
				break
			branches += 1
			var v := move_value(m, depth, -BOUND - 1.0 if (full or not cutoffs) else alpha, BOUND + 1.0, 0)
			if aborted:
				break
			scores[m] = v
			if v > best_value:
				best_value = v
				best = m
			if v > alpha:
				alpha = v
		return {"best": best, "value": best_value, "scores": scores}
