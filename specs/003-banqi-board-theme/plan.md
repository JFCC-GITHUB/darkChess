# Implementation Plan: Traditional Banqi Board Theme

**Branch**: `003-banqi-board-theme` | **Date**: 2026-11-11 | **Spec**: [spec.md](./spec.md)

**Input**: Feature specification from `/specs/003-banqi-board-theme/spec.md`

**Note**: This template is filled in by the `/speckit-plan` command; its definition describes the execution workflow.

## Summary

Restyle the existing Banqi window so it matches the reference picture: one cream field, a dark line grid, a warmer frame, blue-gray face-down discs, and off-white face-up discs with red or black writing. The title, status area, trays, and fights use that same palette. Marks stay as rims, not filled checker squares.

The depth is 2.5D. Discs are drawn in the current flat picture with a shadow, a shaded body, and a rim, viewed straight from above. There is no 3D scene, camera, or imported mesh. Rules, the match dictionary, and the headless suite stay as they are.

## Technical Context

**Language/Version**: GDScript on Godot 4.7.2 (already installed as `godot`)

**Primary Dependencies**: The Godot picture already in `game/presentation/`. No new plugin, asset pack, or 3D renderer.

**Storage**: N/A. Theme colors are constants in the presentation scripts. The match dictionary does not gain a theme field.

**Testing**: Existing `godot --headless --path game -s res://tests/run.gd` must still exit 0. The new look is checked in a window with [quickstart.md](./quickstart.md).

**Target Platform**: Desktop window, the same `./play` launcher (`godot --path game`).

**Project Type**: Desktop game. Presentation-only change on top of `specs/002-gdscript-migration`.

**Performance Goals**: Selecting a piece, drawing marks, and painting the board stay on the next frame, within 16 ms. Drawing 32 shaded discs does not start a search and does not block the picture thread.

**Constraints**: Do not edit `game/engine/`. Do not alternate square colors. Do not add a `Node3D` board, a camera, or imported art. Face-down discs stay identical. Red and Black stay distinct by rim and character color.

**Scale/Scope**: One local window. Touches `board_view.gd`, `welcome.gd`, `hud.gd`, `fights.gd`. `main.gd` only if a color constant is passed through. Four fight kinds keep their shapes and their 1.2 s / under 0.2 s timing.

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principle | Result | Evidence |
|-----------|--------|----------|
| I. Authentic Banqi rules | PASS | No rule, notation, or match-field change. `game/engine/` is out of scope. |
| II. Decoupled engine and presentation | PASS | Colors and disc drawing live in `game/presentation/`. The headless engine still returns dictionaries only. |
| III. Test-first rules | PASS | This feature does not change a rule. The existing headless suite stays the gate. A visual change is not a rule bugfix, so no new failing rule test is required. |
| IV. Readable experience | PASS | Traditional characters remain. Red ink versus black ink remains. Destination and last-move marks remain, drawn as rims so the cream field stays one color. Drawing stays on the picture thread and does not run the search. |
| V. Simplicity | PASS | 2.5D is painted thickness on the current 2D board. A 3D scene was rejected in research Decision 1. |

Post-design re-check: the same rows still pass. The theme contract is presentation-only. The match dictionary is unchanged.

## Project Structure

### Documentation (this feature)

```text
specs/003-banqi-board-theme/
├── plan.md
├── research.md
├── data-model.md
├── quickstart.md
├── contracts/
│   └── theme.md
└── tasks.md             # /speckit-tasks, not this command
```

### Source Code (repository root)

```text
game/
├── engine/                      # unchanged
├── presentation/
│   ├── board_view.gd            # cream field, grid, frame, 2.5D discs, rim marks
│   ├── welcome.gd               # cream page, dark ink, red mark
│   ├── hud.gd                   # cream status, dark ink, red/black tray characters
│   ├── fights.gd                # same four fights, cream/ink/blue-gray/red palette
│   └── main.gd                  # layout only; no new theme state
└── tests/                       # existing suite must stay green
```

**Structure Decision**: Keep the Godot project under `game/`. The theme is a drawing change in the four presentation scripts. The engine and the test runner stay put.

## Complexity Tracking

> No constitution violation. A 3D board is not required, so it is not tracked here.
