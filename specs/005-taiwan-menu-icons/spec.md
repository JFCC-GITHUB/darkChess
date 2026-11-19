# Feature Specification: Taiwan Menu and Icons

**Feature Branch**: `005-taiwan-menu-icons`

**Created**: 2026-11-19

**Status**: Draft

**Input**: User description: "add Taiwanese menu and ui. Make it look more pretty and use some pic/pixel pic to make the text with icons"

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A menu in Taiwan Traditional Chinese (Priority: P1)

A player in Taiwan opens the game and reads the title in the written Chinese used in Taiwan. The title still says 暗棋. The choices say 兩人對弈 and 對電腦. Choosing 對電腦 shows 休閒, 標準, 挑戰, and 返回. The red mark still shows which row is selected. Confirming a row starts that way to play, and 返回 goes back without dealing pieces.

**Why this priority**: The player asked for a Taiwanese menu. Today those rows are English, so the first screen is the wrong language.

**Independent Test**: Open the title. Read every row. Confirm 兩人對弈 deals a match. Open 對電腦, choose 返回, and confirm no pieces are dealt. Then confirm 休閒, 標準, and 挑戰 each start a match against the computer.

**Acceptance Scenarios**:

1. **Given** the title, **When** the game opens, **Then** the player sees 暗棋, 兩人對弈, and 對電腦, and does not see the English words "Two players" or "Versus computer".
2. **Given** the title, **When** the player confirms 對電腦, **Then** the rows are 休閒, 標準, 挑戰, and 返回.
3. **Given** the strength list, **When** the player confirms 返回, **Then** the title returns and no pieces are dealt.
4. **Given** the title, **When** the player confirms 兩人對弈, **Then** a two-player match starts. **When** the player confirms 休閒, 標準, or 挑戰, **Then** a match against the computer starts at that strength.

---

### User Story 2 - Match words in the same Chinese (Priority: P1)

During a match the side panel speaks the same written Chinese. The player can read whose turn it is, which side each person has, what has been captured, how many quiet moves have passed, and whether the match is won or drawn. The buttons say 悔棋, 認輸, and 新局. The fight control says 加快或略過戰鬥. Piece characters on the board stay the traditional characters already in use.

**Why this priority**: A Chinese menu with an English match panel still leaves the game in English for the whole match.

**Independent Test**: Start a match and read the panel before the first flip, after a flip, after a capture, after a win, and after a draw. Use 悔棋, 認輸, and 新局 and confirm each still does what it does today.

**Acceptance Scenarios**:

1. **Given** a new match before the first flip, **When** the panel is shown, **Then** the turn reads 回合：尚未分邊. In a two-player match the sides read 紅方對黑方. Against the computer the sides read 你：尚未分邊 and 對手：尚未分邊.
2. **Given** the first flip was red, **When** the panel updates, **Then** the turn reads 回合：紅方. Against the computer the sides read 你：紅方 and 對手：黑方. A black first flip swaps those two sides.
3. **Given** a capture, **When** the trays update, **Then** the captions read 紅方吃子 and 黑方吃子, and the captured characters are unchanged.
4. **Given** play is under way, **When** the quiet count changes, **Then** the line reads 未吃子步數 followed by that count. **When** red wins, the result reads 紅方勝. **When** black wins, the result reads 黑方勝. **When** the match is drawn, the result reads 和棋. During play that result line is empty.
5. **Given** a match, **When** the player uses 悔棋, 認輸, 新局, or 加快或略過戰鬥, **Then** undo, resign, a new match, and the faster or skipped fight behave as they do today.

---

### User Story 3 - A pixel icon beside each phrase (Priority: P2)

Each menu row and each match phrase has a small pixel picture beside the words. The icon and the words are visible together. The pictures make the cream page feel decorated, and a player can tell the rows and buttons apart by the picture as well as by the words. The wide board, the discs, and the grid stay as they are.

**Why this priority**: The player asked for a prettier screen and for pixel pictures used with the text. The language still has to be right if the pictures are late.

**Independent Test**: Open the title and a match. Count one distinct pixel icon for every phrase in the phrase list. Confirm the words are still readable and no icon covers a square.

**Acceptance Scenarios**:

1. **Given** the title, **When** the rows are shown, **Then** 兩人對弈, 對電腦, 休閒, 標準, 挑戰, and 返回 each have their own pixel icon beside the words.
2. **Given** a match, **When** the panel is shown, **Then** the turn, the sides, both trays, the quiet count, 悔棋, 認輸, 新局, and 加快或略過戰鬥 each have their own pixel icon beside the words. A win or a draw shows the result icon with 紅方勝, 黑方勝, or 和棋.
3. **Given** the desktop window, **When** the title or the panel is shown, **Then** a pixel ornament decorates that area in the existing cream, ink, red, and blue-gray colors, and the ornament does not cover the words, the red mark, or a board square.
4. **Given** an icon cannot be shown, **When** the player looks at that row or control, **Then** the Traditional Chinese words are still there and the control still works.

---

### Edge Cases

- Before the first flip, no English word such as "unassigned", "red", or "black" appears. The panel uses 尚未分邊, 紅方, and 黑方.
- An empty tray still shows 紅方吃子 or 黑方吃子 and its icon. The captured characters, when there are any, stay on that side's line and stay inside the panel.
- Sixteen captured characters on one side still fit in the panel together with the Chinese caption and the icon. The board does not shrink and no square slides off the window.
- The result line is absent during play. It appears only for 紅方勝, 黑方勝, or 和棋.
- 返回 does not deal pieces. 新局 hides the board and the panel and returns to the Chinese title.
- The red selection mark on the title stays visible on top of the cream page and is not covered by an icon or an ornament.
- A missing icon does not remove the words, move the row, or block confirm, undo, resign, a new match, or the fight control.
- The ornament and the icons stay on the title or in the side panel. They do not cover a square, a disc, a destination mark, or a fight on the board.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The title and the match panel MUST show the phrases in this list, in Traditional Chinese as written in Taiwan, and MUST NOT show the English phrase each one replaces:

  | Traditional Chinese | Replaces |
  |---------------------|----------|
  | 暗棋 | the game title, kept |
  | 兩人對弈 | Two players |
  | 對電腦 | Versus computer |
  | 休閒 | Casual |
  | 標準 | Standard |
  | 挑戰 | Challenging |
  | 返回 | Back |
  | 回合：尚未分邊 | Turn: unassigned |
  | 回合：紅方 | Turn: red |
  | 回合：黑方 | Turn: black |
  | 紅方對黑方 | Red: red Black: black |
  | 你：尚未分邊 | You: unassigned |
  | 對手：尚未分邊 | Opponent: unassigned |
  | 你：紅方 | You: red |
  | 你：黑方 | You: black |
  | 對手：紅方 | Opponent: red |
  | 對手：黑方 | Opponent: black |
  | 紅方吃子 | Red captured |
  | 黑方吃子 | Black captured |
  | 未吃子步數 | Quiet plies |
  | 紅方勝 | red wins |
  | 黑方勝 | black wins |
  | 和棋 | Draw |
  | 悔棋 | Undo |
  | 認輸 | Resign |
  | 新局 | New match |
  | 加快或略過戰鬥 | Fast/Skip Fight Animations |

- **FR-002**: The title MUST still offer two ways to play, then the three computer strengths and a way back. Confirming a way to play MUST deal a match. 返回 MUST NOT deal pieces. The same keys and the same red mark MUST still move and confirm the selection.
- **FR-003**: 悔棋, 認輸, 新局, and 加快或略過戰鬥 MUST keep today's actions: undo the last picture, resign, return to the title, and shorten or skip the fight. The quiet count, the trays, and the win or draw line MUST keep today's meaning.
- **FR-004**: Board piece characters MUST stay 帥仕相俥傌炮兵 for red and 將士象車馬包卒 for black. Captured characters in the trays MUST stay those same characters.
- **FR-005**: Every phrase in the FR-001 list except 暗棋 MUST be shown with its own small pixel icon beside the words. The icon and the words MUST be visible at the same time. Icons for different phrases MUST be visually distinct.
- **FR-006**: The title page and the side panel MUST each show a pixel ornament in the existing cream, ink, red, and blue-gray colors. The ornament is decoration. It MUST NOT be a control and MUST NOT cover the words, the red mark, or a board square.
- **FR-007**: Icons and ornaments MUST stay inside the title page or the side panel. The board MUST stay eight squares across and four down, on the left, with the panel on the right. Discs, the grid, destination marks, and fights MUST stay as they are.
- **FR-008**: At the desktop window, every phrase and its icon MUST fit without being cut off and without covering a square.
- **FR-009**: If an icon cannot be shown, the Traditional Chinese words MUST remain and the row or control MUST still work.
- **FR-010**: This feature MUST NOT add a language switch, a new way to play, sound, online play, a share link, a fullscreen control, or an analysis panel. The written match record and the rules MUST stay as they are.

### Key Entities

- **Phrase**: One line the player reads. It has the Traditional Chinese words from FR-001, the English words it replaces, and the place it appears (title or side panel).
- **Pixel icon**: A small pixel picture that belongs to one phrase. It sits beside those words and is not a second label.
- **Ornament**: A pixel decoration on the title page or the side panel. It has no action.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: On the title and during a match, all 27 phrases in the FR-001 list appear as written there. None of the English phrases in that list remain on those screens.
- **SC-002**: 26 phrases (every row except the title 暗棋) each show a distinct pixel icon beside the words at the same time. A person can pair each icon with its phrase without guessing.
- **SC-003**: A player can complete 兩人對弈 and one computer strength, including a flip, a legal move, a rejected illegal move, 悔棋, 認輸 or a finished match, and 新局, while every panel phrase stays in the FR-001 wording.
- **SC-004**: At a window of about 1280 by 720, every phrase and its icon fit in the title or the side panel. No icon or ornament covers a square.
- **SC-005**: The same match record still shows the same pieces, the same face-down squares, and the same win or draw as before this feature.

## Assumptions

- "Taiwanese" here means Traditional Chinese as written in Taiwan, not spoken Taiwanese and not Simplified Chinese. The earlier request was to make the interface 台灣的中文.
- The English phrases are replaced. This feature does not add a control to switch back to English.
- Pixel pictures accompany the words. They do not replace the words.
- The cream paper, dark ink, blue-gray discs, and red and black writing stay. The new pictures use that same set of colors. This feature does not invent a second palette and does not redraw the discs.
- The wide desktop window, the eight-by-four board, the side panel, the fights, and the rules stay as they are after the wide-board feature.
- The title 暗棋 is already the right words, so it does not need an icon.
- 未吃子步數 is the player-facing name for the quiet-move count that already leads to a draw. The count itself does not change.
- One person plays at this machine. No phone layout and no second game are in scope.
