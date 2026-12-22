extends RefCounted

const PIECE_TYPES: Array[String] = ["general", "advisor", "elephant", "chariot", "horse", "cannon", "soldier"]
const LETTERS := {"general": "K", "advisor": "A", "elephant": "E", "chariot": "R", "horse": "H", "cannon": "C", "soldier": "S"}
const RANKS := {"general": 7, "advisor": 6, "elephant": 5, "chariot": 4, "horse": 3, "cannon": 2, "soldier": 1}
const PER_SIDE := {"general": 1, "advisor": 2, "elephant": 2, "chariot": 2, "horse": 2, "cannon": 2, "soldier": 5}
const COLS := 4
const ROWS := 8
const SQUARES := 32
## "chain": keep capturing with the same piece. "dark": chain, plus attacks on face-down neighbours.
const RULES: Array[String] = ["standard", "chain", "dark"]
const REASONS: Array[String] = [
	"game-over", "empty-square", "already-face-up", "not-your-piece", "not-adjacent",
	"destination-occupied", "illegal-capture", "cannon-needs-one-screen", "no-target",
	"chain-active", "no-chain",
]

static func opposite(color: String) -> String:
	return "black" if color == "red" else "red"

static func row_of(square: int) -> int:
	return int(square / COLS)

static func col_of(square: int) -> int:
	return square % COLS
