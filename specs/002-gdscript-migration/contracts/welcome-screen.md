# Welcome Screen Contract

**Feature**: `specs/002-gdscript-migration` | **Date**: 2026-11-11

The title list is a picture. It is not part of [engine-api.md](./engine-api.md). It does not read or write match dictionaries until the player confirms a way to play. Fields are in [data-model.md](../data-model.md) under Title menu.

## What the player sees

- A full-screen dark page. The board is hidden.
- The game name, centered, above the list.
- One vertical list. A blinking marker sits on exactly one row.
- First list, in order: `Two players`, `Versus computer`.
- Second list, in order: `Casual`, `Standard`, `Challenging`, `Back`.

## Input

| Input | Result |
|-------|--------|
| Up, Down, W, or S | Move the marker one row. Past either end, the marker stays. |
| Enter or Space | Confirm the marked row. |
| Pointer click on a row | Mark that row and confirm it. |
| Esc on the strength list | Same as `Back`. |
| Esc on the title list | No match starts. The list stays. |

Confirm rules:

- `Two players` calls `new_match` with mode `pvp` and a new seed, then hides this screen and shows the board.
- `Versus computer` shows the strength list. It does not call `new_match`.
- `Casual`, `Standard`, or `Challenging` calls `new_match` with mode `pvc`, that difficulty, and a new seed, then shows the board.
- `Back` shows the title list again and does not call `new_match`.

## Leaving a match

"New match", and leaving a finished match, hides the board, drops any in-flight computer result, and shows the title list. Pieces are dealt only after the next confirm.
