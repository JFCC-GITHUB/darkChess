# Proposal

## Why

A finished match ends with only a status line (勝/和) and a sound. There is no moment of victory and no record across matches, so a player cannot see how they are doing over time.

## What Changes

- Show a victory screen when a match ends (win, loss, or draw), with a short summary of that match: result, winner, moves played, pieces captured by each side, and how it ended (capture-out, no legal moves, quiet-ply draw, or resignation).
- Record each finished match in a local stats record that survives restarts (desktop and web builds).
- Add a stats screen, reachable from the title menu and from the victory screen, showing games played, wins, losses, draws, win rate, and current and best win streak, overall and per computer difficulty.
- Add Traditional Chinese phrases and pixel icons for the new screens.
- The existing board, rules, undo, resign and new-match flow stay as they are.

Assumptions (can be revised before apply):
- "The player" means the human in a computer match. Two-player matches are listed as games played and as red/black/draw counts, not as a personal win rate.
- Resigning counts as a loss. A match abandoned by returning to the title screen before it ends is not counted.
- Stats are stored on this device only; no account or network.

## Capabilities

### New Capabilities
- `match-results`: the victory/summary screen shown when a match ends.
- `player-stats`: recording finished matches and showing win rate and status on a stats screen.

### Modified Capabilities

## Impact

- `game/engine/`: new pure stats module (record and compute rates); small helper to build a match summary from state.
- `game/presentation/`: new result and stats overlays; changes to `main.gd` (open result on match end, record once), `welcome.gd` (title row for stats), `copy.gd` (phrases and icons).
- `game/tests/`: new tests; `flow_test.gd` phrase and icon counts change.
- Storage: one file under `user://`.
