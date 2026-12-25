extends RefCounted

## Computer opponent: expectiminimax over public information only. A flip is a chance node
## weighted by the unseen pool (see ai_pool.gd); other nodes use negamax alpha-beta with
## move ordering and a transposition table, deepened iteratively inside a time budget.

const Types = preload("res://engine/types.gd")
const Match = preload("res://engine/match.gd")
const AiPool = preload("res://engine/ai_pool.gd")
const AiEval = preload("res://engine/ai_eval.gd")
const AiLevels = preload("res://engine/ai_levels.gd")
const AiThree = preload("res://engine/ai_three.gd")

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
	if Types.is_three(view):
		# The player waits for two computers in a row, so each gets half the time.
		return AiThree.choose(view, params, clock, int(clock.call()) + maxi(1, budget / 2))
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
			return {"kind": "flip", "square": f} if f == t else {"kind": "strike", "from": f, "to": t}
		1:
			return {"kind": "stop"} if f == t else {"kind": "slide", "from": f, "to": t}
		2:
			return {"kind": "capture", "from": f, "to": t}
		_:
			return {"kind": "cannon", "from": f, "to": t, "screen": ((m >> 12) & 63) - 1}

static func _build(view: Dictionary, params: Dictionary) -> Search:
	var s := Search.new()
	s.setup(view, params)
	return s

## Move codes: kind (0 flip, 1 slide, 2 capture, 3 cannon) | from << 2 | to << 7 | (screen + 1) << 12.
## from == to marks a flip (kind 0) or a chain stop (kind 1); kind 0 with from != to is a strike.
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
	var chain := -1
	var chains := false
	var dark := false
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
		var rules := str(v.get("rules", "standard"))
		chains = rules != "standard"
		dark = rules == "dark"
		chain = int(v.get("chain", -1))
		if chain >= 0:
			hash ^= z[chain * 16 + 8]  # cell code 8 is never a piece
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
		if chain >= 0:
			var stop: int = 1 | (chain << 2) | (chain << 7)
			keys.append(((200 + (100000 if stop == tt_move else 0)) << 18 if ordered else 0) | stop)
		for f in 32:
			var code: int = cells[f]
			if code < 0 or (chain >= 0 and f != chain):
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
					if chain >= 0:
						continue
					m = 1 | (f << 2) | (t << 7)
					if ordered:
						score = 500
						for t2 in nb[t]:
							var o: int = cells[t2]
							if o > 0 and (o >> 3) != turn and can[rank * 8 + (o & 7)]:
								score += 20
								break
				elif target == 0 and dark and rank != 2:
					m = (f << 2) | (t << 7)
					score = 300
				elif target > 0 and (target >> 3) != turn and can[rank * 8 + (target & 7)]:
					m = 2 | (f << 2) | (t << 7)
					score = 1000 + VAL_[target & 7] * 10 - VAL_[rank]
				else:
					continue
				if m == tt_move:
					score += 100000
				keys.append(((score if ordered else 0) << 18) | m)
			if rank == 2:
				for line in rays[f]:
					var sq := jump(line)
					if sq < 0:
						continue
					var screen := -1
					for s in line:
						if cells[s] != -1:
							screen = s
							break
					var m: int = 3 | (f << 2) | (sq << 7) | ((screen + 1) << 12)
					var score: int = 1000 + VAL_[cells[sq] & 7] * 10 + (100000 if m == tt_move else 0)
					keys.append(((score if ordered else 0) << 18) | m)
		if ordered:
			keys.sort()
			keys.reverse()
		var out: Array = []
		out.resize(keys.size())
		for i in keys.size():
			out[i] = int(keys[i]) & 0x3FFFF
		return out

	## Square a cannon of the side to move can jump onto along `line`, or -1.
	func jump(line: Array) -> int:
		var screened := false
		for sq in line:
			var occ: int = cells[sq]
			if occ == -1:
				continue
			if screened:
				return sq if occ > 0 and (occ >> 3) != turn else -1
			screened = true
		return -1

	## Whether the piece that just ate at `sq` can eat again (mirrors the rules engine).
	func can_continue(sq: int) -> bool:
		if not chains or up[turn ^ 1] + pool_color[turn ^ 1] == 0:
			return false
		var rank: int = cells[sq] & 7
		for t in nb[sq]:
			var target: int = cells[t]
			if target == 0 and dark and rank != 2:
				return true
			if target > 0 and (target >> 3) != turn and can[rank * 8 + (target & 7)]:
				return true
		if rank == 2:
			for line in rays[sq]:
				if jump(line) >= 0:
					return true
		return false

	## Ends a step of the turn: the same side keeps moving when `sq` >= 0, else the turn passes.
	func advance(sq: int) -> void:
		if chain >= 0:
			hash ^= z[chain * 16 + 8]
		chain = sq
		if chain >= 0:
			hash ^= z[chain * 16 + 8]
		else:
			turn ^= 1
			hash ^= zt

	func do_move(m: int) -> void:
		var f := (m >> 2) & 31
		var t := (m >> 7) & 31
		if (m & 3) == 1 and f == t:  # stop
			advance(-1)
			return
		var code: int = cells[f]
		if (m & 3) == 1:
			quiet += 1
		else:
			var victim: int = cells[t]
			hash ^= z[t * 16 + victim]
			up[victim >> 3] -= 1
			quiet = 0
		hash ^= z[f * 16 + code] ^ z[t * 16 + code]
		cells[t] = code
		cells[f] = -1
		board[t] = board[f]
		board[f] = null
		advance(t if (m & 3) != 1 and can_continue(t) else -1)

	## `side`, `c`, `q` and `h` are turn, chain, quiet and hash from before the move.
	func undo_move(m: int, victim: int, side: int, c: int, q: int, h: int) -> void:
		var f := (m >> 2) & 31
		var t := (m >> 7) & 31
		if f != t:
			cells[f] = cells[t]
			board[f] = board[t]
			if (m & 3) == 1:
				cells[t] = -1
				board[t] = null
			else:
				cells[t] = victim
				board[t] = face[victim]
				up[victim >> 3] += 1
		turn = side
		chain = c
		quiet = q
		hash = h

	## Reveals pool piece `ki` at `sq`: a flip when `from` == `sq`, else a strike from `from`.
	func do_reveal(from: int, sq: int, ki: int) -> void:
		var color := ki / 7
		var code := color * 8 + 7 - ki % 7
		var c: int = poolc[ki]
		hash ^= z[sq * 16] ^ zp[ki * 8 + c] ^ zp[ki * 8 + c - 1]
		poolc[ki] = c - 1
		pool[names[ki]] = c - 1
		pool_color[color] -= 1
		pool_total -= 1
		quiet = 0
		var attacker: int = cells[from]
		if from == sq or color == turn:
			up[color] += 1
			cells[sq] = code
			board[sq] = face[code]
			hash ^= z[sq * 16 + code]
			advance(-1)
			return
		hash ^= z[from * 16 + attacker]
		cells[from] = -1
		board[from] = null
		if can[(attacker & 7) * 8 + (code & 7)]:
			cells[sq] = attacker
			board[sq] = face[attacker]
			hash ^= z[sq * 16 + attacker]
			advance(sq if can_continue(sq) else -1)
		else:
			up[attacker >> 3] -= 1
			up[color] += 1
			cells[sq] = code
			board[sq] = face[code]
			hash ^= z[sq * 16 + code]
			advance(-1)

	## `attacker` is the cell code `from` held before the reveal (0 for a flip).
	func undo_reveal(from: int, sq: int, ki: int, attacker: int, side: int, c: int, q: int, h: int) -> void:
		var color := ki / 7
		poolc[ki] += 1
		pool[names[ki]] = poolc[ki]
		pool_color[color] += 1
		pool_total += 1
		if from == sq or color == side:
			up[color] -= 1
		elif not can[(attacker & 7) * 8 + (color * 8 + 7 - ki % 7) % 8]:
			up[color] -= 1
			up[attacker >> 3] += 1
		if from != sq:
			cells[from] = attacker
			board[from] = face[attacker]
		cells[sq] = 0
		board[sq] = {"id": "?", "color": "", "type": "", "face_up": false, "captured": false}
		turn = side
		chain = c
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
		var f := (m >> 2) & 31
		var t := (m >> 7) & 31
		if (m & 3) == 0:
			return chance(f, t, depth, alpha, beta, ply)
		var side := turn
		var c := chain
		var q := quiet
		var h := hash
		var victim: int = cells[t]
		do_move(m)
		# Chaining on is free: every capture removes a piece, so the line ends by itself.
		var v := search(depth, alpha, beta, ply + 1) if turn == side \
			else -search(depth - 1, -beta, -alpha, ply + 1)
		undo_move(m, victim, side, c, q, h)
		return v

	## Flip (`from` == `sq`) or strike: weighted average over the unseen identities. Star1-style cutoffs.
	func chance(from: int, sq: int, depth: int, alpha: float, beta: float, ply: int) -> float:
		var idx: Array = []
		for ki in 14:
			if poolc[ki] > 0:
				idx.append((poolc[ki] << 8) | (255 - ki))
		idx.sort()
		idx.reverse()
		# A strike keeps every identity: the rare piece that beats the attacker is the risk.
		if from == sq and idx.size() > chance_limit:
			idx.resize(chance_limit)
		var total := 0
		for e in idx:
			total += int(e) >> 8
		var kept: Array = []
		var kept_total := 0
		for e in idx:
			if kept.is_empty() or from != sq or float(int(e) >> 8) / float(total) >= MIN_PROB:
				kept.append(e)
				kept_total += int(e) >> 8
		var acc := 0.0
		var done := 0.0
		var side := turn
		var c := chain
		var q := quiet
		var h := hash
		var attacker: int = cells[from]
		for e in kept:
			var ki := 255 - (int(e) & 255)
			var p := float(int(e) >> 8) / float(kept_total)
			var rem := 1.0 - done - p
			var a := -BOUND
			var b := BOUND
			if cutoffs:
				a = clampf((alpha - acc - rem * BOUND) / p, -BOUND, BOUND)
				b = clampf((beta - acc + rem * BOUND) / p, -BOUND, BOUND)
			do_reveal(from, sq, ki)
			# A strike that chains on costs a ply too, or the outcomes would multiply without limit.
			var v := search(depth - 1, a, b, ply + 1) if turn == side else -search(depth - 1, -b, -a, ply + 1)
			undo_reveal(from, sq, ki, attacker, side, c, q, h)
			if aborted:
				return 0.0
			acc += p * v
			done += p
			if cutoffs:
				var upper := acc + (1.0 - done) * BOUND
				var lower := acc - (1.0 - done) * BOUND
				if upper <= alpha + 1e-6:
					return upper
				if lower >= beta - 1e-6:
					return lower
		return acc

	func search(depth: int, alpha: float, beta: float, ply: int) -> float:
		tick()
		if aborted:
			return 0.0
		if quiet >= 100:
			return 0.0
		if up[turn] == 0 and pool_color[turn] == 0:
			return -(BOUND - ply)
		if up[turn ^ 1] == 0 and pool_color[turn ^ 1] == 0:  # a strike can lose the last attacker
			return BOUND - ply
		if depth <= 0:
			if chain < 0:
				return evaluate()
			# Mid-chain leaf: score it as if the side stopped here.
			turn ^= 1
			var stopped := -evaluate()
			turn ^= 1
			return stopped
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
