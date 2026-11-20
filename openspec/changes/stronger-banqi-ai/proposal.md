# Proposal

## Why

The computer opponent is weak and, worse, unfair. `game/engine/ai.gd` runs a plain
alpha-beta search over the real game state, so when it considers a flip it sees the
true identity of the face-down piece. It also scores positions by material only
(a face-down piece is just "2"), searches 1 to 3 plies within 500 ms, and offers
only three levels. Research on Chinese Dark Chess (Banqi) programs points to a
better design: search that treats each flip as a chance event over the pieces not
yet seen (expectiminimax with Star1/Star2 pruning, or Monte Carlo variants), with a
richer evaluation.

## What Changes

- The AI stops seeing face-down pieces. A flip is evaluated as a chance event over
  the pieces that could still be there (unrevealed pool = full set minus pieces
  face-up on the board and captured pieces).
- Replace the alpha-beta search with an expectiminimax search with chance nodes,
  with move ordering and pruning, a time budget per level, and an iterative
  deepening loop that always returns a legal move.
- Improve the evaluation: piece values that depend on what the opponent still has
  (for example the Soldier gains value while an enemy General lives), mobility,
  piece safety (can it be captured next move), cannon opportunities, and the value
  of keeping or spending flips.
- More levels: five instead of three. Assumption: the new levels are called
  入門, 休閒, 標準, 挑戰 and 大師 (beginner, casual, standard, challenging, master),
  with the existing three keeping their names; the two new ones sit at either end.
  Titles and icons can be changed later.
- Update the title menu so five strengths fit on screen and are selectable by
  keyboard and mouse like today.
- A way to measure strength: a headless self-play test where a higher level beats a
  lower one over many seeded games.

## Capabilities

### New Capabilities
- `computer-opponent`: how the computer plays Banqi: it sees only what a human sees,
  offers five strength levels, always answers with a legal move within its time
  budget, and plays stronger at higher levels.

### Modified Capabilities

None. `openspec/specs/` has no AI capability yet. The earlier requirement lives in
the legacy speckit spec `specs/001-banqi-combat-game` (FR-007, "at least two
difficulty tiers"), which this change exceeds without contradicting.

## Impact

- Code: `game/engine/ai.gd` (rewrite of search and evaluation),
  `game/presentation/welcome.gd` and `game/presentation/copy.gd` (five levels in the
  menu, names, icons), `game/presentation/main.gd` (per-level budget passed to the
  AI worker), possibly `game/engine/match.gd` (a function that reports the unseen
  pool).
- Tests: `game/tests/ai_test.gd` is extended (legality, determinism, no peeking,
  budget); a new self-play strength test.
- Risk: GDScript search is slow, so strength depends on node count per second; the
  per-level budgets must keep the UI responsive (the AI already runs on a worker
  thread). Higher levels may need up to a few seconds per move.
- Sources consulted: Jouandeau and Cazenave on Monte Carlo search for Chinese Dark
  Chess; Hsu's course slides on chance-node searching (Star1/Star2) for Chinese
  Dark Chess; the Monte Carlo *-Minimax Search paper; and background on
  expectiminimax. They did not give a head-to-head comparison for Banqi, so the
  final algorithm choice is settled in design.md and tested by self-play.
