extends SceneTree

## Self-play harness for the computer opponent. As a script (manual, long):
##   timeout 900 godot --headless --script res://tests/selfplay.gd -- [games] [scale] [count|real] [higher level|all] [first seed] [v]
## (shard long runs over processes with different first seeds; a seed is played with both colors)
## prints the win counts of each adjacent level pair. Also used by selfplay_test.gd.

const Match = preload("res://engine/match.gd")
const Ai = preload("res://engine/ai.gd")
const AiLevels = preload("res://engine/ai_levels.gd")

const PLY_CAP := 150

## Plies, status and piece counts (red, black) of the last finished game, for diagnostics.
static var last := {}

## Plays one seeded match; `first` moves on even plies (and makes the first flip), `second` on odd.
## Returns "first", "second" or "draw". A game that ends drawn (ply cap or quiet-ply limit) is adjudicated
## for the side with at least `adjudicate` more pieces left (0 turns that off). `scale` multiplies each level's budget.
## `ticks` != null installs a call-counting clock (about 32 nodes per tick), otherwise the real clock runs.
static func play(seed: int, first: String, second: String, scale: float, counting: bool = true, adjudicate: int = 2) -> String:
	var saved := Ai.clock
	var calls := [0]
	if counting:
		Ai.clock = func() -> int:
			calls[0] += 1
			return calls[0]
	var state := Match.new_match({"seed": seed, "mode": "pvc", "ai_difficulty": first})
	var plies := 0
	while state["status"] == "in_progress" and plies < PLY_CAP:
		var level := first if plies % 2 == 0 else second
		state["ai_difficulty"] = level
		var budget := maxi(2, int(float(AiLevels.params(level)["budget_ms"]) * scale))
		var move := Ai.choose_ai_move(state, budget)
		var res := Match.apply_move(state, move)
		if not res["ok"]:
			push_error("selfplay: illegal move %s" % str(move))
			break
		state = res["state"]
		plies += 1
	Ai.clock = saved
	var left := {"red": 0, "black": 0}
	for p in state["board"]:
		if p != null and not p["captured"]:
			left[p["color"]] += 1
	last = {"plies": plies, "status": state["status"], "left": left}
	if state["status"] != "won":
		# Capped or quiet-limit draw: adjudicate by material when one side is ahead by ADJUDICATE pieces.
		var lead: int = int(left["red"]) - int(left["black"])
		if adjudicate > 0 and absi(lead) >= adjudicate and state["first_player_color"] != "":
			var lead_color := "red" if lead > 0 else "black"
			return "first" if lead_color == str(state["first_player_color"]) else "second"
		return "draw"
	# The winner color is the color of the side that moved on even plies if it flipped that color.
	var first_color := str(state["first_player_color"])
	return "first" if str(state["winner"]) == first_color else "second"

## Higher vs lower over `games` seeded matches, alternating who moves first.
## Returns {higher, lower, draw}.
static func pair(higher: String, lower: String, games: int, scale: float, seed0: int = 1, counting: bool = true, verbose: bool = false, adjudicate: int = 2) -> Dictionary:
	var out := {"higher": 0, "lower": 0, "draw": 0}
	for g in games:
		var seed := seed0 + g / 2
		var higher_first := g % 2 == 0
		var r := play(seed, higher if higher_first else lower, lower if higher_first else higher, scale, counting, adjudicate)
		if verbose:
			print("  seed %d %s first: %s %s" % [seed + 0, higher if higher_first else lower, r, str(last)])
		if r == "draw":
			out["draw"] += 1
		elif (r == "first") == higher_first:
			out["higher"] += 1
		else:
			out["lower"] += 1
	return out

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var games := int(args[0]) if args.size() > 0 else 20
	var scale := float(args[1]) if args.size() > 1 else 1.0
	var counting := args.size() > 2 and args[2] == "count"
	var only := args[3] if args.size() > 3 and args[3] != "all" else ""
	var seed0 := int(args[4]) if args.size() > 4 else 1
	var ids := AiLevels.IDS
	for i in range(ids.size() - 1, 0, -1):
		if only != "" and only != ids[i]:
			continue
		var t := Time.get_ticks_msec()
		var r := pair(ids[i], ids[i - 1], games, scale, seed0, counting, args.size() > 5)
		var decided: int = r["higher"] + r["lower"]
		print("%s v %s: %d-%d draws %d (%.0f%% of decided) in %.0fs" % [ids[i], ids[i - 1], r["higher"], r["lower"], r["draw"],
			100.0 * r["higher"] / maxf(1, decided), (Time.get_ticks_msec() - t) / 1000.0])
	quit(0)
