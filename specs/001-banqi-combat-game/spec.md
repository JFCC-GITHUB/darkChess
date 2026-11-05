# Feature Specification: Chinese Dark Chess (暗棋 / Banqi) with Fancy Fight Animations

**Feature Branch**: `001-banqi-combat-game`

**Created**: 2026-11-05

**Status**: Approved

**Input**: User description: "Let's do a 暗棋 1st with fancy fight animations for user vs user and user vs computer modes"

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Two-Player Local Dark Chess Match (User vs. User) (Priority: P1)

Two players sit at the same device to play a full game of Chinese Dark Chess (暗棋 / Banqi) on a 4x8 half-board with 32 shuffled face-down pieces. Players take turns flipping face-down pieces to reveal them or moving/capturing with their already-revealed pieces until one player eliminates all opposing pieces or leaves the opponent with no legal moves.

**Why this priority**: This establishes the complete core game loop, board state, piece hierarchy, and win/loss rules required by every other mode and visual layer.

**Independent Test**: Can be fully tested by starting a "Player vs. Player" match, flipping the first piece to assign colors, executing valid moves and rank-based captures across the 4x8 grid, verifying illegal moves are blocked, and playing through to a victory screen.

**Acceptance Scenarios**:

1. **Given** a newly started User vs. User match with 32 face-down pieces on a 4x8 grid, **When** Player 1 clicks/taps any face-down piece, **Then** the piece flips face-up, Player 1 is assigned that piece's color (Red or Black), Player 2 is assigned the opposite color, and the turn passes to Player 2.
2. **Given** it is a player's turn and they select one of their face-up pieces, **When** the piece is selected, **Then** all legal destination squares (adjacent empty squares and valid capture targets) are visually highlighted on the board.
3. **Given** a player selects a face-up non-Cannon piece, **When** they move it to an orthogonally adjacent square containing an enemy piece of equal or lower rank (or a Soldier capturing an enemy General), **Then** the enemy piece is captured and removed from the board, the attacking piece occupies the square, and the turn ends.
4. **Given** a player selects a face-up Cannon (包/炮), **When** they target an enemy piece along the same rank or file with exactly one intervening piece (face-up or face-down) as a screen, **Then** the Cannon jumps over the screen, captures the target piece regardless of the target's rank, and occupies its square.
5. **Given** a player attempts an invalid action (selecting an opponent's face-up piece, moving diagonally, moving a General onto a Soldier, or moving a Cannon to capture an adjacent piece without a screen), **When** they click the invalid target, **Then** the system rejects the move without changing the turn and keeps the board state intact.
6. **Given** a match in progress, **When** all 16 pieces of one color are captured OR the active player has zero legal moves (no face-down pieces left and all remaining pieces are blocked), **Then** the match ends immediately and displays the winner and match summary.

---

### User Story 2 - Single-Player Match Against Computer (User vs. Computer) (Priority: P2)

A solo player selects "User vs. Computer" mode and plays a complete game of Chinese Dark Chess against an automated computer opponent that flips pieces, evaluates captures, and responds on its turn automatically.

**Why this priority**: Enables solo playability so a single user can enjoy the game at any time without needing a second human player.

**Independent Test**: Can be fully tested by launching "Player vs. Computer" mode, making a human move (flip or slide), and verifying that the computer automatically executes a legal response within a natural pacing window until the game concludes.

**Acceptance Scenarios**:

1. **Given** the main menu or mode selector, **When** the user starts a "User vs. Computer" match and takes the first turn by flipping a piece, **Then** the human player is assigned the revealed color, the computer is assigned the opposite color, and the computer automatically takes the next turn.
2. **Given** it is the computer's turn, **When** the computer selects an action, **Then** it pauses briefly (0.4s–1.0s) so the user can follow the board state, clearly highlights the piece it flips or moves, and executes only legal moves according to standard Banqi rules.
3. **Given** the computer initiates a capture against a human piece, **When** the capture executes, **Then** the fancy fight animation plays just as it does for human captures before control returns to the human player.
4. **Given** the user selects a difficulty level (Casual / Standard / Challenging) before starting a User vs. Computer match, **When** the match runs, **Then** the computer adjusts its decision depth (from opportunistic captures on Casual to prioritizing piece safety, high-value captures, and avoiding bad flips on Challenging).

---

### User Story 3 - Fancy Fight Animations on Piece Capture (Priority: P3)

Whenever any piece captures an opposing piece (in either User vs. User or User vs. Computer mode), an expressive combat animation plays to dramatize the clash based on the attacking and defending pieces.

**Why this priority**: Delivers the signature visual excitement requested by the user ("fancy fight animations") that differentiates this game from a plain static board.

**Independent Test**: Can be tested independently by triggering piece captures of different ranks (e.g., General vs. Chariot, Soldier assassinating General, Cannon long-range bombardment, equal-rank mutual clash) and verifying the combat animation, visual impact effects, and clean return to the board state.

**Acceptance Scenarios**:

1. **Given** an attacking piece legally captures a defending enemy piece, **When** the capture is confirmed, **Then** a stylized combat sequence triggers showing the attacker striking/clashing with the defender, impact effects (sparks, shockwaves, slash/blast visuals), and the defeated piece shattering or retreating into the captured tray.
2. **Given** a special capture occurs—specifically a Soldier (兵/卒) defeating a General (帥/將), a General (帥/將) overpowering a high-ranking piece, or a Cannon (包/炮) launching a long-range strike over a screen—**When** the fight animation plays, **Then** the animation displays a distinct signature effect matching that combat archetype (e.g., giant-slayer critical strike for Soldier vs. General, artillery bombardment arc for Cannon).
3. **Given** a fight animation is currently playing, **When** the user clicks/taps to skip OR toggles "Fast/Skip Animations" in the match controls, **Then** the animation either fast-forwards/skips immediately to the resolved board state without corrupting the turn order or piece positions.

---

### Edge Cases

- **Cannon movement vs. capture**: Under standard Taiwan Banqi rules, a Cannon (包/炮) moves 1 step orthogonally to an adjacent empty square like other pieces, but MUST jump over exactly one intervening piece (face-up or face-down) along a rank or file to capture; it cannot capture an adjacent piece directly.
- **Equal-rank capture**: An attacking piece of equal rank captures and survives (the attacker replaces the defender on its square; it is not mutual destruction).
- **Soldier vs. General cycle**: A Soldier (lowest rank, 1) can capture a General (highest rank, 7), whereas a General CANNOT capture an enemy Soldier (attempting to move a General onto a Soldier is an illegal move).
- **Cannon vs. Soldier/General**: A Cannon jumping over a screen can capture ANY enemy piece, including a General, and a General or Soldier can capture an adjacent enemy Cannon.
- **Stalemate / No legal moves**: If all face-down pieces have been flipped and the active player's remaining pieces are completely boxed in with no legal moves or captures, that player loses the game.
- **Draw by repetition / Prolonged non-capture**: If 50 consecutive turns (100 plies) occur without any piece being flipped or captured, the game ends in a draw (or players can mutually agree to a draw / restart).
- **Input during animation or AI turn**: User clicks on the board while a fight animation is playing or while the computer is computing its move MUST NOT trigger premature moves or desynchronize the turn state.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: System MUST provide a 4x8 Chinese Dark Chess (暗棋 / Banqi) board populated with all 32 standard Xiangqi pieces (16 Red, 16 Black) randomly shuffled and placed face-down at the start of each match.
- **FR-002**: System MUST enforce the standard piece inventory and 7-tier combat rank hierarchy for both Red and Black:
  - Rank 7: General (帥 / 將) × 1 — captures Ranks 7, 6, 5, 4, 3, 2 (cannot capture Rank 1 Soldier).
  - Rank 6: Advisor (仕 / 士) × 2 — captures Ranks 6, 5, 4, 3, 2, 1.
  - Rank 5: Elephant (相 / 象) × 2 — captures Ranks 5, 4, 3, 2, 1.
  - Rank 4: Chariot (俥 / 車) × 2 — captures Ranks 4, 3, 2, 1.
  - Rank 3: Horse (傌 / 馬) × 2 — captures Ranks 3, 2, 1.
  - Rank 2: Cannon (炮 / 包) × 2 — moves 1 square orthogonally to an empty square; captures ANY rank (7 down to 1) by jumping over exactly one intervening piece along the same row or column.
  - Rank 1: Soldier (兵 / 卒) × 5 — captures Rank 1 (Soldier) and Rank 7 (General) only.
- **FR-003**: System MUST assign player colors dynamically on the first turn of the match: the first player's flipped piece determines their color (Red or Black), and the second player (or computer) receives the opposite color.
- **FR-004**: System MUST allow the active player on their turn to either (a) flip any face-down piece on the board, or (b) select one of their own face-up pieces and move it to a legal destination square (adjacent empty square or valid capture target).
- **FR-005**: System MUST visually highlight all valid move and capture destination squares when the active player selects one of their face-up pieces, and distinguish normal moves from capture targets.
- **FR-006**: System MUST support **User vs. User** (local two-player pass-and-play on the same device) and **User vs. Computer** (single-player vs. automated AI opponent) game modes selectable from the game menu.
- **FR-007**: In User vs. Computer mode, the computer opponent MUST automatically execute a legal flip, move, or capture on its turn and support at least two selectable difficulty tiers (e.g., Casual and Challenging).
- **FR-008**: System MUST trigger a fancy fight animation whenever a piece captures an opposing piece, featuring distinct visual choreography/effects based on combat context (standard melee clash, Cannon long-range artillery strike, General royal strike, and Soldier-vs-General giant-slayer critical strike).
- **FR-009**: System MUST allow players to skip an active fight animation on click/tap or toggle a "Fast/Skip Fight Animations" setting at any time during a match.
- **FR-010**: System MUST display real-time match status, including current turn indicator, each player's assigned color, captured pieces tray (graveyard) for both sides, move history/last-move indicator, and a consecutive non-capture turn counter.
- **FR-011**: System MUST detect and announce game-over conditions: Victory/Defeat (all 16 enemy pieces captured or opponent has no legal moves), Draw (50 consecutive turns / 100 plies without a flip or capture), or player Resignation/Restart.
- **FR-012**: System MUST support undoing the last turn (in User vs. Computer mode, undoing both the computer's response and the user's preceding move; in User vs. User mode, undoing the last ply) and starting a new game at any time.

### Key Entities *(include if feature involves data)*

- **Board (4x8 Grid)**: Consists of 32 squares arranged in 4 rows by 8 columns; each square holds either a Piece (face-down or face-up) or is empty.
- **Piece**: Represents one of the 32 Xiangqi pieces with attributes: `id`, `color` (Red/Black), `type` (General, Advisor, Elephant, Chariot, Horse, Cannon, Soldier), `rank` (1–7), `character` (Traditional Chinese label), `isRevealed` (boolean), and `isCaptured` (boolean).
- **Match State**: Tracks `mode` (User vs. User or User vs. Computer), `aiDifficulty`, `activeTurn` (Player 1 / Player 2), `playerColors` (assigned after first flip), `moveHistory` (list of flips, moves, and captures for undo/replay), `nonCaptureCounter` (plies since last flip or capture), and `status` (In-Progress, Animating, Victory, Draw).
- **Fight Animation Event**: Describes a capture encounter with `attackerPiece`, `defenderPiece`, `fromSquare`, `toSquare`, `screenSquare` (if Cannon capture), and `animationArchetype` (Melee, Artillery, Royal, GiantSlayer).

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Two players can complete a full User vs. User match from initial piece flip to victory/draw screen with 100% adherence to standard Chinese Dark Chess rules and zero illegal moves permitted.
- **SC-002**: A single player can complete a full User vs. Computer match where the computer responds to every player turn within 1.5 seconds (including natural pacing delay) without freezing the interface.
- **SC-003**: 100% of piece captures trigger a visible fight animation that completes within 1.5 seconds by default (or under 0.2 seconds when skipped/fast-mode is enabled) and transitions cleanly to the updated board state.
- **SC-004**: Players can identify their own pieces, legal move targets, current turn owner, and remaining/captured piece counts at a glance without external instructions.

## Assumptions

- **Rule Variant**: Standard Taiwanese Banqi (台灣暗棋) rules are used as the default ruleset because it is the most widely played Chinese Dark Chess variant:
  - Pieces move 1 step orthogonally (no chain-flipping or multi-square chariot slides).
  - Cannon (包/炮) moves 1 step orthogonally to an empty square, and captures any rank by jumping over exactly 1 intervening piece along a row or column.
  - Equal ranks can capture each other (attacker wins and occupies the square).
- **Platform & Controls**: The game runs as an interactive desktop/mobile-friendly application supporting mouse clicks and touch taps (click/tap to flip, click/tap to select piece, click/tap destination square to move/attack).
- **Multiplayer Scope**: "User vs. User" refers to local two-player pass-and-play on the same screen/device for the initial release; online networked matchmaking is out of scope for this first feature.
