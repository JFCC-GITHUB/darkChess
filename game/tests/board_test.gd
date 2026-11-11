extends RefCounted

const Types = preload("res://engine/types.gd")
const Board = preload("res://engine/board.gd")
const Match = preload("res://engine/match.gd")
const Harness = preload("res://tests/harness.gd")

func run() -> Dictionary:
	var h = Harness.new()
	var state := Match.new_match({"seed": 7, "mode": "pvp"})
	h.eq(state["board"].size(), 32, "32 squares")
	var counts := {}
	var ids := {}
	for piece in state["board"]:
		h.ok(piece != null, "piece present")
		h.eq(piece["face_up"], false, "face down")
		var key := "%s:%s" % [piece["color"], piece["type"]]
		counts[key] = int(counts.get(key, 0)) + 1
		h.ok(not ids.has(piece["id"]), "unique id " + str(piece["id"]))
		ids[piece["id"]] = true
	for color in ["red", "black"]:
		for type in Types.PIECE_TYPES:
			h.eq(int(counts.get("%s:%s" % [color, type], 0)), int(Types.PER_SIDE[type]), "%s %s" % [color, type])
	var again := Match.new_match({"seed": 7, "mode": "pvp"})
	var same := true
	for i in 32:
		if again["board"][i]["id"] != state["board"][i]["id"]:
			same = false
	h.ok(same, "same seed same opening")
	var text: String = Board.encode(state)
	h.eq(text.split(" ").size(), 3, "three fields")
	h.ok(text.ends_with(" -"), "turn dash")
	h.eq(Board.encode(Board.decode(text)), text, "round trip")
	var flipped := Board.decode(text)
	flipped["board"][0]["face_up"] = true
	flipped["turn"] = "red"
	h.eq(Board.encode(Board.decode(Board.encode(flipped))), Board.encode(flipped), "face-up round trip")
	var bad: Dictionary = Board.decode("nope")
	h.ok(bad.is_empty(), "malformed notation")
	return h.report()
