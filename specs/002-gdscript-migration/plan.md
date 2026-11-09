# Implementation Plan: One-Script Banqi Game

**Branch**: `002-gdscript-migration` | **Date**: 2026-11-09 | **Spec**: [spec.md](./spec.md)

**Input**: Feature specification from `specs/002-gdscript-migration/spec.md`

## Summary

Rebuild the current Chinese Dark Chess match so rules, the computer opponent, the board, and the four fight scenes all live in GDScript. The player gets the same match as `specs/001-banqi-combat-game`. Godot 4.7 draws the board. A plain rules module, with no scene nodes, stays checkable in a windowless run. The TypeScript and PixiJS program is deleted only after those checks and the quickstart play-through pass.

## Technical Context

**Language/Version**: GDScript on Godot 4.7.2 stable (already installed as `godot` 4.7.2.stable)

**Primary Dependencies**: Godot only. No asset packs, no test plugin, no second language in the new game.

**Storage**: None. One match lives in memory. The opening shuffle is fixed by an integer seed.

**Testing**: `godot --headless --path game -s res://tests/run.gd`. A small runner in the project calls the rules module and prints failures. It does not open a window.

**Target Platform**: Desktop, mouse and touch, one local player or two people on one device. Linux first, because that is the machine this repo is built on.

**Project Type**: Desktop game. The Godot project sits in `game/` until the old browser game is removed.

**Performance Goals**: Piece select and destination marks land on the next frame (60 FPS target). Computer reply, pause plus search, finishes within 1.5 s while the board keeps drawing. Each fight lasts at most 1.2 s, or under 0.2 s when skipped.

**Constraints**: Offline. Illegal clicks return a reason and leave the board unchanged. Rules code must not reference nodes, the viewport, or input. The old notation string must round-trip so existing positions stay reproducible.

**Scale/Scope**: One match at a time, 32 pieces, four screens of flow (mode pick, board, fight overlay, result). Port the behaviors in `specs/001-banqi-combat-game`, then delete that implementation.

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principle | Status | Notes |
|-----------|--------|-------|
| I. Deterministic, authentic rules engine | PASS (scoped) | Same Banqi rules as the approved 001 spec. Xiangqi 9×10 is out of scope; see Complexity Tracking. |
| II. Decoupled engine and presentation | PASS | `game/engine/` extends `RefCounted` only. `game/presentation/` is the only code that uses nodes. |
| III. Test-first engine verification | PASS | Headless runner covers ranks, cannon screen, first-flip color, undo, draw at 100 quiet plies, and resignation before presentation work. |
| IV. Responsive, readable experience | PASS | Search runs off the picture thread with a hard stop. Red and Black stay distinct. Fights are skippable. |
| V. Simplicity and incremental delivery | PASS | Order: rules and tests, pass-and-play, computer, fights, then delete the old program. No test framework. |
| Board notation and undo safety | PASS | Same `<pieces> <hidden-mask> <turn>` string as 001. Undo restores that snapshot. |
| Zero-crash guarantee | PASS | Illegal moves return `{ ok: false, reason }` and never raise. |

Post-design re-check: the same rows still pass. Contracts keep the rules free of nodes, and the quickstart runs the headless suite before anyone opens a window.

## Project Structure

### Documentation (this feature)

```text
specs/002-gdscript-migration/
├── plan.md
├── research.md
├── data-model.md
├── quickstart.md
├── contracts/
│   └── engine-api.md
└── tasks.md             # /speckit-tasks, not created here
```

### Source Code (repository root)

```text
game/
├── project.godot
├── engine/
│   ├── types.gd         # Piece, move, match dictionaries and constants
│   ├── rules.gd         # Rank table, adjacency, cannon screen
│   ├── board.gd         # 4×8 grid, shuffle, encode/decode
│   ├── match.gd         # new_match, apply_move, undo, resign, legal_moves
│   └── ai.gd            # choose_ai_move, depth by difficulty, deadline
├── presentation/
│   ├── main.gd          # Input, pacing timer, thread handoff, undo policy
│   ├── board_view.gd    # Squares, pieces, highlights, trays
│   ├── hud.gd           # Mode, difficulty, turn, quiet plies, result
│   └── fights.gd        # Melee, Artillery, Royal, GiantSlayer
├── scenes/
│   └── main.tscn
└── tests/
    └── run.gd           # Headless assertions, exit code 0 or 1

# Removed after quickstart passes:
src/                     # TypeScript engine and PixiJS view
tests/                   # Vitest
index.html
package.json
package-lock.json
tsconfig.json
vite.config.ts
dist/
```

**Structure Decision**: One Godot project under `game/`. The rules module does not import `presentation/`. The old tree stays in place so the current game can still be compared, and it is deleted in the last slice. Specs for 001 stay; only the program is retired.

## Complexity Tracking

> Constitution Check deviations that require justification

| Violation | Why Needed | Simpler Alternative Rejected Because |
|-----------|------------|-------------------------------------|
| Principle I names Xiangqi (9×10, palace, river, check). This plan ports Banqi (4×8, hidden pieces). | `specs/002-gdscript-migration/spec.md` preserves the already accepted Banqi game. The constitution was written before that variant was chosen. | Building 9×10 Xiangqi would drop the match the requester asked to move. The principle's demand — authentic rules, same seed, same moves, same result — is met by the Banqi module and its headless tests. |
| Technical standard asks for Xiangqi FEN. This plan keeps the 001 Banqi string. | FEN cannot store a 4×8 board or face-down pieces. Tests and undo already use `<pieces> <hidden-mask> <turn>`. | Inventing a second notation would break round-trip checks against the current game. |
