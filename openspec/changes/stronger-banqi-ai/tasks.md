# Tasks

## 1. Honest information

- [x] 1.1 Add a function that computes the unseen piece pool (full set minus face-up and captured pieces) from a state; verify a unit test on a mid-game position gives the exact counts
- [x] 1.2 Add a public-information snapshot so the search never reads the identity of a face-down piece; verify a test swaps hidden identities under face-down squares and the AI picks the same move (this fails on the current AI, so write it first)

## 2. Chance-node search

- [x] 2.1 Rewrite the search in `game/engine/ai.gd` as expectiminimax with flip chance nodes weighted by the unseen pool, same `choose_ai_move` signature; verify a flip is valued by the pool and existing legality, determinism and budget tests in `ai_test.gd` pass
- [x] 2.2 Add iterative deepening that keeps the best fully searched move, plus a transposition table keyed by the encoded board and side to move; verify the AI always returns a legal move at a tiny budget and returns the same move twice with ample time
- [x] 2.3 Add move ordering and chance-node cutoffs (probability threshold, Star1-style bounds); verify a node-count test shows fewer nodes than unordered search at equal depth with the same chosen move

## 3. Evaluation

- [x] 3.1 Replace the material-only evaluation with pool-weighted material, mobility and piece safety; verify unit tests on hand-built positions (a Soldier is worth more while an enemy General lives; a hanging piece scores worse than a protected one)
- [x] 3.2 Add the cannon opportunity term and the flip-tempo term; verify positions with a screened capture score higher and the AI does not flip when a free capture exists

## 4. Five levels

- [x] 4.1 Add a level table (beginner, casual, standard, challenging, master) of depth, budget, chance-branch limit, features and randomness, with a seeded random choice for the beginner level; verify tests for each level's parameters, legality, and unknown level falling back to standard
- [x] 4.2 Pass each level's budget from `main.gd` to the AI worker; verify the move arrives within the budget plus a margin at every level and the window keeps drawing while the AI thinks
- [x] 4.3 Show five strengths in the title menu (`welcome.gd`, `copy.gd`) with names and icons, keyboard and pointer selectable; verify a flow test starts a match at each level and a screenshot at 1280x720 shows all rows

## 5. Strength check

- [x] 5.1 Add a headless self-play test: seeded games of each level against the next lower level, alternating colors, short budget and ply cap; verify the higher level wins more of the decided games for every adjacent pair
- [x] 5.2 Tune the level parameters and evaluation weights from self-play results; verify the self-play test passes with a margin and record the win counts in a short note in the design
- [ ] 5.3 Play a full match against each level by hand and check move times; verify none stalls the turn and the master level answers within its budget
