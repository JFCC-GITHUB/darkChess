extends RefCounted

## Strength levels of the computer opponent. Pure data: the search reads these numbers.
## `features` switch evaluation terms (see ai_eval.gd); `random` is the chance that the
## level plays a random one of its few best moves instead of the best (beginner only).

const IDS: PackedStringArray = ["beginner", "casual", "standard", "challenging", "master"]
const DEFAULT := "standard"

const _TABLE := {
	"beginner": {"depth": 1, "budget_ms": 150, "chance_limit": 3, "random": 0.35,
		"features": {"mobility": false, "safety": false, "cannon": false, "tempo": false}},
	"casual": {"depth": 2, "budget_ms": 250, "chance_limit": 4, "random": 0.0,
		"features": {"mobility": false, "safety": false, "cannon": false, "tempo": false}},
	"standard": {"depth": 3, "budget_ms": 500, "chance_limit": 5, "random": 0.0,
		"features": {"mobility": true, "safety": true, "cannon": false, "tempo": false}},
	"challenging": {"depth": 5, "budget_ms": 1500, "chance_limit": 7, "random": 0.0,
		"features": {"mobility": true, "safety": true, "cannon": true, "tempo": false}},
	"master": {"depth": 8, "budget_ms": 3500, "chance_limit": 14, "random": 0.0,
		"features": {"mobility": true, "safety": true, "cannon": true, "tempo": true}},
}

## Parameters for a level id; an unknown or empty id falls back to the standard level.
static func params(level: String) -> Dictionary:
	var key := level if _TABLE.has(level) else DEFAULT
	return (_TABLE[key] as Dictionary).duplicate(true)

static func is_level(level: String) -> bool:
	return _TABLE.has(level)
