# Engine API Contract

**Feature**: `specs/002-gdscript-migration` | **Date**: 2026-11-09

Public surface of `game/engine/`. Scripts extend `RefCounted`. They take dictionaries in and return dictionaries out. They do no I/O. A bad click returns a reason. Only a broken notation string or a corrupted match may raise.

Names below are the GDScript functions. Shapes are in [data-model.md](../data-model.md).

## Match lifecycle

```gdscript
func new_match(options: Dictionary) -> Dictionary
# options.seed: int, required
# options.mode: "pvp" or "pvc"
# options.ai_difficulty: "casual", "standard", or "challenging" when mode is pvc

func apply_move(state: Dictionary, move: Dictionary) -> Dictionary
# { "ok": true, "state": Dictionary, "record": Dictionary }
# { "ok": false, "reason": String }

func undo(state: Dictionary) -> Variant
# Match dictionary, or null when history is empty

func resign(state: Dictionary, color: String) -> Dictionary
```

`reason` is one of: `game-over`, `empty-square`, `already-face-up`, `not-your-piece`, `not-adjacent`, `destination-occupied`, `illegal-capture`, `cannon-needs-one-screen`, `no-target`.

## Queries

```gdscript
func legal_moves(state: Dictionary) -> Array   # empty when the match is over
func is_legal(state: Dictionary, move: Dictionary) -> bool
func side_to_move(state: Dictionary) -> Variant  # "red", "black", or null
func result(state: Dictionary) -> Dictionary
# { "kind": "in-progress" }
# { "kind": "win", "winner": "red" | "black" }
# { "kind": "draw", "reason": "quiet-ply-limit" }
```

## Computer opponent

```gdscript
func choose_ai_move(state: Dictionary, budget_ms: int = 500) -> Dictionary
```

- Same state in, same move out. Move order is fixed, not random.
- The returned move is always in `legal_moves(state)`.
- If `legal_moves` is empty, this raises. Callers check the match status first.
- The search reads the clock before each child and returns the best move already scored when `budget_ms` is spent. It does not start another branch after the deadline.
- Depth is 1 for casual, 2 for standard, 3 for challenging. The budget cuts a deeper search short.
- This function does not sleep and does not touch the scene tree. The picture waits 0.4–1.0 s, then calls it on a worker thread, then applies the move on the main thread.

## Notation

```gdscript
func encode(state: Dictionary) -> String
func decode(notation: String) -> Dictionary
```

Format: `<pieces> <hidden-mask> <turn>` as in [research.md](../research.md) Decision 6. `decode` raises on a malformed string. Round-trip: `encode(decode(s)) == s` for every `s` that `encode` returned.

`decode` fills a `pvp` match with empty history, empty colors, `quiet_plies` 0, and `in_progress`. Callers that undo must copy mode, difficulty, seed, colors, and the shortened history back onto that board, the same way the current undo does.

## What the picture does with a record

The engine does not call the picture. The picture reads the record:

| Record | Picture |
|--------|---------|
| flip | Show that piece face-up, then show the resulting board |
| slide | Move the piece, then show the resulting board |
| capture | Show the resulting board, then play melee, royal, or giant-slayer |
| cannon capture | Show the resulting board, then play artillery |
| status won or draw | Show the result after the fight, or immediately if there is no fight |

The board shows the new position without waiting for the fight. Skip ends the fight in under 0.2 s and leaves that position in place. Pointer input is ignored while a fight is playing or while the computer's worker has not returned, except skip, new match, and resign.
