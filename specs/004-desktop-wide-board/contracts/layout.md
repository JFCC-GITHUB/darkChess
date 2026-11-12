# Layout Contract

**Feature**: `specs/004-desktop-wide-board` | **Date**: 2026-11-12

What the player sees on the desktop window. This does not change [the engine contract](../../002-gdscript-migration/contracts/engine-api.md) or the colors in [the theme contract](../../003-banqi-board-theme/contracts/theme.md). Scripts in `game/engine/` are not edited. No picture file is loaded.

## Window

`game/project.godot` opens at 1280 by 720 and will not open smaller. Stretch mode is `canvas_items`. Stretch aspect is `expand`. Transforms, vertices, and controls snap to pixels. A larger window grows the board and the right-hand panel. The board remains 8 by 4 and remains the larger region.

## Board

`game/presentation/board_view.gd` draws, in this order, with filled rectangles only:

1. Page margin, one cream cell for every square, the frame, then the dark grid.
2. Marks as pixel outlines and corner blocks. They do not replace the cream.
3. Each piece as a pixel disc from the script mask: shadow, body, cap band, rim, then the character only when `face_up` is true.

Screen column `c` and row `r` are engine index `c * 4 + r`. A click emits `square_pressed` with that engine index. `square_center` uses the same mapping. The disc is not a separate button.

## Title

`game/presentation/welcome.gd` covers the whole window. The lists, the keys, and the rule that `new_match` is not called until confirm stay. The page is cream, the words are ink, and the `>` is red. The board and the side panel stay hidden.

## Side panel

`game/presentation/hud.gd` sits to the right of the board during a match. It shows turn, colors, quiet plies, the result, both trays, Undo, Resign, New match, and Fast/Skip Fight Animations. Buttons are cream with a square dark rim and dark text. The skip control is a drawn square, filled when on. Tray characters stay red or black.

## Fights

`game/presentation/fights.gd` keeps melee, artillery, royal, and giant-slayer. A full fight lasts 1.2 s. A fast or skipped fight ends in 0.12 s. Strokes are pixel blocks in cream, ink, blue-gray, and red, drawn over the board rectangle. The panel is not covered. The captured glyph travels to that side's tray in the panel.

## What does not change

`new_match`, `apply_move`, `undo`, `resign`, `legal_moves`, `choose_ai_move`, `encode`, and `decode` keep their current dictionaries. A layout value is not an argument. The board string keeps today's order.
