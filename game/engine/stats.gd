extends RefCounted

const VERSION := 1
const PIECES := 16 # of one side

static func _entry() -> Dictionary:
	return {"games": 0, "wins": 0, "losses": 0, "draws": 0, "streak": 0, "best": 0}

static func empty() -> Dictionary:
	return {
		"version": VERSION,
		"overall": _entry(),
		"difficulty": {},
		"pvp": {"games": 0, "red_wins": 0, "black_wins": 0, "draws": 0},
		"near": {}, # difficulty -> fewest pieces the computer had left in a match it won
	}

## Pieces the winner of a finished match still has.
static func winner_left(summary: Dictionary) -> int:
	return PIECES - int(summary["captured_" + str(summary["winner"])])

static func rate(entry: Dictionary) -> float:
	var games := int(entry.get("games", 0))
	if games <= 0:
		return -1.0
	return float(int(entry.get("wins", 0))) / float(games)

static func _add(entry: Dictionary, outcome: String) -> void:
	entry["games"] = int(entry["games"]) + 1
	if outcome == "win":
		entry["wins"] = int(entry["wins"]) + 1
		entry["streak"] = int(entry["streak"]) + 1
		entry["best"] = maxi(int(entry["best"]), int(entry["streak"]))
	else:
		entry["streak"] = 0
		if outcome == "loss":
			entry["losses"] = int(entry["losses"]) + 1
		else:
			entry["draws"] = int(entry["draws"]) + 1

# Adds a finished match to stats (in place). Returns a token for unrecord().
static func record(stats: Dictionary, summary: Dictionary, human_color: String) -> Dictionary:
	var token: Dictionary = stats.duplicate(true)
	var kind := str(summary.get("kind", ""))
	if kind != "win" and kind != "draw":
		return token
	if str(summary.get("mode", "")) == "pvp":
		var pvp: Dictionary = stats["pvp"]
		pvp["games"] = int(pvp["games"]) + 1
		if kind == "draw":
			pvp["draws"] = int(pvp["draws"]) + 1
		elif str(summary["winner"]) == "red":
			pvp["red_wins"] = int(pvp["red_wins"]) + 1
		else:
			pvp["black_wins"] = int(pvp["black_wins"]) + 1
		return token
	var outcome := "draw"
	if kind == "win":
		outcome = "win" if str(summary["winner"]) == human_color else "loss"
	var diff := str(summary.get("difficulty", ""))
	var by_diff: Dictionary = stats["difficulty"]
	if not by_diff.has(diff):
		by_diff[diff] = _entry()
	_add(stats["overall"], outcome)
	_add(by_diff[diff], outcome)
	if outcome == "loss":
		stats["near"][diff] = mini(int(stats["near"].get(diff, PIECES)), winner_left(summary))
	return token

# Reverts the record() that returned this token (in place).
static func unrecord(stats: Dictionary, token: Dictionary) -> void:
	stats.clear()
	stats.merge(token.duplicate(true))

static func to_json(stats: Dictionary) -> String:
	return JSON.stringify(stats)

static func _int_fields(src: Variant, keys: Array) -> Variant:
	if typeof(src) != TYPE_DICTIONARY:
		return null
	var out := {}
	for key in keys:
		if not src.has(key) or typeof(src[key]) not in [TYPE_INT, TYPE_FLOAT]:
			return null
		out[key] = int(src[key])
	return out

static func from_json(text: String) -> Dictionary:
	var parser := JSON.new()
	if parser.parse(text) != OK:
		return empty()
	var data = parser.data
	if typeof(data) != TYPE_DICTIONARY or int(data.get("version", 0)) != VERSION:
		return empty()
	var entry_keys := ["games", "wins", "losses", "draws", "streak", "best"]
	var out := empty()
	var overall = _int_fields(data.get("overall"), entry_keys)
	var pvp = _int_fields(data.get("pvp"), ["games", "red_wins", "black_wins", "draws"])
	if overall == null or pvp == null or typeof(data.get("difficulty")) != TYPE_DICTIONARY:
		return empty()
	for diff in data["difficulty"]:
		var e = _int_fields(data["difficulty"][diff], entry_keys)
		if e == null:
			return empty()
		out["difficulty"][str(diff)] = e
	# Added after 0.8.1: older files lack it, and a bad value must not cost the player the rest.
	if data.get("near") is Dictionary:
		for diff in data["near"]:
			var left = data["near"][diff]
			if left is float and left >= 1 and left <= PIECES:
				out["near"][str(diff)] = int(left)
	out["overall"] = overall
	out["pvp"] = pvp
	return out

static func load_from(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return empty()
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return empty()
	return from_json(file.get_as_text())

static func save_to(path: String, stats: Dictionary) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(to_json(stats))
	return true
