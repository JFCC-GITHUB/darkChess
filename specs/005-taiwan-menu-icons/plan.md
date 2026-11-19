# Implementation Plan: Taiwan Menu and Icons

**Branch**: `005-taiwan-menu-icons` | **Date**: 2026-11-19 | **Spec**: [spec.md](./spec.md)

**Input**: Feature specification from `/specs/005-taiwan-menu-icons/spec.md`

**Note**: This template is filled in by the `/speckit-plan` command; its definition describes the execution workflow.

## Summary

Replace the English title rows and match-panel words with the 27 Traditional Chinese phrases in the spec, and draw a distinct 16×16 pixel icon beside each phrase except 暗棋. Add a small corner ornament on the title page and on the side panel, using the colors already in the theme. The match dictionary, the board string, the wide 8×4 board, the discs, and the rules stay as they are.

Icons are filled rectangles from script masks, the same drawing path as the discs. No picture file is added.

## Technical Context

**Language/Version**: GDScript on Godot 4.7.2 (already installed as `godot`)

**Primary Dependencies**: The presentation scripts already in `game/presentation/`. No asset pack, font file, or image importer.

**Storage**: N/A. Phrases and icon masks are script constants. The match dictionary and the board string do not gain a language field or an icon field.

**Testing**: `godot --headless --path game -s res://tests/run.gd` must exit 0. The existing suite stays the rule gate. The flow test also checks the Traditional Chinese title rows and the match-panel phrases in [contracts/phrases.md](./contracts/phrases.md).

**Target Platform**: Desktop window, the same 1280×720 opening size as the wide-board feature.

**Project Type**: Desktop game. This feature changes player-facing words and draws icons in the presentation scripts.

**Performance Goals**: Icon and ornament drawing stays on the picture thread and inside the existing 16 ms frame. A 16×16 mask is a few dozen rectangles.

**Constraints**: Do not edit `game/engine/`. Engine color and mode values stay `red`, `black`, `pvp`, `pvc`, `casual`, `standard`, and `challenging`. Translation happens only where the words are shown. A missing icon mask draws nothing and leaves the words in place. No second language control.

**Scale/Scope**: 27 phrases, 26 icons, two ornaments. One title page and one side panel.

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principle | Result | Evidence |
|-----------|--------|----------|
| I. Authentic Banqi rules | PASS | No rule, piece, or board-string change. Display words are not part of the record. |
| II. Decoupled engine and presentation | PASS | The phrase table, icon masks, and ornament live in `game/presentation/`. The engine still returns the same dictionaries. |
| III. Test-first rules | PASS | No rule changes. The headless suite stays the gate. New flow checks cover visible phrases, which is presentation, not a rule bugfix. |
| IV. Readable experience | PASS | Piece characters stay the traditional glyphs. Icons sit beside the words and do not cover a square. Drawing stays on the picture thread. |
| V. Simplicity | PASS | Icons are rectangle masks in one presentation script. A picture file, a sprite sheet, and a second palette were rejected in research Decision 1. |

Post-design re-check: the same rows still pass. The phrase contract is presentation-only. The match dictionary and the board string are unchanged. No picture file is part of the design.

## Project Structure

### Documentation (this feature)

```text
specs/005-taiwan-menu-icons/
├── plan.md
├── research.md
├── data-model.md
├── quickstart.md
├── contracts/
│   └── phrases.md
└── tasks.md             # /speckit-tasks, not this command
```

### Source Code (repository root)

```text
game/
├── engine/                      # unchanged
├── presentation/
│   ├── theme.gd                 # existing colors; no new palette
│   ├── copy.gd                  # phrase table, color words, icon masks, draw helper
│   ├── welcome.gd               # Traditional Chinese rows, icon beside each row, corner ornament
│   ├── hud.gd                   # Traditional Chinese panel, icon beside each phrase, corner ornament
│   ├── board_view.gd            # unchanged
│   ├── fights.gd                # unchanged
│   └── main.gd                  # unchanged; still passes engine color values through
└── tests/
    └── flow_test.gd             # title rows and panel phrases
```

**Structure Decision**: Keep the Godot project under `game/`. This feature adds one presentation script for the words and the icons, and edits the title and the side panel. The engine, the board picture, and the fights stay put.

## Complexity Tracking

No constitution violations.
