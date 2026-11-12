# Implementation Plan: Desktop Wide Board

**Branch**: `004-desktop-wide-board` | **Date**: 2026-11-12 | **Spec**: [spec.md](./spec.md)

**Input**: Feature specification from `/specs/004-desktop-wide-board/spec.md`

**Note**: This template is filled in by the `/speckit-plan` command; its definition describes the execution workflow.

## Summary

Open the Banqi window at 1280×720 or larger, show the same 32 squares as 8 across and 4 down, and move the match status and buttons into a panel on the right. The written match record and the rules stay as they are. The picture is a quarter-turn of today's tall board into columns: the first line of four becomes the left column.

The whole window is pixel style, drawn in code. Frames, discs, grid, buttons, the skip box, and fight shapes are filled rectangles on an integer pixel grid. No picture file is added or shown. Words and piece characters stay text from the font Godot already provides.

## Technical Context

**Language/Version**: GDScript on Godot 4.7.2 (already installed as `godot`)

**Primary Dependencies**: The picture already in `game/presentation/`. No asset pack, font file, sprite sheet, or image importer.

**Storage**: N/A. The match dictionary and the board string do not gain a layout field or a pixel field.

**Testing**: `godot --headless --path game -s res://tests/run.gd` must exit 0. The existing suite stays the rule gate. The flow test also checks the wide window, the side panel, and the column mapping in [contracts/layout.md](./contracts/layout.md). The look is checked with [quickstart.md](./quickstart.md).

**Target Platform**: Desktop window through `./play` (`godot --path game`). Opening size 1280×720. The window may grow. It does not target a size below that.

**Project Type**: Desktop game. Presentation and window-size change on top of `specs/003-banqi-board-theme`.

**Performance Goals**: A click, a mark, and a board paint stay on the picture thread and finish within 16 ms. Pixel drawing does not start a search and does not load an image.

**Constraints**: Do not edit `game/engine/`. Do not reorder the board string. Do not add a picture, a `Texture2D`, a `Sprite2D`, a font file, a `Node3D`, a camera, or a mesh. Keep the theme colors already in `game/presentation/theme.gd`. Face-down discs stay identical. Red and Black stay distinct by rim and character.

**Scale/Scope**: One local window. Touches `game/project.godot`, `main.gd`, `board_view.gd`, `welcome.gd`, `hud.gd`, and `fights.gd`. The flow test gains the layout checks. Four fight kinds keep their 1.2 s and 0.12 s timing.

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principle | Result | Evidence |
|-----------|--------|----------|
| I. Authentic Banqi rules | PASS | The engine, the 32-square record, and the move rules stay. The wide picture is a view of the same index. |
| II. Decoupled engine and presentation | PASS | Column mapping, pixel drawing, and the side panel live in `game/presentation/`. The headless engine still returns dictionaries only. |
| III. Test-first rules | PASS | No rule changes. The existing headless suite stays the gate. The new flow checks cover the view mapping, which is presentation, not a rule bugfix. |
| IV. Readable experience | PASS | Traditional characters stay, drawn as text. Red and black stay distinct. Destination and last-move marks stay. Drawing stays on the picture thread. |
| V. Simplicity | PASS | Pixel shapes are rectangles in the scripts that already draw the window. A sprite sheet, a bitmap font image, and a 3D scene were rejected in research Decision 1. |

Post-design re-check: the same rows still pass. The layout contract is presentation-only. The match dictionary and the board string are unchanged. No picture resource is part of the design.

## Project Structure

### Documentation (this feature)

```text
specs/004-desktop-wide-board/
├── plan.md
├── research.md
├── data-model.md
├── quickstart.md
├── contracts/
│   └── layout.md
└── tasks.md             # /speckit-tasks, not this command
```

### Source Code (repository root)

```text
game/
├── project.godot                # 1280×720 window, expand, pixel snap
├── engine/                      # unchanged
├── presentation/
│   ├── theme.gd                 # existing colors; no new picture
│   ├── board_view.gd            # 8×4 pixel board, column mapping, hit test
│   ├── welcome.gd               # wide cream title, same lists
│   ├── hud.gd                   # right-hand panel, pixel skip box
│   ├── fights.gd                # pixel strokes over the board only
│   └── main.gd                  # board left, panel right, fight tray target
└── tests/
    └── flow_test.gd             # window, panel side, column mapping
```

**Structure Decision**: Keep the Godot project under `game/`. This feature changes the window size and the presentation scripts. The engine and the rule tests stay put.

## Complexity Tracking

No constitution violations.
