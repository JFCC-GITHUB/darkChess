# Tasks

## 1. Engine: summary and stats

- [x] 1.1 `game/engine/match.gd`: set `ended_by = "resign"` in `resign()`, clear it in `undo()`, and add `summary(state)` (result, winner, moves, captured per color, end reason). Verify: new cases in `game/tests/match_test.gd` for capture-out, draw, resign, undo.
- [x] 1.2 `game/engine/stats.gd` (new): `empty()`, `record()`, `unrecord()`, `rate()`, streaks, per-difficulty and pvp counters, JSON load/save under `user://`, safe on missing or damaged file. Verify: new `game/tests/stats_test.gd` (60% example, streaks, reset, damaged file, pvp does not change personal rate).

## 2. Presentation: screens

- [x] 2.1 `game/presentation/copy.gd`: add phrases and icons for result, stats, labels, reset confirmation. Verify: `game/tests/flow_test.gd` phrase/icon counts and per-phrase icon checks pass.
- [x] 2.2 `game/presentation/result_screen.gd` (new): victory/summary overlay with rows for new match, stats, view board. Verify: `game/tests/result_screen_test.gd` (rows, keyboard, Traditional Chinese text).
- [x] 2.3 `game/presentation/stats_screen.gd` (new): overall and per-difficulty table, placeholder when empty, reset with confirmation. Verify: `game/tests/stats_screen_test.gd`.
- [x] 2.4 `game/presentation/welcome.gd`: add a `stats` title row that opens the stats screen. Verify: update title row ids in `game/tests/flow_test.gd`.

## 3. Wiring

- [x] 3.1 `game/presentation/main.gd`: replace `_maybe_result_sound()` with a single finish hook (sound, record stats once, open result screen after fights), use it from the resign path, call `unrecord` on undo of a finished match, create and connect both overlays. Verify: `game/tests/flow_test.gd` plays a match to the end, checks one record, one result screen, and undo-then-finish stays at one record.
- [x] 3.2 Run the full suite (`game/tests/run.gd`) and a manual play-through of a pvc win, loss, draw and resign. Verify: all tests pass; screens look right at 1280x720.
