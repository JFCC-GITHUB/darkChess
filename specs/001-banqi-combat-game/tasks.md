---
description: "Task list for Chinese Dark Chess (暗棋 / Banqi) with fight animations"
---

# Tasks: Chinese Dark Chess (暗棋 / Banqi) with Fancy Fight Animations

**Input**: Design documents from `/specs/001-banqi-combat-game/`

**Prerequisites**: plan.md, spec.md, research.md, data-model.md, contracts/engine-api.md, quickstart.md

**Tests**: Included. Constitution III and plan.md require a Vitest suite for every rank interaction, cannon screen rule, stalemate, and draw before UI work. Write each listed test so it fails, then implement the task it names.

**Organization**: Tasks are grouped by user story so each story can be implemented and tested on its own.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Can run in parallel (different files, no dependencies)
- **[Story]**: Which user story this task belongs to (e.g., US1, US2, US3)

## Path Conventions

Single project at the repository root: `src/engine/`, `src/presentation/`, `tests/unit/`, `tests/integration/`.

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: TypeScript + Vite + Vitest + PixiJS project skeleton from plan.md

- [X] T001 Create `package.json` with TypeScript 5.x, Vite 6, Vitest, and PixiJS v8, plus `npm test` and `npm run dev` scripts from `specs/001-banqi-combat-game/quickstart.md`
- [X] T002 Add strict `tsconfig.json` (Node.js 22 target) and `vite.config.ts` with the Vitest Node environment so `src/engine/` runs without a browser
- [X] T003 [P] Add `index.html`, `src/main.ts`, and `src/style.css` as the Vite entry that mounts a full-viewport board container

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Immutable headless engine types, rank table, board, and notation. No user story starts before this checkpoint.

**⚠️ CRITICAL**: No user story work can begin until this phase is complete

- [X] T004 Add failing rank-table tests in `tests/unit/rules.test.ts` quoting data-model.md: General rank 7 captures 7, 6, 5, 4, 3, 2 and never 1; Advisor rank 6 captures 6 and below; Elephant rank 5 captures 5 and below; Chariot rank 4 captures 4 and below; Horse rank 3 captures 3 and below; Soldier rank 1 captures 1 and 7 only; Cannon rank 2 captures any rank only with exactly one screen
- [X] T005 [P] Add failing inventory and notation tests in `tests/unit/board.test.ts`: 32 pieces (per side 1 General, 2 Advisor, 2 Elephant, 2 Chariot, 2 Horse, 2 Cannon, 5 Soldier), squares 0–31 row-major with index = row × 4 + col, and `encode(decode(s)) === s` for the research.md format `<pieces> <hidden-mask> <turn>` (`K A E R H C S`, upper Red, lower Black, `*` empty, mask of `1`/`0`)
- [X] T006 Define `PieceType`, `Color`, `Piece`, `Square`, `Board`, `Move`, `MoveRecord`, `MatchState`, and `MatchStatus` in `src/engine/types.ts` with the field rules in `specs/001-banqi-combat-game/data-model.md` (piece `id` stable such as `R-K` / `B-S3`; `faceUp` flips false→true once and never re-hides; `captured` is permanent; `turn` is null until the first flip; `quietPlies` resets to 0 on flip or capture; `aiDifficulty` is required when `mode` is `pvc`)
- [X] T007 Implement `canCapture` and orthogonal adjacency in `src/engine/rules.ts` so `tests/unit/rules.test.ts` passes
- [X] T008 Implement seeded shuffle, the 32-piece invariant (each piece in exactly one of board or captured tray), and `encode`/`decode` in `src/engine/board.ts` so `tests/unit/board.test.ts` passes. `decode` throws on malformed input; `newMatch` uses `rngSeed` so the shuffle is reproducible
- [X] T009 Implement `newMatch`, `applyMove`, `legalMoves`, `isLegal`, `sideToMove`, `result`, `undo`, and `resign` in `src/engine/match.ts` per `specs/001-banqi-combat-game/contracts/engine-api.md`. Illegal input returns `{ ok: false, reason }` and never throws. `RejectionReason` is `"game-over" | "empty-square" | "already-face-up" | "not-your-piece" | "not-adjacent" | "destination-occupied" | "illegal-capture" | "cannon-needs-one-screen" | "no-target"`. `undo` returns null when history is empty. `resign(color)` sets status `won` and winner to the opposite color

**Checkpoint**: Engine types, rules, board, and notation are green under Vitest. Presentation does not import into `src/engine/`.

---

## Phase 3: User Story 1 - Two-Player Local Dark Chess Match (Priority: P1) 🎯 MVP

**Goal**: Pass-and-play Banqi on one device: first flip assigns colors, legal slides and captures, illegal moves rejected, victory and draw detected, one-ply undo, HUD.

**Independent Test**: Start Player vs. Player, flip the first piece to assign colors, play legal moves and rank captures, confirm illegal clicks leave the board unchanged, and reach a victory or draw screen (quickstart.md Scenario 2, engine checks in Scenario 1).

### Tests for User Story 1

- [X] T010 [P] [US1] Add failing match tests in `tests/unit/match.test.ts` for first-flip color assignment (revealed color becomes `firstPlayerColor` and the side that just flipped, opponent gets the other color, turn passes), adjacent slide to an empty square for every type including Cannon, equal-rank capture (attacker occupies the square and survives), Soldier captures General, General cannot capture Soldier, Cannon capture with exactly one face-up or face-down screen, adjacent Cannon capture rejected, and `{ ok: false }` with unchanged state for the `RejectionReason` values
- [X] T011 [P] [US1] Add a failing scripted game in `tests/integration/full-match.test.ts`: all 16 of one color captured yields `{ kind: "win", winner }` for the opponent; zero legal moves after every piece is face-up yields `win` for the opponent; `quietPlies` reaching 100 without a flip or capture yields `{ kind: "draw", reason: "quiet-ply-limit" }`

### Implementation for User Story 1

- [X] T012 [US1] Finish turn flow and end checks in `src/engine/match.ts` so T010 and T011 pass: status stays `inProgress` until all 16 of a color are captured, the side to move has zero legal moves (no face-down pieces and no slide, capture, or cannon capture), or `quietPlies ≥ 100`
- [X] T013 [P] [US1] Render the 4×8 board, face-down backs, face-up traditional characters, and Red vs Black colors in `src/presentation/board-view.ts` using PixiJS v8 only (no engine imports of PixiJS)
- [X] T014 [P] [US1] Render turn indicator, assigned colors, both captured trays, last-move highlight, and the consecutive non-capture counter in `src/presentation/hud.ts`
- [X] T015 [US1] Wire pointer input in `src/main.ts`: tap a face-down piece to flip; tap an own face-up piece to select; highlight legal empty squares and capture targets differently via `legalMoves`; tap a highlight to `applyMove`; tap elsewhere to deselect; reject illegal targets with no turn change (research.md Decision 6)
- [X] T016 [US1] Add the Player vs. Player menu entry, one-ply Undo, Resign, and New Game in `src/presentation/hud.ts` and `src/main.ts`, and show the winner or draw overlay from `result()`

**Checkpoint**: A full User vs. User match is playable in the browser and the engine suite is green.

---

## Phase 4: User Story 2 - Single-Player Match Against Computer (Priority: P2)

**Goal**: Human vs computer at Casual, Standard, and Challenging, with a legal automatic reply inside the pacing window and a two-ply undo.

**Independent Test**: Start Player vs. Computer, flip or move, and see a legal computer reply within 1.5 s until the game ends (quickstart.md Scenario 3). Engine tests do not need a browser.

### Tests for User Story 2

- [X] T017 [P] [US2] Add failing tests in `tests/unit/ai.test.ts`: `chooseAiMove` always returns a member of `legalMoves`, is deterministic for the same state, returns inside `budgetMs` (default 500), and difficulty changes only depth and weights — Casual depth 1 opportunistic captures, Standard depth 2, Challenging depth 3–4 within budget (research.md Decision 4)

### Implementation for User Story 2

- [X] T018 [US2] Implement minimax with alpha-beta, material-by-rank evaluation, revealed-piece value, and cannon-screen threats in `src/engine/ai.ts` so `tests/unit/ai.test.ts` passes
- [X] T019 [US2] Add the Player vs. Computer menu and Casual / Standard / Challenging selector in `src/presentation/hud.ts`, calling `newMatch({ seed, mode: "pvc", aiDifficulty })`
- [X] T020 [US2] After the human ply in `src/main.ts`, wait 0.4–1.0 s, call `chooseAiMove` off the UI thread or in a bounded slice, highlight the computer piece, and apply the move. Ignore pointer input while the computer is choosing. Total reply stays within 1.5 s
- [X] T021 [US2] In `pvc` mode, make Undo in `src/main.ts` pop two history records (computer reply and the human ply). In `pvp`, keep a single-ply undo

**Checkpoint**: User vs. User and User vs. Computer both finish a match. Stories stay independently testable: US1 does not require `ai.ts`.

---

## Phase 5: User Story 3 - Fancy Fight Animations on Piece Capture (Priority: P3)

**Goal**: Every capture plays a procedural fight animation. Skip and fast mode resolve in under 0.2 s without corrupting state.

**Independent Test**: Capture with General, Soldier-vs-General, Cannon-over-screen, and an equal-rank clash; confirm the matching archetype, then skip and confirm the board matches the engine state.

### Implementation for User Story 3

- [X] T022 [US3] Implement four interruptible PixiJS timelines in `src/presentation/animations.ts` (~1.2 s, no external art): Melee (lunge, slash trail, spark burst), Artillery (arc plus impact ring for cannon jumps), Royal (gold shockwave when a General captures), GiantSlayer (zoom pulse and critical flash when a Soldier captures a General). Map them from `MoveRecord` as in `contracts/engine-api.md`
- [X] T023 [US3] Play the archetype from `src/main.ts` on every capture in both modes, then apply the resulting board only after the timeline ends. A click/tap or the "Fast/Skip Fight Animations" setting in `src/presentation/hud.ts` jumps to the end state in under 0.2 s. Ignore board input while an animation is in flight. Flip and non-capture slides use a short tween, not a fight archetype

**Checkpoint**: Captures in PvP and PvC show the correct archetype and skip cleanly. Engine tests stay DOM-free.

---

## Phase 6: Polish & Cross-Cutting Concerns

**Purpose**: Layout, playability gate, and the quickstart checklist

- [X] T024 [P] Make `src/presentation/app.ts` resize the PixiJS stage for desktop and touch widths without blocking the UI thread (60 FPS target, under 16 ms for select and highlight)
- [X] T025 Confirm `src/engine/` has zero PixiJS or DOM imports, and run `npm test` until `tests/unit/` and `tests/integration/` pass with zero failures
- [X] T026 Walk `specs/001-banqi-combat-game/quickstart.md` Scenarios 2 and 3 in the browser (PvP, all three difficulties, undo, skip, no input during animation or AI thinking) and fix defects in the file that owns the failure

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: No dependencies
- **Foundational (Phase 2)**: Depends on Setup. Blocks all user stories
- **User Story 1 (Phase 3)**: Depends on Foundational. No dependency on US2 or US3
- **User Story 2 (Phase 4)**: Depends on Foundational and on the US1 input loop in `src/main.ts` for the browser opponent. `src/engine/ai.ts` itself depends only on Foundational
- **User Story 3 (Phase 5)**: Depends on a capture path from US1 (and uses the same path for computer captures)
- **Polish (Phase 6)**: Depends on the stories in the scope being delivered

### User Story Dependencies

- **User Story 1 (P1)**: After Phase 2 only
- **User Story 2 (P2)**: Engine AI after Phase 2; browser wiring after T015
- **User Story 3 (P3)**: After T015 so a capture can be triggered. Does not require the computer opponent

### Within Each User Story

- Tests fail before the implementation task that makes them pass
- Types and rules before match flow
- Match flow before presentation
- Board view and HUD before input wiring

### Parallel Opportunities

- T003 can run beside T001–T002
- T004 and T005 can run together
- T013 and T014 can run together after T012
- T017 can be written as soon as Phase 2 is done, in parallel with US1 presentation
- T024 can start once `src/presentation/app.ts` exists

---

## Parallel Example: User Story 1

```bash
# Tests together, before implementation:
Task: "T010 failing match tests in tests/unit/match.test.ts"
Task: "T011 failing scripted game in tests/integration/full-match.test.ts"

# Views together, after the engine checkpoint:
Task: "T013 board view in src/presentation/board-view.ts"
Task: "T014 HUD in src/presentation/hud.ts"
```

---

## Implementation Strategy

### MVP First (User Story 1 Only)

1. Complete Phase 1: Setup
2. Complete Phase 2: Foundational
3. Complete Phase 3: User Story 1
4. Stop and validate with `npm test` and quickstart Scenario 2

### Incremental Delivery

1. Setup + Foundational → headless rules are trustworthy
2. User Story 1 → pass-and-play MVP
3. User Story 2 → solo play at three difficulties
4. User Story 3 → fight animations and skip
5. Polish → resize and the quickstart gate

### Parallel Team Strategy

1. Everyone finishes Setup and Foundational
2. Then: one person on `src/presentation/` for US1, another on `tests/unit/ai.test.ts` and `src/engine/ai.ts`
3. Fight animations start once a capture is visible

---

## Notes

- [P] tasks touch different files and do not depend on each other
- Engine functions stay pure: no I/O, and user mistakes return `MoveResult` rather than throwing
- Presentation reads `MoveRecord` and must not mutate engine state except through `applyMove`, `undo`, `resign`, and `newMatch`
- Commit after each task or logical group

---

## Phase 7: Convergence

- [X] T027 Let a click or tap during an in-flight fight skip to the resolved board immediately in `src/main.ts` and `src/presentation/animations.ts` per US3/AC3 and FR-009 (partial). The Fast/Skip toggle in `src/presentation/hud.ts` only affects the next animation; `locked` drops pointer input while a timeline runs.
- [X] T028 Rebuild both captured trays from `MatchState` history inside `src/main.ts` on every undo per FR-012 (partial). Undo currently pops the tray arrays even when the reverted ply was not a capture, and a `pvc` undo always pops twice.
- [X] T029 Anchor fight timelines to the capture squares and send the defeated piece into the tray in `src/presentation/animations.ts` per FR-008 and US3/AC1 (partial). The four archetypes are full-stage overlays and do not use the from/to squares.
- [X] T030 Add a single repo-root command that starts the game dev server (script `start` in `package.json` and a short note in `specs/001-banqi-combat-game/quickstart.md`) per quickstart Setup (partial). Players currently have to know `npm run dev`.

---

## Phase 8: Convergence

- [X] T031 Add an executable repo-root command `./play` that installs dependencies when `node_modules/` is missing and then starts the Vite dev server, and document that one command in `specs/001-banqi-combat-game/quickstart.md` per quickstart Setup and T030 (partial). `npm start` still requires a separate `npm install` and is not a standalone executable.

---

## Phase 9: Convergence

- [X] T032 Let the human open a Player vs. Computer match by flipping a face-down piece in `src/main.ts` per US2/AC1, FR-003, and FR-007 (contradicts). `onSquare` returns early when `state.turn === state.aiColor`, and both are `null` before the first flip, so the click never reaches `commit` and the computer never gets a turn.

---

## Phase 10: Convergence

- [ ] T033 Keep the computer reply inside 1.5 seconds, including pacing, in `src/main.ts` per SC-002 (partial). `cpu` waits 400–1000 ms, then allows `chooseAiMove` up to 500 ms, then awaits a capture animation of about 1.2 s before `paint` shows the move.
