# Quickstart: Desktop Wide Board

**Feature**: `specs/004-desktop-wide-board` | **Date**: 2026-11-12

## Setup

From the repo root:

```text
godot --headless --path game -s res://tests/run.gd
```

Expected: the printed check line ends in `failed 0`, and the process exits 0. The flow checks include a window at least 1280 by 720, a board wider than it is tall, a panel to the right of the board, and the column map in [layout.md](./contracts/layout.md): index 0 at the top of the left column, index 1 below it, index 4 at the top of the next column, and index 31 at the bottom of the right column.

Confirm no picture was added:

```text
find game -type f \( -name '*.png' -o -name '*.jpg' -o -name '*.webp' -o -name '*.svg' -o -name '*.bmp' \)
```

Expected: no paths.

Then:

```text
./play
```

## Scenario A: Wide pixel board

1. Confirm a way to play.
2. The window is at least 1280 by 720. Count 8 squares across and 4 down. All 32 squares are visible with the panel, and nothing scrolls.
3. The field is one cream color with a dark pixel grid and a warmer frame. Discs are blocky pixels, with a flat cap and a rim, not smooth circles.
4. All 32 opening pieces are matching blue-gray discs. None shows a character.

## Scenario B: The same record

1. Flip the top square of the left column. That is engine index 0, the first square of today's record.
2. The disc is off-white. Red writing and a red rim, or black writing and a dark rim.
3. Select a face-up piece. Empty steps and captures are pixel outlines on cream squares, not filled blocks of green or red.
4. Move. The last action has gold corner blocks. Those squares stay cream.
5. Undo. The wide picture returns to the previous squares.

## Scenario C: Side panel

1. Read the turn, the colors, and the quiet-ply count in the panel on the right. Undo, Resign, New match, and Fast/Skip Fight Animations are there. No control covers a square.
2. Capture a piece. The fight is blocky, plays over the board, leaves the panel visible, and the tray shows that character in red or black.
3. Enlarge the window. The board and the panel stay side by side, the board stays 8 by 4, and the board stays the larger part.

## Scenario D: Title

1. New match. The cream title fills the wide window. The `>` is red. The board and the panel are hidden.
2. The choices are still two players and versus computer. Nothing is dealt until confirm.

## Out of scope

Picture files, a sprite sheet, a new font file, a 3D board, online play, sound, sharing, and an analysis panel.
