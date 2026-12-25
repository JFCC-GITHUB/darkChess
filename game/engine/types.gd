extends RefCounted

const PIECE_TYPES: Array[String] = ["general", "advisor", "elephant", "chariot", "horse", "cannon", "soldier"]
const LETTERS := {"general": "K", "advisor": "A", "elephant": "E", "chariot": "R", "horse": "H", "cannon": "C", "soldier": "S"}
const RANKS := {"general": 7, "advisor": 6, "elephant": 5, "chariot": 4, "horse": 3, "cannon": 2, "soldier": 1}
const PER_SIDE := {"general": 1, "advisor": 2, "elephant": 2, "chariot": 2, "horse": 2, "cannon": 2, "soldier": 5}
const COLS := 4
const ROWS := 8
const SQUARES := 32
## Turn order. A two-sided match uses the first two on 4 x 8, 三方混戰 all three on 6 x 8.
const COLORS: Array[String] = ["red", "black", "green"]
const THREE_SQUARES := 48
## "chain": keep capturing with the same piece. "dark": chain, plus attacks on face-down neighbours.
const RULES: Array[String] = ["standard", "chain", "dark"]
const REASONS: Array[String] = [
	"game-over", "empty-square", "already-face-up", "not-your-piece", "not-adjacent",
	"destination-occupied", "illegal-capture", "cannon-needs-one-screen", "no-target",
	"chain-active", "no-chain",
]

static func opposite(color: String) -> String:
	return "black" if color == "red" else "red"

## The size of the board tells the two games apart.
static func is_three(state: Dictionary) -> bool:
	return (state.get("board", []) as Array).size() == THREE_SQUARES

static func sides(state: Dictionary) -> Array[String]:
	return COLORS.slice(0, 3 if is_three(state) else 2)

static func cols_of(board: Array) -> int:
	return board.size() / ROWS

static func row_of(square: int, cols: int = COLS) -> int:
	return int(square / cols)

static func col_of(square: int, cols: int = COLS) -> int:
	return square % cols
