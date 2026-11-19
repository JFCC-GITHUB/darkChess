# Tasks: Taiwan Menu and Icons

**Input**: Design documents from `/specs/005-taiwan-menu-icons/`

**Prerequisites**: plan.md, spec.md, research.md, data-model.md, contracts/phrases.md, quickstart.md

**Tests**: The spec does not request a new rule suite. Polish extends the existing flow test with the visible phrases, then runs the headless suite and the quickstart.

**Organization**: Tasks are grouped by user story so each story can be implemented and checked on its own.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Can run in parallel (different files, no dependencies)
- **[Story]**: Which user story this task belongs to (US1, US2, US3)
- Include exact file paths in descriptions

## Path Conventions

- Godot project: `game/`
- Words and icons: `game/presentation/copy.gd`
- Title: `game/presentation/welcome.gd`
- Match panel: `game/presentation/hud.gd`
- Rules stay in `game/engine/` and are not edited

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Add the phrase script and keep picture files out of the project

- [X] T001 Create `game/presentation/copy.gd` as `extends RefCounted`. Do not add a `.png`, `.jpg`, `.webp`, `.svg`, `.bmp`, `Texture2D`, `Sprite2D`, font file, or imported art under `game/`. Do not edit any file in `game/engine/`. Leave the color constants in `game/presentation/theme.gd` unchanged per `specs/005-taiwan-menu-icons/research.md` Decision 1

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Put the 27 phrases and the display map in one table before any screen reads them

**⚠️ CRITICAL**: No user story work can begin until this phase is complete

- [X] T002 In `game/presentation/copy.gd`, store the 27 phrases from `specs/005-taiwan-menu-icons/contracts/phrases.md` as the only copy of those words. Provide a lookup by the contract id. Implement the display map from `specs/005-taiwan-menu-icons/data-model.md` verbatim: an empty turn shows 尚未分邊, `red` shows 紅方, `black` shows 黑方, mode `pvp` shows 紅方對黑方, mode `pvc` before the first flip shows 你：尚未分邊 and 對手：尚未分邊, mode `pvc` after a red first flip shows 你：紅方 and 對手：黑方, mode `pvc` after a black first flip shows 你：黑方 and 對手：紅方, status `won` shows 紅方勝 or 黑方勝, status `draw` shows 和棋, and status `in_progress` shows no result line. The difficulty values passed on confirm stay `casual`, `standard`, and `challenging`. Do not read or write the match dictionary. Per research Decision 2 and Decision 3

**Checkpoint**: The phrase table can answer every id in the contract. Story work can begin.

---

## Phase 3: User Story 1 - A menu in Taiwan Traditional Chinese (Priority: P1) 🎯 MVP

**Goal**: The title reads 暗棋, 兩人對弈, and 對電腦, and the strength list reads 休閒, 標準, 挑戰, and 返回.

**Independent Test**: Open the title. The rows are 兩人對弈 and 對電腦. Confirm 對電腦, then 返回, and no pieces are dealt. Confirm 兩人對弈 and a two-player match starts. Confirm 休閒, 標準, or 挑戰 and a computer match starts at that strength.

### Implementation for User Story 1

- [X] T003 [P] [US1] In `game/presentation/welcome.gd`, read the title-row and strength-row words from `game/presentation/copy.gd`. Show 暗棋, then 兩人對弈 and 對電腦. After 對電腦, show 休閒, 標準, 挑戰, and 返回. Remove the English row strings "Two players", "Versus computer", "Casual", "Standard", "Challenging", and "Back". Keep the red blinking `>`, the same keys, and the rule that `new_match` is not called until a way to play is confirmed. 返回 returns to the title and does not deal. Confirming 休閒, 標準, or 挑戰 still emits `casual`, `standard`, or `challenging`. Per `specs/005-taiwan-menu-icons/contracts/phrases.md` and research Decision 3

**Checkpoint**: The title is Traditional Chinese and still starts the same matches.

---

## Phase 4: User Story 2 - Match words in the same Chinese (Priority: P1)

**Goal**: The side panel uses the same Traditional Chinese for the turn, the sides, the trays, the quiet count, the result, and the four controls.

**Independent Test**: Start 兩人對弈. Before the first flip the panel shows 回合：尚未分邊, 紅方對黑方, 紅方吃子, 黑方吃子, 未吃子步數, 悔棋, 認輸, 新局, and 加快或略過戰鬥. 悔棋, 認輸, 新局, and the fight control still do what they do today.

### Implementation for User Story 2

- [X] T004 [P] [US2] In `game/presentation/hud.gd`, replace the English panel words by reading `game/presentation/copy.gd`. Before the first flip show 回合：尚未分邊. After a flip show 回合：紅方 or 回合：黑方. A two-player match shows 紅方對黑方. Against the computer, show 你：尚未分邊 and 對手：尚未分邊 until the first flip, then 你：紅方 and 對手：黑方 or 你：黑方 and 對手：紅方. Tray captions are 紅方吃子 and 黑方吃子, and the captured characters stay 帥仕相俥傌炮兵 and 將士象車馬包卒. The quiet line is 未吃子步數 followed by the count. Show 紅方勝, 黑方勝, or 和棋 only when the match is over, and hide that line while status is `in_progress`. Buttons read 悔棋, 認輸, and 新局. The fight row reads 加快或略過戰鬥. Remove "Turn:", "You:", "Opponent:", "Red captured:", "Black captured:", "Quiet plies:", "Undo", "Resign", "New match", "Fast/Skip Fight Animations", "wins", and "Draw". Do not change undo, resign, new match, or the skip action. Per `specs/005-taiwan-menu-icons/contracts/phrases.md` and the display map in `specs/005-taiwan-menu-icons/data-model.md`

**Checkpoint**: A match can be played with no English phrase from the contract left on the panel.

---

## Phase 5: User Story 3 - A pixel icon beside each phrase (Priority: P2)

**Goal**: Each phrase except 暗棋 has its own pixel icon beside the words, and the title and the panel have corner ornaments.

**Independent Test**: On the title and during a match, count one distinct pixel icon for every phrase except 暗棋. The words stay readable. No icon or ornament covers a square, the red `>`, or the words. A missing mask leaves the words and the control working.

### Implementation for User Story 3

- [X] T005 [US3] In `game/presentation/copy.gd`, add one 16 by 16 mask for every contract id except `title`. A marked cell is filled. An empty cell is not drawn. Two ids must not share the same mask. Colors are only ink `#3A2E22`, red `#C4232A`, black `#1C1C1C`, and blue-gray `#5E7C8A` from `game/presentation/theme.gd`. Add a draw helper that paints a mask into a rectangle with filled rectangles only. An unknown id draws nothing. Do not create a `Texture2D` or a picture file. Per `specs/005-taiwan-menu-icons/data-model.md` Pixel icon and research Decision 1

- [X] T006 [P] [US3] In `game/presentation/welcome.gd`, put a child control to the left of each row's words and draw that row's mask there. The icon ignores the mouse. The square is 16 pixels, or a larger whole-pixel size if the row is taller and the mask still fits. Draw four corner clusters of ink and red pixel blocks inside the title control's outer margin. Do not cover 暗棋, the row words, or the red `>`. Keep the existing title frame. Per research Decision 4 and Decision 5

- [X] T007 [P] [US3] In `game/presentation/hud.gd`, draw each phrase's mask to the left of its words: the turn, the side line, both tray captions, the quiet count, 悔棋, 認輸, 新局, and 加快或略過戰鬥. The computer side line shows two icons, one for each phrase. A two-player side line shows the single `sides_pvp` icon. Show the result icon only while 紅方勝, 黑方勝, or 和棋 is visible. The icon ignores the mouse. Keep the skip box as the on/off mark. Draw four corner clusters of ink and red pixel blocks inside the panel's outer margin so they do not cover the words. Do not edit `game/presentation/board_view.gd` or `game/presentation/fights.gd`. Per `specs/005-taiwan-menu-icons/contracts/phrases.md` and research Decision 4 and Decision 5

**Checkpoint**: The words from US1 and US2 remain, and each one except 暗棋 has its own icon.

---

## Phase 6: Polish & Cross-Cutting Concerns

**Purpose**: Check the phrases, the suite, and the quickstart

- [X] T008 In `game/tests/flow_test.gd`, assert the title rows read 兩人對弈 and 對電腦, the strength rows read 休閒, 標準, 挑戰, and 返回, and a new two-player match shows 回合：尚未分邊, 紅方對黑方, 悔棋, 認輸, 新局, and 加快或略過戰鬥. Keep the existing wide-board checks. Do not add a rule test and do not edit `game/engine/`. Per research Decision 6

- [X] T009 Run `godot --headless --path game -s res://tests/run.gd` from the repo root and confirm the process exits 0. Run `find game -type f \( -name '*.png' -o -name '*.jpg' -o -name '*.webp' -o -name '*.svg' -o -name '*.bmp' \)` and confirm it prints no paths

- [ ] T010 Run `./play` from the repo root and complete scenarios A through D in `specs/005-taiwan-menu-icons/quickstart.md`

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: No dependencies
- **Foundational (Phase 2)**: Depends on T001. Blocks every user story
- **User Story 1 (Phase 3)**: Depends on T002. No dependency on US2 or US3
- **User Story 2 (Phase 4)**: Depends on T002. No dependency on US1 or US3. Can run beside US1
- **User Story 3 (Phase 5)**: Depends on T002. T006 also depends on T003. T007 also depends on T004. T006 and T007 depend on T005
- **Polish (Phase 6)**: Depends on the stories being present. T008 depends on T003 and T004. T009 depends on T008. T010 depends on T006 and T007

### User Story Dependencies

- **User Story 1 (P1)**: Starts after T002
- **User Story 2 (P1)**: Starts after T002. Independently testable on the panel
- **User Story 3 (P2)**: Adds icons and ornaments to the screens US1 and US2 already filled

### Parallel Opportunities

- T003 and T004 touch different files and can run together after T002
- T006 and T007 touch different files and can run together after T005 and their story tasks
- Do not run T005 beside T002. Both edit `game/presentation/copy.gd`
- Do not run T003 beside T006. Both edit `game/presentation/welcome.gd`
- Do not run T004 beside T007. Both edit `game/presentation/hud.gd`

### Parallel Example: after the phrase table (T002)

```text
T003 game/presentation/welcome.gd
T004 game/presentation/hud.gd
```

Then T005 on `game/presentation/copy.gd`, then:

```text
T006 game/presentation/welcome.gd
T007 game/presentation/hud.gd
```

Then T008 through T010.

---

## Implementation Strategy

### MVP First (User Story 1 Only)

1. Complete T001 and T002
2. Complete T003
3. Stop and check the title: 暗棋, 兩人對弈, 對電腦, then 休閒, 標準, 挑戰, and 返回

### Incremental Delivery

1. Phrase table
2. Chinese title
3. Chinese match panel
4. Icons and corner ornaments
5. Flow checks, headless suite, no picture files, then the four quickstart scenarios

---

## Notes

- [P] means a different file and no unfinished dependency
- Do not store a phrase id or an icon id in the match dictionary or the board string
- Commit after each task or after the parallel wave

## Phase 7: Convergence

- [X] T011 HIGH: In `game/presentation/hud.gd`, make the computer-match side line fit the 288 px panel content width at 1280×720 (it measures 290 px with two icons and two labels), for example by putting 你 and 對手 on separate rows, and confirm the measured minimum width of the panel column is at most the panel content width per FR-008, SC-004 and US3/AC3 (partial)
- [ ] T012 HIGH: Run `./play` at about 1280×720 and complete scenarios A through D in `specs/005-taiwan-menu-icons/quickstart.md`, checking every phrase and icon is visible, uncut, and clear of the board per T010, SC-004 and Constitution playability smoke check (partial)
- [X] T013 LOW: In `game/tests/flow_test.gd`, assert the panel phrases for a computer match before and after the first flip, red and black turns, and the 紅方勝, 黑方勝 and 和棋 result lines, using `show_match` with sample states per US2/AC1 through AC4 (partial)
