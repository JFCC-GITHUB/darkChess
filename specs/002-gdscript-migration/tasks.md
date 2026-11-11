---
description: "Task list for the one-script Banqi game and its arcade title menu"
---

# Tasks: One-Script Banqi Game

**Input**: Design documents from `/specs/002-gdscript-migration/`

**Prerequisites**: plan.md, spec.md, research.md, data-model.md, contracts/engine-api.md, contracts/welcome-screen.md, quickstart.md

**Tests**: Included. Constitution III, spec FR-003, and plan.md require the headless rules suite before presentation work. Write each listed test so it fails, then implement the task it names.

**Organization**: Tasks are grouped by user story. Tasks marked `[P]` use different files and do not wait on each other. Do not give two `[P]` tasks the same file. `game/presentation/main.gd` is edited by one task at a time.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Can run in parallel (different files, no dependencies)
- **[Story]**: Which user story this task belongs to (e.g., US1, US2, US3)

## Path Conventions

Godot project in `game/` at the repository root: `game/engine/`, `game/presentation/`, `game/scenes/`, `game/tests/`. The TypeScript tree stays until the polish phase.

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Godot 4.7 project skeleton from plan.md

- [X] T001 Create `game/project.godot` for Godot 4.7 with main scene `res://scenes/main.tscn`, and create empty directories `game/engine/`, `game/presentation/`, `game/scenes/`, and `game/tests/`
- [X] T002 [P] Add `game/.gitignore` ignoring the `.godot/` import cache
- [X] T003 [P] Add `game/scenes/main.tscn` with one root `Control` node named `Main`

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Shared types and the headless runner. No user story starts before this checkpoint.

**⚠️ CRITICAL**: No user story work can begin until this phase is complete

- [X] T004 Add piece, move, and match constants in `game/engine/types.gd` per `specs/002-gdscript-migration/data-model.md`: types `general` `advisor` `elephant` `chariot` `horse` `cannon` `soldier`; letters `K A E R H C S`; ranks 7, 6, 5, 4, 3, 2, 1; per side 1, 2, 2, 2, 2, 2, 5; squares 0–31 with `index = row * 4 + col`; orthogonal steps only; rejection reasons `game-over`, `empty-square`, `already-face-up`, `not-your-piece`, `not-adjacent`, `destination-occupied`, `illegal-capture`, `cannon-needs-one-screen`, `no-target`
- [X] T005 [P] Add `game/tests/run.gd` so `godot --headless --path game -s res://tests/run.gd` loads every `res://tests/*_test.gd`, prints the check count, and exits 0 when all pass and 1 otherwise
- [X] T006 [P] Add `game/presentation/main.gd` and attach it to the root in `game/scenes/main.tscn` so `godot --path game` opens a window and does not deal pieces

**Checkpoint**: `godot --headless --path game -s res://tests/run.gd` exits 0 with zero checks. `game/engine/` does not reference nodes.

---

## Phase 3: User Story 1 - Same match, one place to change it (Priority: P1) 🎯 MVP

**Goal**: The Banqi rules from spec FR-001 run headless in GDScript. The same seed and the same moves always yield the same notation.

**Independent Test**: `godot --headless --path game -s res://tests/run.gd` exits 0. A scripted match reaches victory, a no-move loss, and a draw. No window is required.

### Tests for User Story 1 ⚠️

> **NOTE: Write these tests FIRST, ensure they FAIL before implementation**

- [X] T007 [P] [US1] Add failing rank tests in `game/tests/rules_test.gd`: General rank 7 captures 7, 6, 5, 4, 3, 2 and never 1; Advisor rank 6 captures 6 and below; Elephant rank 5 captures 5 and below; Chariot rank 4 captures 4 and below; Horse rank 3 captures 3 and below; Soldier rank 1 captures 1 and 7 only; Cannon rank 2 captures any rank only by jumping exactly one screen; equal ranks may capture each other and the attacker occupies the square
- [X] T008 [P] [US1] Add failing board tests in `game/tests/board_test.gd`: 32 pieces with per side 1 General, 2 Advisor, 2 Elephant, 2 Chariot, 2 Horse, 2 Cannon, 5 Soldier; each id appears once; a fixed `rng_seed` produces the same opening twice; `encode(decode(s)) == s` for `<pieces> <hidden-mask> <turn>` (`K A E R H C S`, upper case Red, lower case Black, `*` empty, mask `1` face-down and `0` face-up or empty, turn `R`, `B`, or `-`)
- [X] T009 [P] [US1] Add failing match tests in `game/tests/match_test.gd` for `specs/002-gdscript-migration/contracts/engine-api.md`: first flip sets `first_player_color` to that piece's color and passes the turn; in `pvc`, `ai_color` is the other color; adjacent slide including Cannon; capture and cannon with `screen`; `{ "ok": false, "reason" }` leaves the board unchanged for every rejection reason; `undo` of empty history returns null and undo restores `before`; `resign` sets `won` and `winner` to the other color; 16 captured pieces or zero legal actions wins for the other color; `quiet_plies` reaching 100 sets `draw` with reason `quiet-ply-limit`; a click after that returns `game-over`

### Implementation for User Story 1

- [X] T010 [P] [US1] Implement `can_capture` and orthogonal adjacency in `game/engine/rules.gd` so `game/tests/rules_test.gd` passes
- [X] T011 [P] [US1] Implement seeded shuffle, the 32-piece invariant, and `encode`/`decode` in `game/engine/board.gd` so `game/tests/board_test.gd` passes. `decode` raises on a malformed string. `decode` fills a `pvp` match with empty history, empty colors, `quiet_plies` 0, and `in_progress`
- [X] T012 [US1] Implement `new_match`, `apply_move`, `legal_moves`, `is_legal`, `side_to_move`, `result`, `undo`, and `resign` in `game/engine/match.gd` per `specs/002-gdscript-migration/contracts/engine-api.md` so `game/tests/match_test.gd` passes. Illegal clicks return a reason and do not raise. Undo copies mode, difficulty, seed, and colors back onto the restored board. Fight kind on a record is `artillery` for a cannon capture, `giant-slayer` for a soldier capturing a general, `royal` for any other general capture, `melee` for every other capture, and empty on flip and slide

**Checkpoint**: Headless suite exits 0. Rules, board, and match live in `game/engine/` and do not call the scene tree.

---

## Phase 4: User Story 2 - Two players on one device (Priority: P1)

**Goal**: Two people play a full pass-and-play match on the board: flip, move, capture, one-ply undo, resign, and a visible result.

**Independent Test**: Start a `pvp` match, play from the first flip to an announced victory or draw, and confirm an illegal click does not change the board (quickstart.md Scenario A, steps 2–6). T015 may start a `pvp` match directly so the board can be tested before the title list exists. That shortcut is only inside T015. The player-facing stop is T017, where the board stays hidden until the title list is confirmed.

### Implementation for User Story 2

- [X] T013 [P] [US2] Draw the 4×8 board, face-down backs, face-up pieces, Red distinct from Black, legal-destination marks, and last-move marks in `game/presentation/board_view.gd`. Read match dictionaries only. Do not change rules.
- [X] T014 [P] [US2] Draw turn, both colors, both captured trays, the quiet-ply count, Undo, Resign, and New match in `game/presentation/hud.gd`. Add a "Fast/Skip Fight Animations" checkbox. Turning it on ends the fight that is playing and makes later fights use the short path.
- [X] T015 [US2] Wire pointer and touch input in `game/presentation/main.gd`: tap a face-down piece to flip; tap an own face-up piece to mark `legal_moves`; tap a marked square to `apply_move`; tap elsewhere to clear the selection; ignore illegal targets. Undo calls `undo` once in `pvp`. Resign calls `resign` for the human color. Show win or draw from `result()`. Selecting a piece, marking destinations, and playing a human move MUST show on the next frame, within 16 ms, and MUST NOT block the picture thread.

**Checkpoint**: Two people can finish a pass-and-play match. The headless suite still exits 0.

---

## Phase 5: User Story 5 - Pick how to play from a title menu (Priority: P1)

**Goal**: The window opens on an old-arcade title list. The board stays hidden until the player confirms a way to play. New match returns to that list.

**Independent Test**: Open the game, move the mark, confirm Two players, and see a face-down board. Return to the title, open Versus computer, choose Back, and confirm no pieces were dealt (quickstart.md Scenario A step 1 and Scenario B step 1). Spec FR-009, FR-010, and FR-011.

### Implementation for User Story 5

- [X] T016 [P] [US5] Build the title layer in `game/presentation/welcome.gd` per `specs/002-gdscript-migration/contracts/welcome-screen.md`: dark full-screen fill, centered game name, built-in font, blinking `>` on exactly one row. Title rows are `Two players`, `Versus computer`. Strength rows are `Casual`, `Standard`, `Challenging`, `Back`. Up, Down, W, and S move the mark and stop at the ends. Enter, Space, or a click confirms. Esc on the strength list goes back. Esc on the title list does nothing. This file does not call `new_match`.
- [X] T017 [US5] Show `game/presentation/welcome.gd` from `game/presentation/main.gd` at launch and hide the board. Confirm `Two players` calls `new_match` with mode `pvp` and a new seed. Confirm `Versus computer` only switches the list. Confirm Casual, Standard, or Challenging calls `new_match` with mode `pvc` and that difficulty. Back does not call `new_match`. New match, including during a fight or a computer reply, drops the old match and shows the title list again with no pieces dealt

**Checkpoint**: A player can start either way to play from the title list, and New match returns there.

---

## Phase 6: User Story 3 - A person against the computer (Priority: P2)

**Goal**: The computer answers with one legal action. Pacing plus search stays within 1.5 seconds. The board updates before any fight. Undo removes both plies.

**Independent Test**: From the title list choose Versus computer, Challenging. Within 1.5 seconds of the human action the computer piece has moved, and the board kept drawing. Undo once removes both plies (quickstart.md Scenario B).

### Tests for User Story 3 ⚠️

- [X] T018 [P] [US3] Add failing tests in `game/tests/ai_test.gd`: `choose_ai_move` on a midgame position returns a member of `legal_moves` within 500 ms; the same state returns the same move; depth is 1 for `casual`, 2 for `standard`, and 3 for `challenging`; the search reads the clock before each child and does not start another branch after the deadline; an empty `legal_moves` list raises

### Implementation for User Story 3

- [X] T019 [US3] Implement `choose_ai_move` in `game/engine/ai.gd` per `specs/002-gdscript-migration/contracts/engine-api.md` so `game/tests/ai_test.gd` passes. No sleep and no scene tree. Fixed move order.
- [X] T020 [US3] After a human ply in a `pvc` match, wait 0.4–1.0 s on a scene timer in `game/presentation/main.gd`, run `choose_ai_move` on `WorkerThreadPool` with a 500 ms budget, apply the move, and redraw before any fight. Ignore piece input while the worker has not returned. Undo twice when `history` has at least two plies and it is the human's turn. Drop a late worker result if New match already returned to the title list

**Checkpoint**: A full person-versus-computer match meets the 1.5 second reply clock. Headless AI tests pass.

---

## Phase 7: User Story 4 - Fights that stay readable (Priority: P3)

**Goal**: Each capture shows one of four fights after the board already shows the result. Skip ends the fight in under 0.2 seconds.

**Independent Test**: Capture with an ordinary piece, a Cannon over one screen, a General, and a Soldier taking a General. The four fights differ. Skip leaves the updated board (quickstart.md Scenario B step 3). Spec FR-007.

### Implementation for User Story 4

- [X] T021 [P] [US4] Draw four procedural fights with no imported art in `game/presentation/fights.gd`: `melee`, `artillery`, `royal`, and `giant-slayer`. Default length 1.2 s. When the "Fast/Skip Fight Animations" checkbox is on, or when it is turned on during a fight, the fight reaches its end state in under 0.2 s.
- [X] T022 [US4] From `game/presentation/main.gd`, start the fight named on the move record only after the board shows the resulting position. Flip and slide play no fight. A finished fight leaves the captured piece in that side's tray. When the "Fast/Skip Fight Animations" checkbox is on, or when it is turned on during a fight, the fight reaches its end state in under 0.2 seconds and the match does not change.

**Checkpoint**: All four fight kinds are visible and skippable. The reply clock still excludes the fight.

---

## Phase 8: Polish & Cross-Cutting Concerns

**Purpose**: Prove the quickstart, then retire the old program

- [X] T023 [P] Check that `game/engine/types.gd`, `game/engine/rules.gd`, `game/engine/board.gd`, `game/engine/match.gd`, and `game/engine/ai.gd` each extend `RefCounted` and do not use `get_tree`, `Input`, tweens, or nodes
- [X] T024 Run `specs/002-gdscript-migration/quickstart.md`: headless suite exits 0, then Scenario A, Scenario B, and Scenario C in a window
- [X] T025 After T024 passes, delete the old program: `src/`, `tests/`, `index.html`, `package.json`, `package-lock.json`, `tsconfig.json`, `vite.config.ts`, and `dist/`. Keep `specs/001-banqi-combat-game/`

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: No dependencies.
- **Foundational (Phase 2)**: Depends on T001. Blocks every user story.
- **User Story 1 (Phase 3)**: Depends on Phase 2. Blocks the board, the title confirm, and the computer.
- **User Stories 2, 5, 3, and 4**: Depend on T012. They can then run in the parallel waves below.
- **Polish (Phase 8)**: Depends on the stories you intend to ship. T025 waits for T024.

### User Story Dependencies

- **US1 (P1)**: After Phase 2. No other story.
- **US2 (P1)**: After T012. Testable by starting `pvp` from `game/presentation/main.gd` before the title exists.
- **US5 (P1)**: `game/presentation/welcome.gd` (T016) after Phase 2. Wiring it (T017) waits for T015 and T016, because only then does confirm show a face-down board.
- **US3 (P2)**: `game/tests/ai_test.gd` and `game/engine/ai.gd` after T012. `game/presentation/main.gd` wiring (T020) waits for T017 and T019 so it does not fight the title-menu edit.
- **US4 (P3)**: `game/presentation/fights.gd` (T021) after Phase 2. Wiring (T022) waits for T020 and T021 so the fight starts after the computer move is already drawn.

### Within Each User Story

- Tests fail before the implementation that makes them pass.
- `game/presentation/main.gd` has a single writer in each wave: T015, then T017, then T020, then T022.
- A story can stop at its checkpoint without the later stories.

### Parallel Opportunities

- Setup after T001: T002 and T003.
- Foundational together: T004, T005, and T006.
- US1 tests together: T007, T008, and T009. Then T010 and T011 together. T012 waits for both.
- After T012, one wave: T013, T014, T016, T018, and T021.
- After that wave: T015 and T019 together.
- Then, strictly one after another because they share `game/presentation/main.gd`: T017, T020, T022.
- Polish: T023 can run beside the last story. T024 then T025 stay sequential.

---

## Parallel Example: after the rules exist (T012)

```text
# Wave A — different files, start together:
T013  game/presentation/board_view.gd
T014  game/presentation/hud.gd
T016  game/presentation/welcome.gd
T018  game/tests/ai_test.gd
T021  game/presentation/fights.gd

# Wave B — after T013, T014, and T018:
T015  game/presentation/main.gd          # board input
T019  game/engine/ai.gd                   # different file, same wave

# Wave C — one writer of main.gd:
T017  then T020  then T022
```

---

## Implementation Strategy

### MVP First (User Story 1 Only)

1. Finish Phase 1 and Phase 2.
2. Finish Phase 3 (T007 through T012).
3. Stop and run `godot --headless --path game -s res://tests/run.gd`.
4. The rules match is provable before any picture exists.

### Incremental Delivery

1. Setup + Foundational.
2. US1 headless rules → MVP for the rules.
3. US2 board → two people can play, even before the title list.
4. US5 title list → the game opens like an old arcade menu.
5. US3 computer → reply within 1.5 seconds.
6. US4 fights → four skippable fights after the board updates.
7. Polish → quickstart, then delete the TypeScript game.

### Parallel Team Strategy

1. Everyone waits for T012.
2. Then split Wave A across people: board, HUD, welcome list, AI tests, fights.
3. One person owns `game/presentation/main.gd` for T015, T017, T020, and T022, in that order.
4. Another person can write `game/engine/ai.gd` (T019) during T015.

---

## Notes

- `[P]` means a different file and no unfinished dependency.
- Do not run two tasks that both edit `game/presentation/main.gd`.
- The title menu is not stored in the match and is not part of `encode`.
- Commit after each task or after each parallel wave.
- Stop at any checkpoint and run the independent test named in that phase.

## Phase 9: Convergence

- [ ] T026 CRITICAL: Make `game/presentation/welcome.gd` cover the window at launch with the dark title list and exactly one marked row, and keep `game/presentation/hud.gd` and the board hidden until a way to play is confirmed, per FR-009 and US5 (partial). A running window shows the match HUD ("Turn: unassigned") on the default gray clear color, with no title rows.
- [ ] T027 Draw the 4×8 board, face-down backs, and face-up Red and Black pieces inside the real window rect in `game/presentation/board_view.gd` and `game/presentation/main.gd` per FR-005 and T013 (partial). `board_view.gd` `_draw` returns when `size` is zero, and the live window shows no squares after the HUD is on screen.
