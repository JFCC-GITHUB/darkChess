extends RefCounted

const Types = preload("res://engine/types.gd")
const Rules = preload("res://engine/rules.gd")
const Harness = preload("res://tests/harness.gd")

const EXPECTED := {
	"general": [7, 6, 5, 4, 3, 2],
	"advisor": [6, 5, 4, 3, 2, 1],
	"elephant": [5, 4, 3, 2, 1],
	"chariot": [4, 3, 2, 1],
	"horse": [3, 2, 1],
	"cannon": [],
	"soldier": [1, 7],
}

func run() -> Dictionary:
	var h = Harness.new()
	for attacker in Types.PIECE_TYPES:
		for defender in Types.PIECE_TYPES:
			var legal: bool = EXPECTED[attacker].has(Types.RANKS[defender])
			h.eq(Rules.can_capture(attacker, defender), legal, "%s vs %s" % [attacker, defender])
	h.ok(Rules.is_adjacent(0, 1), "adjacent col")
	h.ok(Rules.is_adjacent(0, 4), "adjacent row")
	h.ok(not Rules.is_adjacent(0, 5), "diagonal")
	return h.report()
