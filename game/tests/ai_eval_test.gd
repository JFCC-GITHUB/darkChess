extends RefCounted

const Board = preload("res://engine/board.gd")
const Eval = preload("res://engine/ai_eval.gd")
const Harness = preload("res://tests/harness.gd")

const OFF := {"mobility": false, "safety": false, "cannon": false, "tempo": false}
const ALL := {"mobility": true, "safety": true, "cannon": true, "tempo": true}

func _piece(color: String, type: String, up := true) -> Dictionary:
	return {"id": color + type, "color": color, "type": type, "face_up": up, "captured": false}

## squares: {index: [color, type, face_up?]}
func _state(squares: Dictionary, turn := "red") -> Dictionary:
	var board := Board.empty_board()
	for sq in squares:
		var d: Array = squares[sq]
		board[sq] = _piece(d[0], d[1], d[2] if d.size() > 2 else true)
	return {"board": board, "turn": turn, "status": "in_progress", "winner": "", "history": [], "quiet_plies": 0}

func _with(f: String) -> Dictionary:
	var d := OFF.duplicate()
	d[f] = true
	return d

func run() -> Dictionary:
	var h = Harness.new()
	var none := {}

	# A Soldier is worth more while the enemy General lives.
	var s := _state({0: ["red", "soldier"], 31: ["black", "chariot"]})
	var general_alive := {"black_general": 1}
	var bare := _state({31: ["black", "chariot"]})
	var with_gen := Eval.evaluate(s, general_alive, "red", OFF) - Eval.evaluate(bare, general_alive, "red", OFF)
	var without_gen := Eval.evaluate(s, none, "red", OFF) - Eval.evaluate(bare, none, "red", OFF)
	h.ok(with_gen > without_gen + 8, "soldier worth more with enemy general")
	# A General is worth less while enemy soldiers remain.
	var g := _state({0: ["red", "general"], 31: ["black", "chariot"]})
	h.ok(Eval.evaluate(g, {"black_soldier": 4}, "red", OFF) < Eval.evaluate(g, none, "red", OFF), "general worth less vs soldiers")

	# Hanging piece scores worse than a protected one (red chariot attacked by black chariot).
	var hanging := _state({9: ["red", "chariot"], 10: ["black", "chariot"], 31: ["red", "soldier"]}, "black")
	var protected := _state({9: ["red", "chariot"], 10: ["black", "chariot"], 8: ["red", "chariot"]}, "black")
	protected["board"][8] = _piece("red", "chariot")
	var hang_red := Eval.evaluate(hanging, none, "red", _with("safety"))
	var no_safety := Eval.evaluate(hanging, none, "red", OFF)
	h.ok(hang_red < no_safety, "hanging piece penalised")
	var prot_pen := Eval.evaluate(protected, none, "red", OFF) - Eval.evaluate(protected, none, "red", _with("safety"))
	h.ok(prot_pen < no_safety - hang_red, "protected hurts less than hanging")
	# Safety off: term absent.
	h.eq(Eval.evaluate(hanging, none, "red", OFF), Eval.evaluate(hanging, none, "red", {}), "missing keys act as off")

	# Screened cannon capture scores higher (cannon at 0, screen at 4, target at 8).
	var shot := _state({0: ["red", "cannon"], 4: ["red", "soldier"], 8: ["black", "soldier"], 31: ["black", "soldier"]})
	var blocked := _state({0: ["red", "cannon"], 4: ["red", "soldier"], 12: ["black", "soldier"], 31: ["black", "soldier"]})
	blocked["board"][12] = null
	blocked["board"][8] = null
	blocked["board"][29] = _piece("black", "soldier")
	h.ok(Eval.evaluate(shot, none, "red", _with("cannon")) > Eval.evaluate(shot, none, "red", OFF), "cannon bonus present")
	h.eq(Eval.evaluate(blocked, none, "red", _with("cannon")), Eval.evaluate(blocked, none, "red", OFF), "no capture no cannon bonus")
	h.ok(Eval.evaluate(shot, none, "red", _with("safety")) > Eval.evaluate(shot, none, "red", OFF), "cannon jump counts as threat")

	# Mobility term.
	var mob := _state({13: ["red", "chariot"], 31: ["black", "soldier"]})
	h.ok(Eval.evaluate(mob, none, "red", _with("mobility")) != Eval.evaluate(mob, none, "red", OFF), "mobility term present")

	# Tempo: small, and only when it is on.
	var t := _state({0: ["red", "soldier"], 31: ["black", "soldier"], 15: ["red", "horse", false], 16: ["black", "horse", false]})
	var pl := {"red_horse": 1, "black_horse": 1}
	var tempo := Eval.evaluate(t, pl, "red", _with("tempo")) - Eval.evaluate(t, pl, "red", OFF)
	h.ok(tempo > 0 and tempo <= 4, "tempo small and positive for mover")
	h.eq(Eval.evaluate(t, pl, "red", OFF), Eval.evaluate(t, pl, "red", {}), "tempo off absent")

	# NO PEEKING: swapping identities of face-down pieces changes nothing.
	var a := _state({0: ["red", "chariot"], 5: ["black", "general", false], 6: ["red", "soldier", false], 20: ["black", "cannon"], 21: ["red", "cannon"], 25: ["black", "soldier"]})
	var b := a.duplicate(true)
	b["board"][5] = _piece("red", "soldier", false)
	b["board"][6] = _piece("black", "general", false)
	var pool := {"black_general": 1, "red_soldier": 1}
	for side in ["red", "black"]:
		h.eq(Eval.evaluate(a, pool, side, ALL), Eval.evaluate(b, pool, side, ALL), "no peeking " + side)

	# Symmetry: both sides sum to zero for symmetric features on a mirrored position.
	var m := _state({0: ["red", "chariot"], 31: ["black", "chariot"], 9: ["red", "soldier"], 22: ["black", "soldier"]}, "red")
	h.eq(Eval.evaluate(m, none, "red", OFF) + Eval.evaluate(m, none, "black", OFF), 0, "zero-sum material")
	var sym := Eval.evaluate(m, {"red_horse": 1, "black_horse": 1}, "red", ALL) + Eval.evaluate(m, {"red_horse": 1, "black_horse": 1}, "black", ALL)
	h.eq(sym, 0, "zero-sum with features")
	var rich := a.duplicate(true)
	for side_features in [OFF, ALL]:
		var sum_ab: int = Eval.evaluate(rich, pool, "red", side_features) + Eval.evaluate(rich, pool, "black", side_features)
		h.ok(absi(sum_ab) <= 2, "near zero-sum rich position")

	# Terminal scores.
	var won := _state({0: ["red", "soldier"]})
	won["status"] = "won"
	won["winner"] = "red"
	h.eq(Eval.evaluate(won, none, "red", ALL), 10000, "win")
	h.eq(Eval.evaluate(won, none, "black", ALL), -10000, "loss")

	# Speed.
	var full := _state({0: ["red", "chariot"], 1: ["black", "soldier"], 2: ["red", "cannon"], 5: ["black", "horse"], 6: ["red", "advisor"],
		9: ["black", "elephant"], 10: ["red", "soldier"], 13: ["black", "cannon"], 14: ["red", "general"], 17: ["black", "chariot"],
		18: ["red", "horse", false], 21: ["black", "advisor", false], 22: ["red", "elephant"], 25: ["black", "general"], 26: ["red", "soldier"], 30: ["black", "soldier"]})
	var p2 := {"red_horse": 1, "black_advisor": 1}
	var start := Time.get_ticks_msec()
	var acc := 0
	for i in 20000:
		acc += Eval.evaluate(full, p2, "red", ALL)
	var ms := Time.get_ticks_msec() - start
	print("ai_eval: 20000 evals in %d ms" % ms)
	h.ok(ms < 6000, "20000 evals fast enough")
	return h.report()
