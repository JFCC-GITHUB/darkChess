extends RefCounted

const Types = preload("res://engine/types.gd")

const LETTER_TO_TYPE := {
	"K": "general", "A": "advisor", "E": "elephant", "R": "chariot",
	"H": "horse", "C": "cannon", "S": "soldier",
}

## Turn letter of each color, also the prefix of its piece ids.
const TURN_LETTERS := {"red": "R", "black": "B", "green": "G"}

class Rng:
	var a: int
	func _init(seed: int) -> void:
		a = seed & 0xFFFFFFFF
	func nextf() -> float:
		a = (a + 0x6D2B79F5) & 0xFFFFFFFF
		var t := _imul(a ^ _shr(a, 15), 1 | a)
		t = (t + _imul(t ^ _shr(t, 7), 61 | t)) ^ t
		t = t & 0xFFFFFFFF
		return float(_shr(t ^ _shr(t, 14), 0)) / 4294967296.0
	func _shr(x: int, n: int) -> int:
		return (x & 0xFFFFFFFF) >> n
	func _imul(x: int, y: int) -> int:
		return ((x & 0xFFFFFFFF) * (y & 0xFFFFFFFF)) & 0xFFFFFFFF

static func standard_pieces(seed: int, colors: Array = ["red", "black"]) -> Array:
	var pieces: Array = []
	for color in colors:
		var prefix: String = TURN_LETTERS[color]
		for type in Types.PIECE_TYPES:
			var n: int = Types.PER_SIDE[type]
			for i in n:
				var suffix := "" if n == 1 else str(i + 1)
				pieces.append({
					"id": "%s-%s%s" % [prefix, Types.LETTERS[type], suffix],
					"color": color,
					"type": type,
					"face_up": false,
					"captured": false,
				})
	var rand := Rng.new(seed)
	for i in range(pieces.size() - 1, 0, -1):
		var j := int(floor(rand.nextf() * float(i + 1)))
		var tmp = pieces[i]
		pieces[i] = pieces[j]
		pieces[j] = tmp
	return pieces

static func empty_board(squares: int = Types.SQUARES) -> Array:
	var board: Array = []
	board.resize(squares)
	return board

## Red is upper case, black lower case, green the rank digit (7 is the general).
static func encode(state: Dictionary) -> String:
	var pieces := ""
	var mask := ""
	for i in state["board"].size():
		var piece = state["board"][i]
		if piece == null:
			pieces += "*"
			mask += "0"
			continue
		var letter: String = Types.LETTERS[piece["type"]]
		match piece["color"]:
			"red":
				pieces += letter
			"black":
				pieces += letter.to_lower()
			_:
				pieces += str(Types.RANKS[piece["type"]])
		mask += "0" if piece["face_up"] else "1"
	var turn: String = state["turn"]
	var turn_tok: String = TURN_LETTERS.get(turn, "-")
	return "%s %s %s" % [pieces, mask, turn_tok]

static func _fail(message: String) -> void:
	push_error(message)

static func decode(notation: String) -> Dictionary:
	var parts := notation.strip_edges().split(" ", false)
	if parts.size() != 3:
		_fail("malformed notation")
		return {}
	var pieces: String = parts[0]
	var mask: String = parts[1]
	var turn_tok: String = parts[2]
	var squares := pieces.length()
	var three := squares == Types.THREE_SQUARES
	if (squares != Types.SQUARES and not three) or mask.length() != squares:
		_fail("malformed notation")
		return {}
	if turn_tok != "-" and turn_tok != "R" and turn_tok != "B" and not (three and turn_tok == "G"):
		_fail("malformed notation")
		return {}
	var counts := {}
	var board := empty_board(squares)
	for i in squares:
		var ch := pieces.substr(i, 1)
		var hidden := mask.substr(i, 1)
		if hidden != "0" and hidden != "1":
			_fail("malformed notation")
			return {}
		if ch == "*":
			if hidden != "0":
				_fail("malformed notation")
				return {}
			continue
		var green := three and ch >= "1" and ch <= "7"
		var type = Types.RANKS.find_key(int(ch)) if green else LETTER_TO_TYPE.get(ch.to_upper())
		if type == null:
			_fail("malformed notation")
			return {}
		var color := "green" if green else ("red" if ch == ch.to_upper() else "black")
		var key := "%s:%s" % [color, type]
		counts[key] = int(counts.get(key, 0)) + 1
		var n: int = counts[key]
		var prefix: String = TURN_LETTERS[color]
		var suffix := "" if int(Types.PER_SIDE[type]) == 1 else str(n)
		board[i] = {
			"id": "%s-%s%s" % [prefix, Types.LETTERS[type], suffix],
			"color": color,
			"type": type,
			"face_up": hidden == "0",
			"captured": false,
		}
	var turn := "" if turn_tok == "-" else str(TURN_LETTERS.find_key(turn_tok))
	return {
		"board": board,
		"turn": turn,
		"first_player_color": "",
		"mode": "pvp",
		"rules": "standard",
		"chain": -1,
		"out": [],
		"ai_difficulty": "",
		"ai_color": "",
		"history": [],
		"quiet_plies": 0,
		"status": "in_progress",
		"winner": "",
		"rng_seed": 0,
	}
