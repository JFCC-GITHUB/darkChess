# Design

## Context

Match state is a plain dictionary (`engine/match.gd`) with `status`, `winner`, `history`, `mode`, `ai_difficulty`, and `first_player_color`/`ai_color`. Resignation sets `status: won` and is not marked in the state, so a resign cannot be told from a capture-out afterwards. `main.gd` plays the win/draw sound in `_maybe_result_sound()` once per match (`result_played`), after fights end, and `_on_resign` has its own win-sound path. Overlays (`welcome.gd`, `options.gd`) are full-rect Controls with keyboard rows, cream backdrop and `Copy` phrases and icons. The title menu rows are `two_players`, `computer`, `sound_options`.

## Goals / Non-Goals

**Goals:**
- One place that fires "match finished" exactly once, used for both the result screen and stats.
- Stats logic that is pure and testable without the scene.

**Non-Goals:**
- Per-match history list, replays, online or cloud sync, export.
- Changing rules, AI, or fights.

## Decisions

1. **Pure stats module `engine/stats.gd`** (static functions on a dictionary): `empty()`, `record(stats, summary)`, `rate(entry)`, plus load/save wrapper using `ConfigFile` or JSON at `user://stats.json`. Chosen over autosave inside `main.gd` so tests need no scene. Format carries a `version` field; bad or missing file yields `empty()`.
2. **Summary from state** in `engine/match.gd` as `summary(state)`: result kind, winner, move count (`history.size()`), captured per color (from history), end reason. Resignation needs a marker: `resign()` sets `state["ended_by"] = "resign"`; `undo()` clears it with status. Other reasons are derived (`quiet-ply-limit`, no pieces, no legal moves). Alternative of tracking resign only in `main.gd` was rejected because the summary would then be wrong after any state copy.
3. **Single finish hook in `main.gd`**: extend `_maybe_result_sound()` into `_maybe_finish()`, which plays the sound, records stats, and opens the result screen once, guarded by `result_played` (already reset on undo and new match). The resign path calls the same function after its short win-sound delay. Stats are recorded at finish; the last recorded summary is kept in memory, and `_on_undo` calls `Stats.unrecord(last)` when the undone match had already finished, so undo-then-finish counts once. Recording on leaving the screen was rejected because quitting would lose the result.

4. **Player perspective**: in pvc, human color = `first_player_color` (the same rule `_on_resign` uses); outcome is win/loss/draw from that. In pvp, only red/black/draw counters change.
5. **Screens**: `result_screen.gd` and `stats_screen.gd` as full-rect overlays modeled on `options.gd` (keyboard rows, mouse, Esc closes, blinking marker). Title menu gets a `stats` row before `sound_options`. Phrases and 16x16 icons added to `copy.gd`.
6. **Overlay order**: the result screen is shown above the board but never while a fight plays; `_on_fight_finished` is the trigger, so it appears after the last duel.

## Risks / Trade-offs

- [Undo of a finished match could double count] → `unrecord` of the last entry, covered by a test.
- [Web build storage may be cleared by the browser] → accepted; the screen works with empty stats.
- [Existing tests count phrases (35) and icons (34)] → update counts in `flow_test.gd`.
- [AI-vs-human color mapping if `first_player_color` is empty] → result is only possible after the first flip, so it is set.
