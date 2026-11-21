extends RefCounted

## A safe capture of a valuable face-up enemy piece beats flipping a face-down square.

const Match = preload("res://engine/match.gd")
const Ai = preload("res://engine/ai.gd")
const Harness = preload("res://tests/harness.gd")

func run() -> Dictionary:
	Ai.clock = func() -> int: return Time.get_ticks_msec()
	var h = Harness.new()
	for level in ["standard", "challenging", "master"]:
		var s := _position(level)
		var has_flip := false
		var has_capture := false
		for m in Match.legal_moves(s):
			has_flip = has_flip or m["kind"] == "flip"
			has_capture = has_capture or m["kind"] == "capture"
		h.ok(has_flip and has_capture, level + " position has flips and a capture")
		var m := Ai.choose_ai_move(s, 400)
		h.eq(m, {"kind": "capture", "from": 9, "to": 10}, level + " captures instead of flipping")
	return h.report()

## Red general (9) beside a face-up black chariot (10); no other black piece is face-up or near;
## four face-down pieces sit in the far corner, so flips are legal.
func _position(level: String) -> Dictionary:
	var s := Match.new_match({"seed": 3, "mode": "pvc", "ai_difficulty": level})
	var board: Array = []
	board.resize(32)
	board.fill(null)
	board[9] = _piece("red", "general", true)
	board[10] = _piece("black", "chariot", true)
	board[0] = _piece("red", "soldier", true)
	for sq in [28, 29, 30, 31]:
		board[sq] = _piece("black", "advisor", false)
	s["board"] = board
	s["turn"] = "red"
	s["first_player_color"] = "red"
	s["ai_color"] = "red"
	return s

func _piece(color: String, type: String, up: bool) -> Dictionary:
	return {"id": "%s-%s" % [color, type], "color": color, "type": type, "face_up": up, "captured": false}
