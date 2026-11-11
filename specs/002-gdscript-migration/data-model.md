# Data Model: One-Script Banqi Game

**Feature**: `specs/002-gdscript-migration` | **Date**: 2026-11-09

Rules data lives in dictionaries and constants inside `game/engine/`. Presentation reads those dictionaries and does not invent a second match record. The shapes match `specs/001-banqi-combat-game/data-model.md` so a position encoded today still decodes after the port.

## Entities

### Piece type

`general`, `advisor`, `elephant`, `chariot`, `horse`, `cannon`, `soldier`.

| Type | Letter | Rank | Per side | Captures |
|------|--------|------|----------|----------|
| general | K | 7 | 1 | ranks 7–2, never a soldier |
| advisor | A | 6 | 2 | rank 6 and below |
| elephant | E | 5 | 2 | rank 5 and below |
| chariot | R | 4 | 2 | rank 4 and below |
| horse | H | 3 | 2 | rank 3 and below |
| cannon | C | 2 | 2 | any rank, only by jumping exactly one screen |
| soldier | S | 1 | 5 | soldier and general only |

Equal ranks may capture each other. The attacker occupies the square.

### Color

`red` or `black`. In the notation string, Red is an upper-case letter and Black is lower-case.

### Piece

| Field | Rules |
|-------|--------|
| id | Stable for the match. `R-K` or `B-S3` style. One id per piece. |
| color | Never changes. |
| type | Never changes. |
| face_up | Becomes true on flip and never returns to false. |
| captured | True when the piece leaves the board. It does not return. |

### Square

Integer 0–31. Row-major, 4 columns by 8 rows. `index = row * 4 + col`. A step is one square orthogonally. Diagonal steps are illegal.

### Board

32 slots. Each slot is a piece dictionary or empty. Across the board and the captured pieces there are exactly 32 pieces, with the counts in the table above. Each id appears once.

### Move

One of:

- Flip: `{ "kind": "flip", "square": int }` on a face-down piece.
- Slide: `{ "kind": "slide", "from": int, "to": int }` own face-up piece onto an adjacent empty square. Cannon slides this way too.
- Capture: `{ "kind": "capture", "from": int, "to": int }` adjacent face-up enemy, legal by the rank table.
- Cannon: `{ "kind": "cannon", "from": int, "to": int, "screen": int }` same row or column, exactly one piece between `from` and `to`, enemy face-up on `to`. The screen piece may be face-down.

### Move record

The move, the captured piece or empty, the fight kind or empty, and `before`: the notation of the position before the ply. Undo restores `before`.

Fight kind is `melee`, `artillery`, `royal`, or `giant-slayer`. It is empty on flip and slide. Artillery is a cannon capture. Royal is a general capture that is not artillery. Giant-slayer is a soldier capturing a general. Every other capture is melee.

### Match

| Field | Rules |
|-------|--------|
| board | See board invariants. |
| turn | `red`, `black`, or empty until the first flip. Then it alternates. |
| first_player_color | Color of the first flipped piece. Empty before that. |
| mode | `pvp` or `pvc`. Set when the match is created. |
| ai_difficulty | `casual`, `standard`, or `challenging` for `pvc`. Empty for `pvp`. |
| ai_color | The computer's color in `pvc`, the opposite of `first_player_color`. Empty before the first flip and in `pvp`. |
| history | Records in play order. Undo removes the last one. |
| quiet_plies | Counts plies since the last flip or capture. A slide increments it. Flip or capture sets it to 0. |
| status | `in_progress`, `won`, or `draw`. |
| winner | Set only when status is `won`. |
| rng_seed | Integer that fixes the opening shuffle. |

The fight playing on screen is not a match field. The picture owns that.

### Title menu

Owned by the picture, not stored in the match and not written by `encode`.

| Field | Rules |
|-------|--------|
| list | `title` or `strength`. |
| index | Integer. On `title`, 0 is two players and 1 is versus computer. On `strength`, 0 casual, 1 standard, 2 challenging, 3 back. |
| visible | True from launch until a way to play is confirmed, and again when the player asks for a new match or leaves a finished match. |

Moving past either end leaves `index` on that end. Confirm on `title` index 0 calls `new_match` with mode `pvp` and hides the menu. Confirm on `title` index 1 switches `list` to `strength` and sets `index` to 0. Confirm on strength 0–2 calls `new_match` with mode `pvc` and that difficulty. Confirm on back, or Esc on the strength list, returns to `title` without calling `new_match`.

### Rejection reason

`game-over`, `empty-square`, `already-face-up`, `not-your-piece`, `not-adjacent`, `destination-occupied`, `illegal-capture`, `cannon-needs-one-screen`, `no-target`.

Malformed notation is a programmer error and may raise. A player's click must not.

## State transitions

```text
new_match(seed, mode, difficulty)
  → 32 face-down pieces, turn empty, status in_progress

first flip
  → that piece's color is first_player_color and becomes the side that just moved
  → turn passes to the other color
  → in pvc, ai_color is the other color

later legal flip, slide, capture, or cannon
  → record appended, quiet_plies updated, turn passes
  → then:
      16 of one color captured     → won, winner is the other color
      side to move has no action   → won, winner is the other color
      quiet_plies ≥ 100            → draw

resign(color)
  → won, winner is the other color

undo
  → restore the last record's before-notation
  → empty history returns empty (no change)
  → pvc undo of two plies is two undos from the picture, not a special engine operation
```

Opening a new match drops the previous match, including a fight in progress or a computer search still running. The picture discards that search's result if the match id changed.

## Invariants

- `encode(decode(s)) == s` for every string `encode` produced.
- `apply_move` on an illegal move returns the same board the caller passed.
- `choose_ai_move` returns a member of `legal_moves` whenever that list is not empty.
- The same match seed and the same move list produce the same notation after every ply.
