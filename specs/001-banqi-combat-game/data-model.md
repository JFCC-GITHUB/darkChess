# Data Model: Chinese Dark Chess (暗棋 / Banqi)

**Feature**: `specs/001-banqi-combat-game` | **Date**: 2026-11-05

All types live in `src/engine/types.ts`. The engine treats match state as immutable: every operation returns a new state plus a result object.

## Entities

### PieceType

Enum: `General`, `Advisor`, `Elephant`, `Chariot`, `Horse`, `Cannon`, `Soldier`.

Fixed attributes per type (constant table, not stored per piece):

| Type | Notation letter | Rank | Per side | Captures ranks |
|------|-----------------|------|----------|----------------|
| General | K | 7 | 1 | 7, 6, 5, 4, 3, 2 (never 1) |
| Advisor | A | 6 | 2 | 6 and below |
| Elephant | E | 5 | 2 | 5 and below |
| Chariot | R | 4 | 2 | 4 and below |
| Horse | H | 3 | 2 | 3 and below |
| Cannon | C | 2 | 2 | any rank, but only by jumping exactly one screen |
| Soldier | S | 1 | 5 | 1 and 7 only |

### Color

Enum: `Red`, `Black`. Red serializes as uppercase notation letters, Black as lowercase.

### Piece

| Field | Type | Rules |
|-------|------|-------|
| id | string | Unique within a match, stable across moves (e.g., `R-K`, `B-S3`) |
| color | Color | Immutable |
| type | PieceType | Immutable |
| faceUp | boolean | Flips from false to true exactly once; never re-hides |
| captured | boolean | Set true on capture; captured pieces leave the board permanently |

### Square

Integer 0–31, row-major, 4 columns × 8 rows (index = row × 4 + col). Adjacency is orthogonal only: squares sharing a row or column with distance 1.

### Board

Array of 32 slots, each a `Piece` reference or empty. Invariants: exactly the standard 32-piece inventory exists across board + captured trays; each piece appears in exactly one place.

### Move (discriminated union)

- `Flip` — `{ kind: "flip", square }` — target must hold a face-down piece.
- `Slide` — `{ kind: "slide", from, to }` — own face-up piece to an orthogonally adjacent empty square (all types, including Cannon).
- `Capture` — `{ kind: "capture", from, to }` — own face-up piece capturing an adjacent face-up enemy per the rank table. A General capturing nothing of rank 1; a Soldier capturing only ranks 1 and 7.
- `CannonCapture` — `{ kind: "cannon", from, to, screen }` — Cannon captures a face-up enemy on the same row or column with exactly one intervening piece (face-up or face-down) at `screen`; the cannon lands on `to`.

### MoveRecord

A `Move` plus its resolved effects: pieces flipped, piece captured (if any), and the resulting board notation snapshot. Records are the undo log.

### MatchState

| Field | Type | Rules |
|-------|------|-------|
| board | Board | See invariants above |
| turn | Color \| null | Null until the first flip assigns colors; afterward alternates strictly |
| firstPlayerColor | Color \| null | Color revealed by the first flip; the human (or Player 1) plays this color |
| mode | "pvp" \| "pvc" | Set at match creation |
| aiDifficulty | "casual" \| "standard" \| "challenging" \| null | Required when mode is `pvc` |
| aiColor | Color \| null | The color the computer plays in `pvc` |
| history | MoveRecord[] | Append-only; undo pops |
| quietPlies | number | Increments per ply; resets to 0 on any flip or capture |
| status | MatchStatus | See transitions |
| winner | Color \| null | Set when status becomes `won` |
| rngSeed | number | Seed for the initial shuffle, so any match is reproducible |

### MatchStatus

`inProgress` → `won` | `draw`. (Animation playback is a presentation concern and is deliberately not part of engine state.)

## State Transitions

```text
newMatch(seed, mode, difficulty)
  → shuffled face-down board, turn = null, status = inProgress

flip (turn = null, first flip)
  → flipped piece's color becomes firstPlayerColor and the active turn,
    opponent receives the other color, turn passes

flip | slide | capture | cannonCapture (legal)
  → effects applied, record appended, quietPlies updated, turn passes,
    then end check:
      all 16 of a color captured        → status = won, winner = opponent
      side to move has zero legal moves → status = won, winner = opponent
      quietPlies ≥ 100                  → status = draw

resign(color)
  → status = won, winner = opposite color

undo
  → pops last record and restores its snapshot; illegal when history is empty
    (in pvc the presentation layer issues two undos to rewind both plies)

any illegal move
  → no state change; result is { ok: false, reason } — never throws
```

## Validation Rules (engine-enforced)

1. A flip requires a face-down piece on the target square and `status = inProgress`.
2. Slides and captures require a face-up piece of the active color (after colors are assigned) and an orthogonally adjacent destination.
3. Capture destinations must hold a face-up enemy piece whose rank is in the attacker's capture set.
4. Cannon captures require exactly one intervening piece and a face-up enemy target on the same row or column; a cannon can never capture an adjacent piece.
5. No move is legal when `status ≠ inProgress`.
6. The side to move is "stuck" only when no face-down pieces remain and no slide, capture, or cannon capture exists — this is a loss, not a draw.
