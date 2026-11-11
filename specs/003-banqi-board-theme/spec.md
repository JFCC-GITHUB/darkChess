# Feature Specification: Traditional Banqi Board Theme

**Feature Branch**: `003-banqi-board-theme`

**Created**: 2026-11-11

**Status**: Draft

**Input**: User description: "the art style should be look like this. correct the whole color theme"

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A traditional dark-chess board (Priority: P1)

A player opens a match and sees a Banqi board like a physical 暗棋 set: one cream field, a dark line grid, round blue-gray pieces while they are face down, and round white pieces with red or black writing once they are face up. The board is not a light-and-dark checkerboard.

**Why this priority**: The current board reads as Western chess. The reference picture is the look the player asked for, and the board is what they look at for the whole match.

**Independent Test**: Start a match and compare the opening board with the reference: one cream field, dark lines, and 32 blue-gray discs. Flip one red piece and one black piece and confirm white discs, red writing, and black writing.

**Acceptance Scenarios**:

1. **Given** a new match, **When** the board is shown, **Then** every square is the same warm cream, separated by thin dark lines, with a warmer frame around the grid, and no square is a second wood color.
2. **Given** a face-down piece, **When** the player looks at it, **Then** it is a round blue-gray disc with no character, the same for both sides.
3. **Given** a face-up piece, **When** the player looks at it, **Then** it is a round off-white disc in the center of its square, with a traditional Chinese character, a red rim and red character for Red, and a dark rim and black character for Black.
4. **Given** an empty square, **When** the player looks at it, **Then** it shows only the cream field and the grid lines.

---

### User Story 2 - One color theme for the whole window (Priority: P1)

The title list, the status area, the captured trays, and the fight pictures use the same cream, ink, blue-gray, and red family as the board. A dark gray panel and a checkerboard wood theme do not remain beside the new board.

**Why this priority**: The player asked to correct the whole color theme, not only the squares.

**Independent Test**: Open the title, start a match, capture a piece, and look at the title, the board, the status area, and the fight. Every surface uses the cream paper, dark ink, blue-gray, and red accent, and none uses a checkerboard or a flat dark-gray panel.

**Acceptance Scenarios**:

1. **Given** the game has just opened, **When** the title list is shown, **Then** the page is warm cream paper with dark ink, one marked row, and a red accent on the mark, and the choices are still two players and versus computer.
2. **Given** a match in progress, **When** the player reads the turn, the colors, the trays, and the quiet-ply count, **Then** that area is the same cream and dark ink, and captured pieces keep their red or black characters.
3. **Given** a capture, **When** the fight plays, **Then** the fight uses the same cream, ink, blue-gray, and red family, and the four fight kinds are still distinct.

---

### User Story 3 - Marks that stay readable on the cream field (Priority: P2)

Selecting a piece, legal destinations, and the last move stay obvious on the single-color board. Those marks do not turn a square into a green, red, or gold checker square.

**Why this priority**: A one-color board still has to show whose turn it is, where a piece may go, and where the last action happened.

**Independent Test**: Select a face-up piece, confirm empty steps and captures are marked differently, move, and confirm the last action is marked, while every square stays cream.

**Acceptance Scenarios**:

1. **Given** a selected face-up piece, **When** legal destinations are shown, **Then** empty steps and captures are marked with a rim or a small mark inside the cream square, and the square itself stays cream.
2. **Given** a completed action, **When** the board settles, **Then** the squares of that action are marked without becoming a second wood color.

---

### Edge Cases

- A square is empty after a capture. It returns to cream and grid lines only. The captured piece appears in that side's tray with its character and color.
- Face-down pieces of both colors sit on the board together. Their discs match, so color is not revealed.
- The last-move mark and a destination mark can fall on the same square. Both remain visible, and the square stays cream.
- Fast or skipped fights still end on the updated board. The short fight uses the same colors as the long fight.
- The title list, the strength list, and a return to the title keep the cream theme. No pieces are dealt until a way to play is confirmed.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The board MUST be one warm cream field divided by thin dark lines into 4 columns and 8 rows, with a warmer frame around the grid. Adjacent squares MUST NOT alternate between two colors.
- **FR-002**: A face-down piece MUST be a round blue-gray disc with no character. Every face-down disc MUST look the same.
- **FR-003**: A face-up piece MUST be a round off-white disc centered in its square. Red MUST use a red rim and a red traditional Chinese character. Black MUST use a dark rim and a black traditional Chinese character.
- **FR-004**: An empty square MUST show only the cream field and the grid lines.
- **FR-005**: The title list, the match status, the captured trays, and the fights MUST use the same cream, dark ink, blue-gray, and red accent. The window MUST NOT keep a dark-gray panel or a checkerboard wood theme.
- **FR-006**: The title list MUST still offer two players and versus computer, with one marked row, and MUST NOT deal pieces before confirmation. The mark MUST use the red accent.
- **FR-007**: Selecting a piece, legal destinations, and the last action MUST stay visible on the cream field. Those marks MUST NOT recolor a square into a second wood color or into a green, red, or gold fill that covers the square.
- **FR-008**: Turn, side colors, captured pieces, quiet-ply count, victory, and draw MUST remain readable in dark ink on the cream status area. Captured pieces MUST keep the character and the red or black side they had on the board.
- **FR-009**: The four fight kinds MUST remain distinct and MUST finish on the updated cream board. A skipped or fast fight MUST use the same colors and MUST NOT change the match.
- **FR-010**: Piece movement, capture, color from the first flip, the computer opponent, undo, resign, and new match MUST behave as they do today. This feature changes only what the player sees.

### Key Entities

- **Board field**: The cream surface, the dark grid, and the warmer frame. It does not store pieces.
- **Piece disc**: Round. Face down it is blue-gray and blank. Face up it is off-white, with a red or black rim and a traditional Chinese character.
- **Theme**: The shared cream, dark ink, blue-gray, and red accent used by the title, the board, the status area, and the fights.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: On a new board, all 32 squares are the same cream, and a viewer cannot point to a checkerboard pair of light and dark squares.
- **SC-002**: All 32 opening pieces are matching blue-gray discs. After one flip of each side, the red piece is white with red writing and the black piece is white with black writing.
- **SC-003**: A person who knows Banqi can name the board as 暗棋 rather than Western chess from the opening picture alone, in a five-person check, at least four times.
- **SC-004**: From the title through a capture and a fight, every screen stays in the cream, ink, blue-gray, and red family. No screen uses a dark-gray panel or alternating wood squares.
- **SC-005**: A player can still select a piece, see where it may go, and see the last action, and a sample of those marks leaves the underlying square cream.

## Assumptions

- The reference picture is the target: cream paper, thin dark grid, blue-gray face-down discs, white face-up discs, red characters for Red, black characters for Black, pieces centered in the squares.
- "The whole color theme" includes the title, the board, the status area, the trays, and the fights. It does not add a second game or change the rules.
- Characters stay the traditional names already used for each piece. The picture's 砲 and 炮 are the two cannon characters already assigned by side, not a new piece.
- Destination marks and last-move marks remain, drawn as rims or small marks so the cream field stays one color.
- The title still lists two players, then casual, standard, and challenging, with a way back. Only its colors change.
- No new piece types, board size, or online play are in scope.
