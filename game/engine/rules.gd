extends RefCounted

const Types = preload("res://engine/types.gd")

static func can_capture(attacker: String, defender: String) -> bool:
	if attacker == "cannon":
		return false
	var defender_rank: int = Types.RANKS[defender]
	if attacker == "soldier":
		return defender_rank == 1 or defender_rank == 7
	if attacker == "general":
		return defender_rank != 1
	return defender_rank <= int(Types.RANKS[attacker])

static func is_adjacent(a: int, b: int, cols: int = Types.COLS) -> bool:
	var dr := absi(Types.row_of(a, cols) - Types.row_of(b, cols))
	var dc := absi(Types.col_of(a, cols) - Types.col_of(b, cols))
	return (dr == 1 and dc == 0) or (dr == 0 and dc == 1)

static func between(a: int, b: int, cols: int = Types.COLS) -> Variant:
	var ra := Types.row_of(a, cols)
	var rb := Types.row_of(b, cols)
	var ca := Types.col_of(a, cols)
	var cb := Types.col_of(b, cols)
	if ra != rb and ca != cb:
		return null
	if a == b:
		return null
	var squares: Array[int] = []
	if ra == rb:
		var step := 1 if ca < cb else -1
		var c := ca + step
		while c != cb:
			squares.append(ra * cols + c)
			c += step
	else:
		var step_r := 1 if ra < rb else -1
		var r := ra + step_r
		while r != rb:
			squares.append(r * cols + ca)
			r += step_r
	return squares
