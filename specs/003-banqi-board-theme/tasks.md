# Tasks: Traditional Banqi Board Theme

**Input**: Design documents from `/specs/003-banqi-board-theme/`

**Prerequisites**: plan.md, spec.md, research.md, data-model.md, contracts/theme.md, quickstart.md

**Tests**: No new test tasks. The spec does not change rules. The existing headless suite is the polish gate.

**Organization**: Tasks are grouped by user story so each story can be implemented and checked on its own.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Can run in parallel (different files, no dependencies)
- **[Story]**: Which user story this task belongs to (US1, US2, US3)
- Include exact file paths in descriptions

## Path Conventions

- Godot project: `game/`
- Picture: `game/presentation/`
- Rules stay in `game/engine/` and are not edited

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Keep the change on the current flat picture

- [X] T001 Do not add a `Node3D`, a camera, a mesh, or an imported art file under `game/`. The picture stays the existing 2D controls in `game/presentation/` per `specs/003-banqi-board-theme/research.md` Decision 1. Do not edit any file in `game/engine/`

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: One set of colors for every story

**⚠️ CRITICAL**: No user story work can begin until this phase is complete

- [X] T002 Add `game/presentation/theme.gd` extending `RefCounted` with constants only, no nodes and no match fields, quoting `specs/003-banqi-board-theme/data-model.md`: cream `#F4E4C4` for the board field, title page, status area, and fight backdrop; page `#E7D3B0` for the margin; frame `#C4A574` for the border around the 4×8 grid; ink `#3A2E22` for grid lines and body text; hidden `#5E7C8A`, hidden-cap `#7F9AAA`, hidden-rim `#3E5560` for face-down discs; face `#F7F3EA` for face-up bodies; red `#C4232A` for the red rim, red character, and title mark; black `#1C1C1C` for the black rim and black character; shadow black at 25% alpha offset down-right under each disc

**Checkpoint**: Foundation ready. US1 and US2 can proceed in parallel.

---

## Phase 3: User Story 1 - A traditional dark-chess board (Priority: P1) 🎯 MVP

**Goal**: One cream field, a dark line grid, a warmer frame, and round 2.5D discs. Face-down discs match. Face-up discs are off-white with red or black writing.

**Independent Test**: Start a match. All 32 squares are the same cream. All 32 pieces are matching blue-gray discs. Flip one red piece and one black piece and confirm white discs, red writing, and black writing.

### Implementation for User Story 1

- [X] T003 [US1] In `game/presentation/board_view.gd`, draw the page `#E7D3B0`, one cream field `#F4E4C4` for every square, the frame `#C4A574`, and dark grid lines `#3A2E22` about 2 px. Do not choose a fill from `(row + col) % 2`. An empty square shows only cream and the grid per FR-001 and FR-004
- [X] T004 [US1] In `game/presentation/board_view.gd`, draw each piece as a 2.5D disc from straight above: shadow, shaded body, rim, then the character only when `face_up` is true. Face-down uses hidden `#5E7C8A`, hidden-cap `#7F9AAA`, hidden-rim `#3E5560`, and no character, the same for both colors. Face-up uses face `#F7F3EA`. Red uses red `#C4232A` for the rim and the character. Black uses black `#1C1C1C` for the rim and the character. Keep the glyphs red 帥仕相俥傌炮兵 and black 將士象車馬包卒 in the order general, advisor, elephant, chariot, horse, cannon, soldier. A click still emits `square_pressed` for the square under the pointer per `specs/003-banqi-board-theme/contracts/theme.md`

**Checkpoint**: The opening board matches the reference without the title or the fights being restyled yet.

---

## Phase 4: User Story 2 - One color theme for the whole window (Priority: P1)

**Goal**: The title, the status area, the trays, and the fights use the same cream, ink, blue-gray, and red. The title still does not deal pieces before confirm.

**Independent Test**: Open the title, start a match, and capture a piece. No surface uses a dark-gray panel or a checkerboard. The four fights stay distinct.

### Implementation for User Story 2

- [X] T005 [P] [US2] In `game/presentation/welcome.gd`, paint the page cream `#F4E4C4`, the words ink `#3A2E22`, and the blinking `>` red `#C4232A`. Keep the lists Two players / Versus computer and Casual / Standard / Challenging / Back, the keys, and the rule that `new_match` is not called until confirm per FR-006
- [X] T006 [P] [US2] In `game/presentation/hud.gd`, paint the status area cream `#F4E4C4` with ink `#3A2E22`. Show turn, colors, trays, quiet plies, Undo, Resign, New match, and Fast/Skip Fight Animations. Buttons are cream with a dark rim and dark text. Tray characters stay red `#C4232A` or black `#1C1C1C` per FR-008
- [X] T007 [P] [US2] In `game/presentation/fights.gd`, keep melee, artillery, royal, and giant-slayer, the 1.2 s length, and the under-0.2 s end when fast or skipped. Use cream `#F4E4C4` for the backdrop and ink `#3A2E22`, red `#C4232A`, and hidden `#5E7C8A` for the strokes. The captured glyph still travels to the tray per FR-009

**Checkpoint**: Title, status, and fights match the board palette. Rules are unchanged.

---

## Phase 5: User Story 3 - Marks that stay readable on the cream field (Priority: P2)

**Goal**: Selection, destinations, and the last action stay visible without recoloring a square.

**Independent Test**: Select a face-up piece, confirm empty steps and captures are marked differently, move, and confirm the last action is marked, while every square stays cream.

### Implementation for User Story 3

- [X] T008 [US3] In `game/presentation/board_view.gd`, draw marks after the cream fill and before the discs. Selected is a gold rim `#C4A046` inside the cell. A slide destination is a green rim `#2F7D4A`. A capture destination is a red rim `#A33B32`. The last action is short gold corner ticks. Do not replace the cream fill with a second wood color or a solid green, red, or gold square per FR-007 and `specs/003-banqi-board-theme/data-model.md` Square mark

**Checkpoint**: Marks read on the one-color board.

---

## Phase 6: Polish & Cross-Cutting Concerns

**Purpose**: Confirm rules still pass and the window matches the quickstart

- [X] T009 Run `godot --headless --path game -s res://tests/run.gd` from the repo root and require `failed 0` and exit 0 per `specs/003-banqi-board-theme/quickstart.md`
- [X] T010 Run `./play` and complete Scenario A, Scenario B, and Scenario C in `specs/003-banqi-board-theme/quickstart.md`

---

## Dependencies & Execution Order

### Phase Dependencies

- Setup (Phase 1) has no code dependency
- Foundational (Phase 2) blocks every story
- US1 (Phase 3) and US2 (Phase 4) can run together after T002 because they edit different files
- US3 (Phase 5) edits `game/presentation/board_view.gd` after T003 and T004
- Polish waits until T008 is done

### User Story Dependencies

- **US1 (P1)**: After T002. No dependency on US2 or US3
- **US2 (P1)**: After T002. No dependency on US1
- **US3 (P2)**: After US1, same file `game/presentation/board_view.gd`

### Parallel Opportunities

- T005, T006, and T007 touch three files and can run together
- T005, T006, and T007 can also run beside T003 and T004
- T003 then T004 then T008 stay in that order on `board_view.gd`

### Parallel Example: after the tokens exist (T002)

```text
T003 then T004 on game/presentation/board_view.gd
T005 game/presentation/welcome.gd
T006 game/presentation/hud.gd
T007 game/presentation/fights.gd
```

Then T008 on `game/presentation/board_view.gd`, then T009 and T010.

---

## Implementation Strategy

### MVP First (User Story 1 Only)

1. Complete T001 and T002
2. Complete T003 and T004
3. Stop and check the opening board against the reference picture

### Incremental Delivery

1. Tokens, then the board discs
2. Title, status, and fights in parallel
3. Rim marks
4. Headless suite, then the three window scenarios

---

## Notes

- [P] means a different file and no unfinished dependency
- Do not run two tasks that both edit `game/presentation/board_view.gd`
- Do not store a theme name in the match dictionary or the board string
- Commit after each task or after the parallel wave
