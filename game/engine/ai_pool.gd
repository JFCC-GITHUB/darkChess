extends RefCounted

## Public information for the computer opponent: the pool of pieces not yet seen and a
## copy of the state in which no face-down piece shows its color or type.

const Types = preload("res://engine/types.gd")

## Pool keys "<color>_<type>", red first, general first. Index = color * 7 + (7 - rank).
static func keys() -> Array[String]:
	var out: Array[String] = []
	for color in ["red", "black"]:
		for type in Types.PIECE_TYPES:
			out.append("%s_%s" % [color, type])
	return out

static func full_set(colors: Array = ["red", "black"]) -> Dictionary:
	var pool := {}
	for color in colors:
		for type in Types.PIECE_TYPES:
			pool["%s_%s" % [color, type]] = int(Types.PER_SIDE[type])
	return pool

## Captured pieces as [{color, type}]: from a public view's list, else from history records.
static func captured_list(state: Dictionary) -> Array:
	if state.has("captured_pieces"):
		return state["captured_pieces"]
	var out: Array = []
	for record in state.get("history", []):
		var c = record.get("captured")
		if c != null:
			out.append({"color": c["color"], "type": c["type"]})
	return out

## Unseen pool: full set minus face-up pieces on the board minus captured pieces.
static func unseen(state: Dictionary) -> Dictionary:
	var pool := full_set(Types.sides(state))
	for piece in state["board"]:
		if piece != null and piece["face_up"]:
			var key := "%s_%s" % [piece["color"], piece["type"]]
			pool[key] = maxi(0, int(pool[key]) - 1)
	for c in captured_list(state):
		var key := "%s_%s" % [c["color"], c["type"]]
		pool[key] = maxi(0, int(pool[key]) - 1)
	return pool

## Copy of the state with every face-down square replaced by an anonymous placeholder, no
## history (its records hold the hidden layout) and no seed (it determines the shuffle).
static func public_view(state: Dictionary) -> Dictionary:
	var view := {}
	for k in ["turn", "first_player_color", "mode", "ai_difficulty", "ai_color", "rules", "chain", "out", "quiet_plies", "status", "winner"]:
		if state.has(k):
			view[k] = state[k]
	view["history"] = []
	view["captured_pieces"] = captured_list(state).duplicate(true)
	var board: Array = []
	for piece in state["board"]:
		if piece == null:
			board.append(null)
		elif piece["face_up"]:
			board.append(piece.duplicate())
		else:
			board.append({"id": "?", "color": "", "type": "", "face_up": false, "captured": false})
	view["board"] = board
	return view

static var _tables: Dictionary = {}

## Search tables, built once: "nb" neighbor squares, "rays" four ray arrays per square,
## "can" flat [attacker_rank * 8 + defender_rank] capture rule, "z" Zobrist keys per
## (square * 16 + code), "zp" per (pool index * 8 + count), "zt" side to move.
static func tables() -> Dictionary:
	if not _tables.is_empty():
		return _tables
	var nb: Array = []
	var rays: Array = []
	for sq in 32:
		var r := sq / 4
		var c := sq % 4
		var n: Array = []
		var rs: Array = []
		for d in [[1, 0], [-1, 0], [0, 1], [0, -1]]:
			var line: Array = []
			var rr: int = r + int(d[0])
			var cc: int = c + int(d[1])
			while rr >= 0 and rr < 8 and cc >= 0 and cc < 4:
				line.append(rr * 4 + cc)
				rr += int(d[0])
				cc += int(d[1])
			if not line.is_empty():
				n.append(line[0])
				rs.append(line)
		nb.append(n)
		rays.append(rs)
	var can: Array = []
	can.resize(64)
	can.fill(false)
	for a in range(1, 8):
		for d in range(1, 8):
			var ok := false
			if a == 1:
				ok = d == 1 or d == 7
			elif a == 7:
				ok = d != 1
			elif a != 2:
				ok = d <= a
			can[a * 8 + d] = ok
	var rng := RandomNumberGenerator.new()
	rng.seed = 20260521
	var z: Array = []
	for i in 32 * 16:
		z.append((rng.randi() << 32) | rng.randi())
	var zp: Array = []
	for i in 14 * 8:
		zp.append((rng.randi() << 32) | rng.randi())
	_tables = {"nb": nb, "rays": rays, "can": can, "z": z, "zp": zp, "zt": (rng.randi() << 32) | rng.randi()}
	return _tables
