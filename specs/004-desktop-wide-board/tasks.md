# Tasks: Desktop Wide Board

**Input**: Design documents from `/specs/004-desktop-wide-board/`

**Prerequisites**: plan.md, spec.md, research.md, data-model.md, contracts/layout.md, quickstart.md

**Tests**: The spec does not request a new rule suite. Polish extends the existing flow test with the layout map, then runs the headless suite and the quickstart.

**Organization**: Tasks are grouped by user story so each story can be implemented and checked on its own.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Can run in parallel (different files, no dependencies)
- **[Story]**: Which user story this task belongs to (US1, US2, US3)
- Include exact file paths in descriptions

## Path Conventions

- Godot project: `game/`
- Picture: `game/presentation/`
- Window size: `game/project.godot`
- Rules stay in `game/engine/` and are not edited

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Open a desktop window and keep pictures out of the project

- [X] T001 In `game/project.godot`, set the window to open at 1280 by 720 with minimum width 1280 and minimum height 720. Set stretch mode to `canvas_items` and stretch aspect to `expand`. Snap 2D transforms, 2D vertices, and controls to pixels. Do not add a `.png`, `.jpg`, `.webp`, `.svg`, `.bmp`, `Texture2D`, `Sprite2D`, font file, `Node3D`, camera, or mesh under `game/`. Do not edit any file in `game/engine/`. Leave the color constants in `game/presentation/theme.gd` unchanged per `specs/004-desktop-wide-board/research.md` Decision 1 and Decision 3

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Put the board on the left and the panel on the right before any story draws into those rectangles

**⚠️ CRITICAL**: No user story work can begin until this phase is complete

- [X] T002 In `game/presentation/main.gd`, keep `layout_mode` 1 and `set_anchors_and_offsets_preset` on the board, the panel, the fights, and the title. During a match the board fills the left side and `game/presentation/hud.gd` fills the right. The panel width is one quarter of the window and at least 320 px, and the board keeps the rest so the board stays the larger part. Fights use that same board rectangle, not the panel, and keep `mouse_filter` IGNORE. The title covers the full window, stays in front, and hides the board and the panel until a way to play is confirmed. Do not call `new_match` from layout. Per `specs/004-desktop-wide-board/data-model.md` Play window and `specs/004-desktop-wide-board/contracts/layout.md`

**Checkpoint**: The window is wide and the two match regions sit side by side. Story work can begin.

---

## Phase 3: User Story 1 - A wide board on a desktop window (Priority: P1) 🎯 MVP

**Goal**: Show the same 32 squares as 8 across and 4 down, drawn as cream pixel cells and pixel discs, with the first line of four as the left column.

**Independent Test**: Start a match. The window is at least 1280 by 720. Count 8 squares across and 4 down. All 32 opening discs match and are blue-gray. The first four squares of the record are the left column from top to bottom.

### Implementation for User Story 1

- [X] T003 [US1] In `game/presentation/board_view.gd`, map the picture without editing `game/engine/`. Add `cell_for_index(index) -> Vector2i` and `index_for_cell(col, row) -> int`. Screen column `c` (0 left to 7 right) and row `r` (0 top to 3 bottom) are engine index `c * 4 + r`. Index `i` is column `i / 4` and row `i % 4`. Index 0 is the top of the left column, index 3 is the bottom of that column, index 4 starts the next column, and index 31 is the bottom of the right column. Use this map in `square_center`, the cell origin, and the click hit test. The cell side is `min(width / 8, height / 4)`, snapped to a whole pixel. At 1280 by 720 the pixel size is 4. On a larger window use the largest integer for which a 16-by-16 mask still fits inside the square cell. `square_pressed` still emits the engine index under the pointer per `specs/004-desktop-wide-board/contracts/layout.md`
- [X] T004 [US1] In `game/presentation/board_view.gd`, draw the page `#E7D3B0`, one cream cell `#F4E4C4` for every square, the frame `#C4A574`, and the ink grid `#3A2E22` with `draw_rect` only. Do not call `draw_circle`, `draw_arc`, or `draw_line`. Do not choose a fill from `(row + col) % 2`. An empty square shows only cream and the grid per `specs/004-desktop-wide-board/data-model.md` Pixel disc
- [X] T005 [US1] In `game/presentation/board_view.gd`, draw each piece from a script-constant mask about 16 by 16, scaled by the integer pixel size, using `draw_rect` only. Order is shadow, body, cap band, rim, then the character only when `face_up` is true. Face-down uses hidden `#5E7C8A`, hidden-cap `#7F9AAA`, hidden-rim `#3E5560`, and no character, the same for both colors. Face-up uses face `#F7F3EA`. Red uses red `#C4232A` for the rim and the character. Black uses black `#1C1C1C` for the rim and the character. Shadow is black at 25% alpha, one pixel step down-right. Keep the glyphs red 帥仕相俥傌炮兵 and black 將士象車馬包卒 in the order general, advisor, elephant, chariot, horse, cannon, soldier. Draw the character with the font Godot already provides, snapped to the pixel grid. Do not load a picture or a font file

**Checkpoint**: The opening board is a wide pixel board. The title and the panel can still use their current drawing.

---

## Phase 4: User Story 2 - Status and buttons beside the board (Priority: P1)

**Goal**: Turn, colors, quiet plies, result, trays, and the existing buttons sit in the right-hand panel and do not cover a square.

**Independent Test**: Start a match, capture one piece, and enlarge the window. Every status line and button is in the right panel, every square stays visible, and the board stays 8 by 4.

### Implementation for User Story 2

- [X] T006 [P] [US2] In `game/presentation/hud.gd`, fill the panel with cream `#F4E4C4` and ink `#3A2E22`. Show the turn, including "Turn: unassigned" before the first flip, each player's color, "Quiet plies: %d", the result as "%s wins" or "Draw" when the match is over and empty during play, both captured trays, Undo, Resign, New match, and the label Fast/Skip Fight Animations. Buttons are cream with a square dark rim, corner radius 0, and dark text. The skip control is a drawn square that fills when it is on, not the engine checkbox icon, and it still emits `skip_toggled(on: bool)`. Keep `undo_pressed`, `resign_pressed`, and `new_match_pressed`. Add `tray_point(color: String) -> Vector2` for the red tray and the black tray in panel coordinates. Tray characters stay red `#C4232A` or black `#1C1C1C`. No control covers a board square per `specs/004-desktop-wide-board/data-model.md` Side panel

**Checkpoint**: The match can be read and acted on from the right side of the wide window.

---

## Phase 5: User Story 3 - The same game on the wide picture (Priority: P1)

**Goal**: Clicks, the written record, the title, the marks, and the fights follow the wide picture. Rules and the board string stay as they are.

**Independent Test**: Replay a known record and the same moves. The record text matches the game before this feature. A click acts on the visible square. The title does not deal pieces. One capture plays over the board and lands in the tray.

### Implementation for User Story 3

- [X] T007 [P] [US3] In `game/presentation/welcome.gd`, cover the wide window with cream `#F4E4C4`, ink words `#3A2E22`, and a red `#C4232A` blinking `>`. Draw the page frame with `draw_rect` only. Keep the lists Two players / Versus computer and Casual / Standard / Challenging / Back, the keys, `confirmed_pvp`, `confirmed_pvc`, and the rule that `new_match` is not called until confirm. Do not show the match side panel on the title per `specs/004-desktop-wide-board/contracts/layout.md`
- [X] T008 [P] [US3] In `game/presentation/fights.gd`, keep melee, artillery, royal, and giant-slayer. A full fight stays 1.2 s (`_NORMAL_SEC`). A fast or skipped fight stays 0.12 s (`_FAST_SEC`). Replace `draw_circle`, `draw_arc`, and `draw_line` with pixel blocks. Use cream `#F4E4C4`, ink `#3A2E22`, red `#C4232A`, and hidden `#5E7C8A`. Draw only inside the board rectangle. Keep `mouse_filter` IGNORE and the `finished` signal per `specs/004-desktop-wide-board/data-model.md` Fight picture
- [X] T009 [P] [US3] In `game/presentation/main.gd`, send the captured glyph to `hud.tray_point` for that piece's color instead of `Vector2(36, 28)` or `Vector2(36, 72)`. Pass theme red `#C4232A` or theme black `#1C1C1C` as the fight ink. `square_center` positions come from the wide map in `game/presentation/board_view.gd`. Do not change `apply_move`, `undo`, `resign`, `encode`, or `decode`
- [X] T010 [P] [US3] In `game/presentation/board_view.gd`, draw marks after the cream fill and before the discs, with `draw_rect` only. Selected is a gold pixel outline `#C4A046`. A slide destination is a green pixel outline `#2F7D4A`. A capture destination is a red pixel outline `#A33B32`. The last action is short gold corner blocks. Do not replace the cream fill with a second wood color or a solid green, red, or gold square per `specs/004-desktop-wide-board/data-model.md` Square mark

**Checkpoint**: A full match can be played on the wide pixel board, then returned to the title.

---

## Phase 6: Polish & Cross-Cutting Concerns

**Purpose**: Prove the map, the rules, and the quickstart

- [X] T011 In `game/tests/flow_test.gd`, assert the window is at least 1280 by 720, the board is wider than it is tall, and the panel position is to the right of the board. Assert `cell_for_index(0)` is column 0 row 0, `cell_for_index(1)` is column 0 row 1, `cell_for_index(3)` is column 0 row 3, `cell_for_index(4)` is column 1 row 0, and `cell_for_index(31)` is column 7 row 3. Assert `index_for_cell` maps those cells back to 0, 1, 3, 4, and 31. Keep the existing title, deal, and new-match checks
- [X] T012 Run `godot --headless --path game -s res://tests/run.gd` from the repo root and require `failed 0` and exit 0 per `specs/004-desktop-wide-board/quickstart.md`
- [X] T013 Run `find game -type f \( -name '*.png' -o -name '*.jpg' -o -name '*.webp' -o -name '*.svg' -o -name '*.bmp' \)` from the repo root and require no paths
- [X] T014 Run `./play` and complete Scenario A, Scenario B, Scenario C, and Scenario D in `specs/004-desktop-wide-board/quickstart.md`

---

## Dependencies & Execution Order

### Phase Dependencies

- Setup (Phase 1) has no code dependency
- Foundational (Phase 2) blocks every story
- US1 (Phase 3) starts after T002. T003, T004, and T005 stay in that order on `game/presentation/board_view.gd`
- US2 (Phase 4) starts after T002 and edits only `game/presentation/hud.gd`
- US3 (Phase 5) starts after T002. T007 and T008 can run beside US1 and US2. T009 waits for T006. T010 waits for T005
- Polish waits until T010 is done

### User Story Dependencies

- **US1 (P1)**: After T002. No dependency on US2 or US3
- **US2 (P1)**: After T002. No dependency on US1. The panel can be checked while the board is still being drawn
- **US3 (P1)**: Title and fight strokes after T002. The tray target needs the panel method from US2. Pixel marks need the wide board from US1

### Parallel Opportunities

- T006, T007, and T008 touch three files and can run together after T002
- T006, T007, and T008 can also run beside T003, T004, and T005
- T009 and T010 touch different files and can run together once T005 and T006 are done
- T003 then T004 then T005 then T010 stay in that order on `board_view.gd`

### Parallel Example: after the side-by-side layout (T002)

```text
T003 then T004 then T005 on game/presentation/board_view.gd
T006 game/presentation/hud.gd
T007 game/presentation/welcome.gd
T008 game/presentation/fights.gd
```

Then T009 on `game/presentation/main.gd` and T010 on `game/presentation/board_view.gd`, then T011 through T014.

---

## Implementation Strategy

### MVP First (User Story 1 Only)

1. Complete T001 and T002
2. Complete T003, T004, and T005
3. Stop and check the wide pixel board: 8 across, 4 down, cream cells, blue-gray discs, first line of four on the left

### Incremental Delivery

1. Desktop window and the left/right split
2. Wide pixel board
3. Side panel
4. Title, pixel fights, tray target, and pixel marks
5. Flow checks, headless suite, no picture files, then the four window scenarios

---

## Notes

- [P] means a different file and no unfinished dependency
- Do not run two tasks that both edit `game/presentation/board_view.gd`
- Do not run T002 and T009 at the same time. Both edit `game/presentation/main.gd`
- Do not store a layout name or a pixel size in the match dictionary or the board string
- Commit after each task or after the parallel wave

---

## Phase 7: Convergence

**Purpose**: Show the pixel frame on the title page

- [X] T015 In `game/presentation/welcome.gd`, draw the pixel frame so it stays visible on top of the cream page. The full-rect cream child is added before the parent `_draw` and covers the frame. Keep the cream page, the ink words, the red `>`, and the rule that pieces are not dealt until confirm per plan: research Decision 1 (partial)

---

## Phase 8: Convergence

**Purpose**: Close the remaining gaps in hit testing, the title ink, the board frame, the pixel size, undo marks, and the trays

- [X] T016 In `game/presentation/board_view.gd`, ignore a click that lands outside the 8 by 4 grid. `_index_at` truncates with `int()`, so at 1280 by 720 a click in the top page margin (the grid origin is y 120) returns index 0 and emits `square_pressed`. A point above or left of the grid must not select a square per FR-006 (contradicts)
- [X] T017 In `game/presentation/welcome.gd`, draw the title words, including 暗棋, in ink `#3A2E22`. The heading is currently red `#C4232A`. Keep the blinking `>` as the red mark per FR-007 (contradicts)
- [X] T018 In `game/presentation/board_view.gd`, keep the warmer frame `#C4A574` visible on all four sides inside the board rectangle. At 1280 by 720 the grid is 960 wide and starts at x 0, so the left frame is outside the window and the right frame is covered by the side panel per FR-003 (partial)
- [X] T019 In `game/presentation/board_view.gd`, when the board area is larger than the 1280 by 720 case, set the pixel size to the largest integer for which the 16 by 16 mask still fits in the square cell. At a 1440 by 1080 board area the code uses 6 while 11 still fits. Keep pixel size 4 when the cell is 120 per plan: research Decision 3 (partial)
- [X] T020 In `game/presentation/main.gd`, after undo, set `last` from the latest move still in the restored history, and clear `last` when that history is empty, so the gold corner marks match the restored wide board per spec: undo edge case (partial)
- [X] T021 In `game/presentation/hud.gd`, keep a full captured tray inside the side panel. The tray label does not wrap, so sixteen characters plus the "Red captured: " or "Black captured: " caption extend past the panel content width (320 px minus the 16 px insets) per spec: captured-tray edge case (partial)
