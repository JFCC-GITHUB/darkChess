# Data Model: Taiwan Menu and Icons

**Feature**: `specs/005-taiwan-menu-icons` | **Date**: 2026-11-19

The match dictionary and the board string do not change. Nothing in this file is written into the record. Colors stay the tokens in `game/presentation/theme.gd`.

## Entities

### Phrase

Presentation only. Not a match field.

| Field | Rule |
|-------|------|
| Words | One Traditional Chinese phrase from the spec list |
| Replaces | The English words that must no longer appear on the title or the panel |
| Place | Title row, or one side-panel line or control |
| Icon | One icon id, or none for 暗棋 |

The title uses six row phrases. The panel builds the turn, the side line, the tray captions, the quiet count, the result, and the four controls from the same table. Engine values `red`, `black`, and an empty turn become 紅方, 黑方, and 尚未分邊 only at display time.

### Pixel icon

Not stored on the match. A script constant named by the icon id.

| Field | Rule |
|-------|------|
| Id | Stable name shared with one phrase. 暗棋 has none |
| Mask | 16 by 16. A marked cell is filled. An empty cell is not drawn |
| Colors | Ink, red, black, or blue-gray from the theme. No new color |
| Place | A square to the left of that phrase's words, inside the title or the panel |
| Missing mask | Draw nothing. The words and the control stay |

Two ids must not share the same mask. The icon ignores the mouse.

### Ornament

Not stored on the match. Not a control.

| Field | Rule |
|-------|------|
| Place | Four corners of the title page, and four corners of the side panel |
| Drawing | Pixel blocks in ink and red |
| Limit | Inside that control's margin. Does not cover words, the red `>`, or a board square |

### Display map

A pure function from the match values the panel already reads.

| Engine value | Shown |
|--------------|--------|
| turn empty | 尚未分邊 |
| turn or winner `red` | 紅方 |
| turn or winner `black` | 黑方 |
| mode `pvp` | 紅方對黑方 |
| mode `pvc` before the first flip | 你：尚未分邊 and 對手：尚未分邊 |
| mode `pvc` after a red first flip | 你：紅方 and 對手：黑方 |
| mode `pvc` after a black first flip | 你：黑方 and 對手：紅方 |
| status `won` | 紅方勝 or 黑方勝 |
| status `draw` | 和棋 |
| status `in_progress` | no result line |
| difficulty `casual`, `standard`, `challenging` | still the values passed on confirm. The rows show 休閒, 標準, and 挑戰 |

## State transitions

No match transitions are added or removed. Title, deal, flip, move, capture, undo, resign, draw, and new match stay as they are. The words on the screen follow the match. They do not drive it.
