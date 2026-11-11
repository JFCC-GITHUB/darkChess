# Theme Contract

**Feature**: `specs/003-banqi-board-theme` | **Date**: 2026-11-11

What the player sees. This does not change [the engine contract](../../002-gdscript-migration/contracts/engine-api.md). Scripts in `game/engine/` are not edited. Colors are the tokens in [data-model.md](../data-model.md).

## Board

`game/presentation/board_view.gd` draws, in this order:

1. The page margin, then the cream field, then the warmer frame, then the dark grid. One fill for every square.
2. Marks as rims and corner ticks. They do not replace the cream.
3. Each piece as a 2.5D disc: shadow, shaded body, rim, then the character if it is face up.

The view is straight down. Disc thickness is paint. There is no 3D node and no camera.

A click still hits the square under the pointer and emits `square_pressed`. The disc is not a separate button.

## Title

`game/presentation/welcome.gd` keeps the lists, the keys, and the rule that `new_match` is not called until confirm. The page becomes cream, the words become dark ink, and the `>` becomes red.

## Status

`game/presentation/hud.gd` shows turn, colors, trays, quiet plies, Undo, Resign, New match, and Fast/Skip Fight Animations on cream with dark ink. Buttons are cream with a dark rim. Tray characters stay red or black.

## Fights

`game/presentation/fights.gd` keeps melee, artillery, royal, and giant-slayer, the 1.2 s length, and the under-0.2 s fast or skipped end. Strokes and the backdrop use cream, ink, blue-gray, and red. The captured glyph still travels to the tray.

## What does not change

`new_match`, `apply_move`, `undo`, `resign`, `legal_moves`, `choose_ai_move`, `encode`, and `decode` keep their current dictionaries. A theme value is not an argument.
