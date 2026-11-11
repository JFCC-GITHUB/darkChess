# Data Model: Traditional Banqi Board Theme

**Feature**: `specs/003-banqi-board-theme` | **Date**: 2026-11-11

The match dictionary from `specs/002-gdscript-migration/data-model.md` does not change. The theme is presentation-owned. Nothing in this file is written into the board string.

## Entities

### Theme tokens

Constants in the presentation. One set for the whole window.

| Token | Value | Use |
|-------|--------|-----|
| cream | `#F4E4C4` | Board field, title page, status area, fight backdrop |
| page | `#E7D3B0` | Margin around the framed board |
| frame | `#C4A574` | Border around the 4×8 grid |
| ink | `#3A2E22` | Grid lines, body text |
| hidden | `#5E7C8A` | Face-down disc body |
| hidden-cap | `#7F9AAA` | Lighter top of a face-down disc |
| hidden-rim | `#3E5560` | Face-down rim |
| face | `#F7F3EA` | Face-up disc body |
| red | `#C4232A` | Red rim, red character, title mark |
| black | `#1C1C1C` | Black rim, black character |
| shadow | black at 25% alpha | Offset down-right under each disc |

### Piece disc

Drawn from the piece already on the square. No new stored fields.

| Piece state | Disc |
|-------------|------|
| Absent | Cream and grid only |
| `face_up` false | Blue-gray disc, no character, same for red and black |
| `face_up` true and color red | Off-white disc, red rim, red traditional character |
| `face_up` true and color black | Off-white disc, dark rim, black traditional character |

The character map stays the one already used: red 帥仕相俥傌炮兵, black 將士象車馬包卒, in the order general, advisor, elephant, chariot, horse, cannon, soldier.

### Square mark

Presentation-only. Not part of the move record.

| Mark | Drawing |
|------|---------|
| Selected | Gold rim inside the cell |
| Slide destination | Green rim inside the cell |
| Capture destination | Red rim inside the cell |
| Last action | Gold corner ticks on those squares |

The cream fill is underneath every mark. A square never takes a second wood color.

### Window surfaces

| Surface | Theme |
|---------|--------|
| Title list | Cream page, dark ink, red `>` on one row |
| Status and trays | Cream, dark ink; tray glyphs keep red or black |
| Fight | Cream backdrop; strokes in ink, red, and blue-gray |

## State transitions

None for the match. A flip changes `face_up` in the engine, and the next draw swaps a blue-gray disc for a white disc. A capture clears the square to cream and adds that glyph to the tray. Opening the title hides the board and shows the cream list. Confirming a way to play deals pieces and shows blue-gray discs.

## Invariants

- All 32 squares use the same cream. No cell fill depends on row plus column.
- Two face-down discs are indistinguishable.
- The engine dictionary, the board string, and the legal-move rules are unchanged.
