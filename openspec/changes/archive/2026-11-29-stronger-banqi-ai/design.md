# Design

## Context

`game/engine/ai.gd` (102 lines) picks a move with alpha-beta over `Match.apply_move`
on the real state. `apply_move` for a flip just sets `face_up = true` on the actual
piece, so the search sees hidden identities (it peeks). Evaluation is material only,
face-down pieces count 2. Depth is 1, 2 or 3 for casual, standard and challenging;
the budget is a fixed 500 ms passed from `main.gd` `_start_worker`, which runs the
search on a worker thread. Menu rows come from `welcome.gd` (`_STRENGTH_ROWS`,
`_DIFFICULTIES`) and names and icons from `copy.gd`. See proposal.md for motivation.

Banqi is two-player, zero-sum, with chance only at flips. Literature (Jouandeau and
Cazenave; Hsu's chance-node slides; Monte Carlo *-Minimax) says most strong programs
use expectiminimax with Star1/Star2 pruning, and the Olympiad winners include
Monte Carlo programs. No head-to-head comparison was found.

## Goals / Non-Goals

**Goals:**
- An AI that uses only public information.
- Five levels that are measurably ordered in strength.
- Responsive UI and bounded move time.

**Non-Goals:**
- No opening or endgame databases, no learned (neural) evaluation.
- No change to rules, the board, or the fight animations.
- No online or networked play.

## Decisions

**Expectiminimax with chance nodes, not Monte Carlo (first).** A flip becomes a chance
node: for each piece type still possibly face-down, weight by its count in the unseen
pool, apply the flip with that identity on a scratch copy, search, and take the
weighted average. Reasons: deterministic and repeatable, easy to test (no peeking
test: swap hidden identities and compare moves), and it reuses the existing
alpha-beta structure. Alternative: Monte Carlo tree search with playouts. Rejected as
the first step because GDScript playouts are slow and the results vary by seed;
it stays an option for the master level if self-play shows expectimax plateauing.

**Public-information view.** Add a function that builds a "determinization-free"
view: unseen pool = full piece counts (`Types.PER_SIDE` x 2 colors) minus face-up
pieces on the board minus captured pieces. The search never reads `piece["type"]`
of a face-down square; a flip on a square draws its identity from the pool. When
the pool is empty of one type its probability is zero, so no chance node branch is
wasted.

**Search skeleton.** Iterative deepening (depth 1, 2, 3 ... until the budget is
spent), always keeping the best fully searched move, with a transposition table
keyed by the encoded board (`Board.encode`) and side to move, move ordering
(captures by value, then slides toward enemies, flips last), alpha-beta on max and
min nodes, and Star1-style bounds at chance nodes when the weighted bounds allow a
cut. At chance nodes with many outcomes, only types with probability above a small
threshold are expanded at shallow remaining depth.

**Evaluation.** Sum of: material by rank, weighted by the unseen pool (a Soldier is
worth more while an enemy General is alive; a General is worth less when enemy
Soldiers remain); mobility (legal moves count difference); safety (value of own
pieces attackable next move minus enemy pieces attackable); cannon bonus when a
screened capture exists; a small value for unflipped squares owned by nobody (flip
tempo), so the AI does not rush or avoid flips blindly.

**Levels as parameters, not separate code.** Each level maps to {max depth, budget
ms, chance-branch limit, evaluation features on/off, randomness}. 入門 plays
1-ply with some random choice among near-equal moves; 休閒 depth 2 greedy; 標準
depth 3; 挑戰 deeper with the transposition table; 大師 deepest with all features
and a longer budget. Exact numbers are tuned by self-play. Alternative: only vary
depth. Rejected because depth alone is slow in GDScript and does not give a gentle
bottom level.

**Determinism.** Move order and ties use the existing stable key; the 入門 randomness
uses a seeded generator from the match seed and ply, so tests are repeatable.

**Self-play strength test.** A headless test runs seeded matches (AI vs AI at
adjacent levels, alternating colors) with a short budget and a ply cap, and asserts
the higher level wins more of the decided games. It runs a small number of games to
keep the suite fast; a longer manual script can run more.

**Menu.** Five level rows plus back. The title layout is checked at the 1280x720
minimum; if rows overflow, reduce spacing rather than add scrolling.

## Risks / Trade-offs

- [GDScript is slow, so deep search may not finish] -> iterative deepening returns
  the last completed depth; cap node counts; tune budgets by measurement.
- [Chance nodes multiply branching in the opening (up to 32 flips x 14 types)] ->
  symmetry and a probability threshold; the first moves are cheap because the board
  is all face-down.
- [Self-play results are noisy with few games] -> fixed seeds, alternate sides, and
  an assertion margin; keep the strong claims for a longer manual run.
- [Hand-tuned evaluation weights may play oddly] -> tune by self-play between
  variants; keep features switchable per level.
- [Bigger menu may not fit small windows] -> verify at the minimum window size.

## Migration Plan

Replace `choose_ai_move` internals behind the same signature, keeping `depth_for`
until the menu and tests use the new level table. Existing saved or in-progress
state uses `ai_difficulty` strings; unknown values fall back to 標準. Rollback is
reverting `ai.gd` and the menu files.

## Open Questions

- Whether the master level needs Monte Carlo search; decide after the self-play
  numbers for expectimax at its largest budget.

## Self-play results

Harness: `game/tests/selfplay.gd` (manual, `godot --headless --script res://tests/selfplay.gd -- <games> <scale> count <higher level|all> <first seed>`) and `game/tests/selfplay_test.gd` (quick, in the suite). Seeded matches, each level reads its own budget (times `scale`), colors alternate, call-counting clock (about 32 nodes per tick, so close to the real clock and independent of machine load). A game that ends drawn (150-ply cap or the 100 quiet-ply rule) is adjudicated for the side with at least 2 more pieces left, otherwise it stays a draw; draws are not counted in the percentages.

Full budgets (scale 1.0), 20 games per pair, higher level vs next lower level, no tuning needed:

| Pair | Wins (higher-lower) | Draws | Higher share of decided |
| --- | --- | --- | --- |
| casual v beginner | 15-2 | 3 | 88% |
| standard v casual | 11-4 | 5 | 73% |
| challenging v standard | 9-4 | 7 | 69% |
| master v challenging | 11-4 | 5 | 73% |

Earlier quick runs at scale 0.1 gave 12-5, 14-4, 11-2 and 8-6 (master v challenging 57% with a tenth of the budget; at full budget it is 73%). Final parameters are unchanged from `ai_levels.gd` (beginner d1/150 ms, casual d2/250 ms, standard d3/500 ms, challenging d5/1500 ms, master d8/3500 ms). Sample sizes are small, so a single pair can move by about 10 points between runs.
