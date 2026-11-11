# Feature Specification: Desktop Wide Board

**Feature Branch**: `004-desktop-wide-board`

**Created**: 2026-11-11

**Status**: Draft

**Input**: User description: "Desktop window for a PC game. Show the 32 squares with the long side horizontal, 8 across and 4 down, in a window about 1280×720 or larger. Keep the cream discs and the current rules and board string. Put turn, trays, and buttons in a side panel, as on https://jacoblincool.github.io/banqi/ and the Pao 8×4 board."

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A wide board on a desktop window (Priority: P1)

A player starts a match on a PC and sees a Banqi board that is wider than it is tall: eight squares across and four squares down. The window is a desktop size, about 1280 by 720 or larger, so the pieces are comfortable to read. The cream field, dark grid, blue-gray face-down discs, and white face-up discs stay as they are.

**Why this priority**: The current window is a tall phone shape. The player asked for a PC layout with the long side of the board running left to right.

**Independent Test**: Start a match. Confirm the window is at least 1280 by 720, count 8 squares across and 4 down, and confirm the cream discs. Place a known match record and confirm the first line of four from the old tall picture is the left column.

**Acceptance Scenarios**:

1. **Given** a new match, **When** the board is shown, **Then** the window is at least 1280 by 720, all 32 squares are visible at once, and they form 8 columns and 4 rows with the long side horizontal.
2. **Given** today's tall picture, read as eight lines of four squares from top to bottom, **When** that same match is shown on the wide board, **Then** the first line is the leftmost column from top to bottom, and each following line is the next column to the right.
3. **Given** a face-down piece and a face-up piece of each side, **When** the player looks at the wide board, **Then** face-down discs are still matching blue-gray rounds with no character, and face-up discs are still off-white with a red character for Red and a black character for Black, on one cream field with a dark grid and a warmer frame.

---

### User Story 2 - Status and buttons beside the board (Priority: P1)

During a match the player reads the turn, the colors, the quiet-ply count, and the captured pieces in a panel to the right of the board, and reaches Undo, Resign, New match, and Fast/Skip Fight Animations there. The panel does not cover any square. The board remains the main view.

**Why this priority**: A wide board only helps if the controls sit beside it, the way the cited web games place them, instead of in a strip under a tall board.

**Independent Test**: Start a match, capture one piece, and enlarge the window. Confirm every status line and button is in the right-hand panel, every square stays visible, and the board stays 8 by 4.

**Acceptance Scenarios**:

1. **Given** a match in progress, **When** the player looks to the right of the board, **Then** the panel shows the turn, each player's color, the quiet-ply count, both captured trays, Undo, Resign, New match, and Fast/Skip Fight Animations, in the same cream, ink, blue-gray, and red theme, and no control covers a square.
2. **Given** one or more captured pieces, **When** the trays update, **Then** those pieces stay in the side panel with their characters and side colors, and all 32 squares of the board remain visible.
3. **Given** a window larger than 1280 by 720, **When** the player looks at the match, **Then** the board and the panel stay side by side, the board is still exactly 8 by 4, and both areas grow so the board remains the main view.

---

### User Story 3 - The same game on the wide picture (Priority: P1)

Turning the picture does not change the rules or the written match record. A click acts on the square the player sees. The title still fills the wide window and does not deal pieces until the player confirms a way to play. Fights still play over the board.

**Why this priority**: The player asked to keep the current rules and the current match record. A wide picture that moved neighbors or reordered a saved game would be a different game.

**Independent Test**: Replay a known record and the same moves, and confirm the written record matches the game before this feature. Click a visible square, open the title, and watch one capture.

**Acceptance Scenarios**:

1. **Given** a written match record the game already accepts, **When** it is shown and the same moves are played, **Then** the record's text stays in today's order, and the same moves still produce the same record as before this feature.
2. **Given** a piece the player can see, **When** the player chooses that square and then a destination, **Then** the action applies to those visible squares, and legal destinations and the last move stay marked on the cream squares without recoloring them.
3. **Given** the game has just opened, **When** the title is shown, **Then** the wide window is the cream page, the choices are still two players and versus computer, one row is marked in red, and no pieces are dealt until the player confirms.
4. **Given** a capture, **When** the fight plays, **Then** it plays over the board in the same four kinds and the same timing, the side panel stays in place, and the board underneath is the updated wide board when the fight ends.

---

### Edge Cases

- The opening deal is 32 face-down discs. They fill 8 columns and 4 rows, and discs of both sides still look the same.
- A cannon capture runs along a row of eight or a column of four. The screen is still exactly one piece, face-down or face-up, on that straight line.
- Many pieces are captured. The trays grow inside the side panel, and the board does not shrink below a readable 8 by 4 or slide off the window.
- The match ends in a win or a draw. The result is readable in the side panel, and the board stays visible.
- Undo restores the previous picture on the wide board, including which pieces are face down.
- New match returns to the title. The board stays hidden until the next confirmation.
- A fast or skipped fight still ends on the updated wide board and uses the same colors as the full fight.
- The last line of four from the old tall picture is the rightmost column. Pieces that shared an edge still share an edge.
- A window larger than 1280 by 720 does not add squares, a second board, or a second row of controls under the board.
- A destination mark and a last-move mark can fall on the same square. Both stay visible, and the square stays cream.
- The title, the strength list, and a return to the title keep the wide cream page. The side panel is only for a match in progress.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The play window MUST open at 1280 by 720 or larger. The player MUST see the whole board and the side panel together without scrolling.
- **FR-002**: During a match the 32 squares MUST be shown as 8 columns and 4 rows, with the long side horizontal. Read today's tall picture as eight lines of four squares from top to bottom: the first line MUST be the leftmost column from top to bottom, and each following line MUST be the next column to the right.
- **FR-003**: The board MUST stay one warm cream field with thin dark lines and a warmer frame. Adjacent squares MUST NOT alternate colors. Face-down pieces MUST stay matching round blue-gray discs with no character. Face-up pieces MUST stay round off-white discs with a red rim and red character for Red, and a dark rim and black character for Black.
- **FR-004**: During a match, the turn, each player's color, the quiet-ply count, the result when the match is over, both captured trays, Undo, Resign, New match, and Fast/Skip Fight Animations MUST appear in a panel to the right of the board. That panel MUST use the cream, dark ink, blue-gray, and red theme. It MUST NOT cover a square, and those controls MUST NOT sit in a strip underneath a tall board.
- **FR-005**: The written match record MUST keep today's order and meaning. The same starting arrangement and the same moves MUST produce the same record as before this feature. Movement, capture, color from the first flip, the cannon's exactly-one-piece screen, soldier and general, the computer opponent, undo, resign, and the draw at 100 quiet plies MUST behave as they do today.
- **FR-006**: Choosing a square MUST affect the square the player sees there. Legal destinations and the last action MUST stay visible on the cream field and MUST NOT recolor a square into a second wood color or a solid green, red, or gold fill.
- **FR-007**: The title MUST fill the same wide window with the cream page, dark ink, and one red mark. It MUST still offer two players and versus computer, then casual, standard, and challenging, with a way back. It MUST NOT deal pieces before confirmation, and it MUST NOT show the match side panel.
- **FR-008**: The four fight kinds MUST remain distinct, MUST play over the board, and MUST leave the side panel in place. A full fight and a fast or skipped fight MUST keep today's timing and colors, and both MUST finish on the updated wide board.
- **FR-009**: When the player enlarges the window past 1280 by 720, the board and the side panel MUST stay side by side, the board MUST stay exactly 8 by 4, and the board MUST remain the main view.
- **FR-010**: This feature MUST NOT add a second board size, new piece types, online play, sound, a share link, a fullscreen control, or an analysis panel. The cited web pages are references for the wide board and the side panel only.

### Key Entities

- **Play window**: The desktop view. It opens at 1280 by 720 or larger. During a match it holds the wide board on the left and the side panel on the right. On the title it is one cream page.
- **Wide board**: The same 32 squares, shown 8 across and 4 down. Each old line of four is one column, starting at the left. Cream field, dark grid, and the current discs.
- **Side panel**: The match status and actions to the right of the board: turn, colors, quiet-ply count, result, captured trays, and the existing buttons.
- **Match record**: The text the game already writes for a position: the pieces in today's order, which are face down, and whose turn it is. This feature shows that record; it does not reorder it.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: At the opening size, the window measures at least 1280 by 720, and a viewer can count 8 squares across, 4 squares down, and see the side panel, with no scrolling and no square hidden.
- **SC-002**: For a known match record, all 32 pieces sit on the columns defined by FR-002: the first four in the record are the left column from top to bottom, and the last four are the right column from top to bottom.
- **SC-003**: A player can read the turn, both trays, and the result, and can reach Undo, Resign, New match, and Fast/Skip Fight Animations, without a control covering a square.
- **SC-004**: The same opening arrangement and the same sequence of moves produce the same written match record as the game did before this feature, including after undo.
- **SC-005**: On the 1280 by 720 window, a player can read the character on a face-up disc, and destination marks appear as soon as that piece is selected.
- **SC-006**: From the title through one flip, one capture, one fight, and a return to the title, the window stays wide, the match board stays 8 by 4, and no pieces are dealt on the title.

## Assumptions

- The opening window is 1280 by 720. Larger windows keep the same side-by-side layout. A window smaller than 1280 by 720 is not a target.
- The board is on the left and the panel is on the right, both visible at once. That matches a left-to-right reading of the cited web games, which put the wide board in the middle of the view and the controls beside it.
- The wide picture is today's tall board stood on its side as columns. Eight lines of four become eight columns of four, the first line on the left and the first square of each line at the top. Pieces that shared an edge still share an edge, so a cannon line stays straight. The written record is not rewritten as eight-across text.
- The side panel keeps every status line and button the match already has, including the quiet-ply count, the win or draw line, and Fast/Skip Fight Animations. It does not add the extra controls from the web pages.
- The cited pages, https://jacoblincool.github.io/banqi/ and the Pao 8-across by 4-down board, decide placement only. Analysis, sharing, sound, peer play, and fullscreen are out of scope.
- The cream paper, dark ink, blue-gray discs, red and black writing, and rim marks stay as they are. This feature does not invent a new art style.
- The title is a full-page list on the wide window. The side panel appears only after a way to play is confirmed.
- Fights stay on the board. Their length stays as it is today: a full fight, and a fast or skipped fight that ends sooner.
- One person plays at this machine, either two players or against the computer. No phone layout and no second game are in scope.
