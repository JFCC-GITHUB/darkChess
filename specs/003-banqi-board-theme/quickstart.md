# Quickstart: Traditional Banqi Board Theme

**Feature**: `specs/003-banqi-board-theme` | **Date**: 2026-11-11

## Setup

From the repo root:

```text
godot --headless --path game -s res://tests/run.gd
```

Expected: the printed check line ends in `failed 0`, and the process exits 0. This feature does not change rules, so a failure here is a regression in the existing suite.

Then:

```text
./play
```

## Scenario A: Opening board

1. Confirm a way to play.
2. The board is one cream field with dark lines and a warmer frame. No square is a second wood color.
3. All 32 pieces are matching blue-gray discs with a shadow and a lighter top. None shows a character.

## Scenario B: Flip and marks

1. Flip one piece. It becomes an off-white disc. Red writing and a red rim, or black writing and a dark rim.
2. Select a face-up piece. Empty steps and captures are rims inside cream squares, not filled green or red squares.
3. Move. The last action is marked with gold ticks. Those squares stay cream.

## Scenario C: Whole window

1. Return to the title. The page is cream, the words are dark, and the `>` is red. The board is hidden until the next confirm.
2. Capture a piece. The fight uses cream, ink, blue-gray, and red, and the tray shows that piece's character in red or black.
3. The status area is cream, not a dark-gray panel.

## Out of scope

Do not expect a 3D camera or a tilted board. The thickness is the disc shading described in [research.md](./research.md) Decision 1.
