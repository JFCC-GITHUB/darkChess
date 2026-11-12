# Data Model: Desktop Wide Board

**Feature**: `specs/004-desktop-wide-board` | **Date**: 2026-11-12

The match dictionary and the board string from `specs/002-gdscript-migration/data-model.md` do not change. Nothing in this file is written into the record. Colors stay the tokens in `specs/003-banqi-board-theme/data-model.md` and `game/presentation/theme.gd`.

## Entities

### Play window

Presentation only. Not a match field.

| Field | Rule |
|-------|------|
| Opening size | 1280 by 720 |
| Minimum size | 1280 by 720 |
| Growth | A larger window keeps the board on the left and the panel on the right. Both grow. The board stays the larger part. |
| Pixel size | Largest integer that fits square cells in the board area. Shapes snap to that step. |

### Wide board

A view of the existing 32 squares. The engine index is still `old_row * 4 + old_col` with eight rows of four.

| Screen | Engine index |
|--------|----------------|
| Column `c` (0 left to 7 right), row `r` (0 top to 3 bottom) | `c * 4 + r` |
| Index `i` | Column `i / 4`, row `i % 4` |

Index 0 is the top of the left column. Index 3 is the bottom of that column. Index 4 starts the next column. Index 31 is the bottom of the right column. Pieces that share an edge in the engine still share an edge on screen.

### Pixel disc

Drawn from the piece already on the square. No new stored fields. The mask is a script constant, not a picture.

| Piece state | Drawing |
|-------------|---------|
| Absent | Cream cell and grid only |
| `face_up` false | Same blue-gray pixel disc for both colors, no character |
| `face_up` true, red | Off-white pixel disc, red rim, red character |
| `face_up` true, black | Off-white pixel disc, dark rim, black character |

The character map stays red 帥仕相俥傌炮兵 and black 將士象車馬包卒, in the order general, advisor, elephant, chariot, horse, cannon, soldier.

### Square mark

Drawn after the cream fill and before the disc. The cream cell stays.

| Mark | Drawing |
|------|---------|
| Selected | Gold pixel outline |
| Slide destination | Green pixel outline |
| Capture destination | Red pixel outline |
| Last action | Short gold corner blocks |

### Side panel

Shown only while a match is on screen. Holds the lines and controls the match already has.

| Item | Notes |
|------|--------|
| Turn | Includes the unassigned turn before the first flip |
| Colors | Each player's side |
| Quiet plies | Count toward the draw |
| Result | Win or draw when the match is over; empty during play |
| Trays | Captured characters, red or black |
| Undo, Resign, New match | Existing actions |
| Fast/Skip Fight Animations | On or off. The box is drawn, not an icon |

### Fight picture

Not stored on the match. Plays over the board rectangle. The panel stays visible. Length stays 1.2 s, or 0.12 s when fast or skipped. The captured character ends at that side's tray in the panel.

## State transitions

No match transitions are added or removed. Title, deal, flip, move, capture, undo, resign, draw, and new match stay as they are. New match hides the board and the panel and returns to the title.
