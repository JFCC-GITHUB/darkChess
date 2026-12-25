extends RefCounted

## Computer opponent for 三方混戰: "paranoid" alpha-beta over public information only. The side to
## move maximises its own material; the other two are taken to play against it.
## Flips and strikes are averaged over the unseen pieces at the root only.
## shortcut: deeper in the tree a flip is a pass and strikes do not exist; search them as chance nodes, as ai.gd does, if the computer plays 暗棋連吃 too weakly.

const Types = preload("res://engine/types.gd")
const Rules = preload("res://engine/rules.gd")
const Match = preload("res://engine/match.gd")
const AiPool = preload("res://engine/ai_pool.gd")

const WIN := 10000.0
## Piece value by rank, as in ai.gd.
const VAL: Array[int] = [0, 4, 14, 6, 12, 8, 10, 30]
const COLS := Types.THREE_SQUARES / Types.ROWS
## The part of a root score that only breaks ties stays below this; the cheapest piece is worth 4.
const TIE := 2.0
const NEAR_BEST := 10.0

## Cells: -1 empty, 0 face down, otherwise color * 8 + rank.
var cells: Array[int] = []
var nb: Array = []
var rays: Array = []
var can: Array[bool] = []
var pool: Array[int] = [] # color * 8 + rank -> unseen pieces
var count: Array[int] = [0, 0, 0] # pieces left per color, seen or not
var out: Array[bool] = [false, false, false]
var hidden := 0
var me := 0
var own_weight := 2.0 # a loss helps every rival, so it counts once for each
var chains := false
var clock: Callable
var deadline := 0
var nodes := 0
var aborted := false


## `view` is AiPool.public_view() of a match where a color has the move.
static func choose(view: Dictionary, params: Dictionary, clock_: Callable, deadline_: int) -> Dictionary:
	var s := new()
	s.setup(view)
	s.clock = clock_
	s.deadline = deadline_
	return s.pick(Match.legal_moves(view), int(params["depth"]), float(params["random"]))


func setup(view: Dictionary) -> void:
	for a in 8:
		for d in 8:
			can.append(a > 0 and d > 0 and Rules.can_capture(Types.RANKS.find_key(a), Types.RANKS.find_key(d)))
	for sq in Types.THREE_SQUARES:
		var near: Array[int] = []
		var lines: Array = []
		for step: Vector2i in [Vector2i.DOWN, Vector2i.UP, Vector2i.RIGHT, Vector2i.LEFT]:
			var line: Array[int] = []
			var at := Vector2i(sq % COLS, sq / COLS) + step
			while at.x >= 0 and at.x < COLS and at.y >= 0 and at.y < Types.ROWS:
				line.append(at.y * COLS + at.x)
				at += step
			if not line.is_empty():
				near.append(line[0])
				lines.append(line)
		nb.append(near)
		rays.append(lines)
	pool.resize(24)
	var unseen := AiPool.unseen(view)
	for c in 3:
		out[c] = view.get("out", []).has(Types.COLORS[c])
		for type in Types.PIECE_TYPES:
			var n: int = unseen["%s_%s" % [Types.COLORS[c], type]]
			pool[c * 8 + Types.RANKS[type]] = n
			count[c] += n
	for piece in view["board"]:
		if piece == null:
			cells.append(-1)
		elif not piece["face_up"]:
			cells.append(0)
			hidden += 1
		else:
			var c := Types.COLORS.find(piece["color"])
			cells.append(c * 8 + int(Types.RANKS[piece["type"]]))
			count[c] += 1
	me = Types.COLORS.find(view["turn"])
	own_weight = maxf(1.0, float(rivals()))
	chains = view["rules"] != "standard"


func rivals() -> int:
	var n := 0
	for c in 3:
		if c != me and not gone(c):
			n += 1
	return n


func gone(color: int) -> bool:
	return out[color] or count[color] == 0


## Deepens one ply at a time; an unfinished depth is thrown away, except the first.
func pick(moves: Array, depth: int, random: float) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(cells)
	var ties: Array[float] = []
	for move in moves:
		ties.append(_tie(move) + rng.randf() * 0.05)
	var order := range(moves.size())
	var done := {}
	for d in range(1, depth + 1):
		var scores := {}
		var best := -INF
		var quiet_flip := NAN # flips with nobody near all have the same value
		for i: int in order:
			var move: Dictionary = moves[i]
			var v: float
			if move["kind"] == "flip" and _is_quiet(move["square"]):
				if is_nan(quiet_flip):
					quiet_flip = _root_value(move, d, -INF)
				v = quiet_flip
			else:
				# Beginners choose among several moves, which needs exact scores.
				v = _root_value(move, d, -INF if random > 0.0 else best - TIE)
			if aborted:
				break
			scores[i] = v + ties[i]
			best = maxf(best, scores[i])
		if aborted and not done.is_empty():
			break
		done = scores
		order.sort_custom(func(a: int, b: int) -> bool: return scores.get(a, -INF) > scores.get(b, -INF))
		if aborted or absf(best) >= WIN - 100.0:
			break
	if done.is_empty():
		return moves[0]
	if rng.randf() < random:
		var near := order.filter(func(i: int) -> bool: return done.get(i, -INF) >= done[order[0]] - NEAR_BEST)
		return moves[near[rng.randi_range(0, mini(near.size(), 3) - 1)]]
	return moves[order[0]]


## Between equal moves: uncover something, else walk a hunter towards its prey. Below TIE.
func _tie(move: Dictionary) -> float:
	if move["kind"] == "flip":
		return 1.2
	if move["kind"] != "slide":
		return 1.0
	var rank: int = cells[move["from"]] & 7
	# Every hunter gains the same from a step closer, so they close in together and can corner it.
	return clampf(0.5 + 0.1 * (_prey_distance(rank, move["from"]) - _prey_distance(rank, move["to"])), 0.0, 1.0)


func _prey_distance(rank: int, from: int) -> int:
	var best := 14
	for sq in cells.size():
		var code := cells[sq]
		if code > 0 and code >> 3 != me and not out[code >> 3] and (rank == 2 or can[rank * 8 + (code & 7)]):
			best = mini(best, absi(sq / COLS - from / COLS) + absi(sq % COLS - from % COLS))
	return best


## No face-up neighbour, and no face-up cannon with exactly one piece between.
func _is_quiet(sq: int) -> bool:
	for t: int in nb[sq]:
		if cells[t] > 0:
			return false
	for line: Array in rays[sq]:
		var t := _second(line)
		if t >= 0 and cells[t] > 0 and cells[t] & 7 == 2:
			return false
	return true


func _root_value(move: Dictionary, depth: int, alpha: float) -> float:
	match move["kind"]:
		"stop":
			return search(depth - 1, _next(me), -1, alpha, INF, 0.0)
		"flip":
			return _reveal(move["square"], move["square"], depth)
		"strike":
			return _reveal(move["from"], move["to"], depth)
	return _play(move["from"], move["to"], depth, me, alpha, INF, 0.0)


## A flip (`from` == `sq`) or a strike, averaged over what may lie there.
func _reveal(from: int, sq: int, depth: int) -> float:
	var attacker := cells[from]
	var sum := 0.0
	var total := 0
	hidden -= 1
	for code in pool.size():
		var n := pool[code]
		if n == 0:
			continue
		var color := code >> 3
		cells[sq] = code
		var v := 0.0
		if from == sq or color == me:
			v = search(depth - 1, _next(me), -1, -INF, INF, 0.0)
		elif can[(attacker & 7) * 8 + (code & 7)]:
			v = _play(from, sq, depth, me, -INF, INF, 0.0)
		else:
			cells[from] = -1
			count[me] -= 1
			v = search(depth - 1, _next(me), -1, -INF, INF, -own_weight * VAL[attacker & 7])
			count[me] += 1
			cells[from] = attacker
		sum += v * n
		total += n
		if aborted:
			break
	hidden += 1
	cells[sq] = 0
	return sum / maxi(total, 1)


func _next(side: int) -> int:
	for step in 2:
		side = (side + 1) % 3
		if not gone(side):
			return side
	return (side + 1) % 3


## Value of moving `from` to `to` (a step or a capture) and playing on.
func _play(from: int, to: int, depth: int, side: int, alpha: float, beta: float, score: float) -> float:
	var code := cells[from]
	var victim := cells[to]
	cells[to] = code
	cells[from] = -1
	var v: float
	if victim > 0:
		var color := victim >> 3
		count[color] -= 1
		if color == me:
			score -= own_weight * VAL[victim & 7]
		elif not out[color]:
			score += VAL[victim & 7]
		# Eating on is free: every capture removes a piece, so the line ends by itself.
		if chains and not _captures(to).is_empty():
			v = search(depth, side, to, alpha, beta, score)
		else:
			v = search(depth - 1, _next(side), -1, alpha, beta, score)
		count[color] += 1
	else:
		v = search(depth - 1, _next(side), -1, alpha, beta, score)
	cells[from] = code
	cells[to] = victim
	return v


## `chain` is the square of a piece in the middle of its turn, else -1. `score` is the material
## won and lost since the root, seen from `me`.
func search(depth: int, side: int, chain: int, alpha: float, beta: float, score: float) -> float:
	nodes += 1
	if nodes & 31 == 0 and int(clock.call()) > deadline:
		aborted = true
	if aborted:
		return 0.0
	if gone(me):
		return -WIN - depth
	if rivals() == 0:
		return WIN + depth
	if depth <= 0 and chain < 0:
		return score
	var mine := side == me
	var best := -INF if mine else INF
	var can_pass := chain >= 0 or hidden > 0
	if can_pass:
		best = search(depth - 1, _next(side), -1, alpha, beta, score)
	var steps: Array[int] = []
	var takes: Array[int] = []
	if chain >= 0:
		for t in _captures(chain):
			takes.append(chain << 6 | t)
	else:
		for f in cells.size():
			if cells[f] <= 0 or cells[f] >> 3 != side:
				continue
			for t in _captures(f):
				takes.append(f << 6 | t)
			for t: int in nb[f]:
				if cells[t] == -1:
					steps.append(f << 6 | t)
	if not can_pass and takes.is_empty() and steps.is_empty():
		if rivals() == 1: # stuck with two sides left loses
			return -WIN - depth if mine else WIN + depth
		return search(depth - 1, _next(side), -1, alpha, beta, score)
	takes.sort_custom(func(a: int, b: int) -> bool: return VAL[cells[a & 63] & 7] > VAL[cells[b & 63] & 7])
	# On the last ply no step changes the material, so one stands for all, or none beside a pass.
	if depth == 1:
		steps.resize(0 if can_pass else mini(steps.size(), 1))
	for m in takes + steps:
		if mine:
			alpha = maxf(alpha, best)
		else:
			beta = minf(beta, best)
		if alpha >= beta or aborted:
			break
		var v := _play(m >> 6, m & 63, depth, side, alpha, beta, score)
		best = maxf(best, v) if mine else minf(best, v)
	return best


## Squares the face-up piece on `f` can capture on, face-up pieces only.
func _captures(f: int) -> Array[int]:
	var found: Array[int] = []
	var side := cells[f] >> 3
	var rank := cells[f] & 7
	if rank == 2:
		for line: Array in rays[f]:
			var t := _second(line)
			if t >= 0 and cells[t] > 0 and cells[t] >> 3 != side:
				found.append(t)
		return found
	for t: int in nb[f]:
		if cells[t] > 0 and cells[t] >> 3 != side and can[rank * 8 + (cells[t] & 7)]:
			found.append(t)
	return found


## The second occupied square along `line`, where a cannon lands; -1 for none.
func _second(line: Array) -> int:
	var screened := false
	for sq: int in line:
		if cells[sq] != -1:
			if screened:
				return sq
			screened = true
	return -1
