# Quickstart: One-Script Banqi Game

**Feature**: `specs/002-gdscript-migration` | **Date**: 2026-11-09

Prove the port before deleting the TypeScript game. Rules checks come first. The window comes second.

## Prerequisites

- Godot 4.7.2 stable on `PATH` as `godot` (`godot --version`).
- This repository checked out on branch `002-gdscript-migration`.
- No network and no extra packages.

## 1. Headless rules

From the repository root, after `game/tests/run.gd` exists:

```bash
godot --headless --path game -s res://tests/run.gd
```

Expected: the process prints the number of checks and exits 0. Any failed check prints the notation, the move, and the expected reason, then the process exits 1.

The suite must include, at minimum:

- A fixed seed produces the same opening notation twice.
- Each rank captures what [data-model.md](./data-model.md) allows, and refuses what it does not, including general-versus-soldier and soldier-versus-general.
- A cannon slide onto an empty adjacent square succeeds. A cannon capture with zero or two screens fails. A cannon capture with one screen succeeds and names that screen.
- The first flip sets the human color. The computer color is the other side.
- Undo of an empty history returns null. Undo after a capture restores the `before` notation, including the captured piece.
- 100 quiet plies end in a draw. Resigning ends in a win for the other color. A click after that returns `game-over` and the same board.
- `choose_ai_move` on a midgame position returns a legal move within 500 ms.

## 2. Play

```bash
godot --path game
```

### Scenario A — two people

1. The window opens on the title list, with one marked row and no board. Move the mark with the Up and Down keys. It does not wrap past either end. Confirm "Two players" with Enter.
2. Flip a face-down piece. That color is the first player. The turn passes.
3. Select a face-up piece of the side to move. Legal squares are marked. An unmarked square does nothing.
4. Capture once. The board shows the result, then a fight. Skip it. The captured piece is in that side's tray.
5. Undo once. Only the last ply returns.
6. Resign, or play on until one side cannot move or has no pieces. The match announces the result and ignores further piece clicks.

### Scenario B — computer

1. From the title list, confirm "Versus computer", then confirm "Challenging". Choosing "Back" first returns to the title list and does not deal pieces.
2. Flip or move. Within 1.5 s the computer's piece has flipped or moved, and the board kept drawing during the wait.
3. If the computer captured, the fight starts after the piece has already moved. Skip finishes in under 0.2 s.
4. Undo once. Both the computer reply and your previous ply are gone.
5. Start a new match while a fight is on screen. The old fight is gone, the title list is back, and no pieces are dealt until a way to play is confirmed again.

### Scenario C — one language

1. Pick one behavior from spec FR-001 (a rank rule, the computer, a highlight, a fight).
2. Confirm the change would be made under `game/` in a `.gd` file.
3. Confirm `src/` and the Vitest tree are gone only after Scenarios A and B passed. Until then they may remain for comparison.

## Contracts

Do not re-specify the functions here. Call shapes are [contracts/engine-api.md](./contracts/engine-api.md). The title list is [contracts/welcome-screen.md](./contracts/welcome-screen.md). Position strings are [research.md](./research.md) Decision 6.
