# Feature Specification: One-Script Banqi Game

**Feature Branch**: `002-gdscript-migration`

**Created**: 2026-11-09

**Status**: Draft

**Input**: User description: "migrate all function to gdscripts. I think that will be more beautiful"

**Added 2026-11-11**: A welcome screen where the player picks how to play, in the style of an old arcade title menu.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Same match, one place to change it (Priority: P1)

A player starts a Chinese Dark Chess match and plays it exactly as they can today: flip a hidden piece, move, capture, undo, resign, or start again. A maintainer who wants to change a rule, the computer opponent, the board, or a fight scene edits that behavior in GDScript, in the file for that job, and sees the change in the same match, without opening a second language.

**Why this priority**: The requester wants the whole game in one script because that is easier to read and nicer to change. The player must not lose the match they already have.

**Independent Test**: Play a full local match from the opening flip through victory, defeat, or draw, using only the new game. Then change one published rule (for example, which ranks a Soldier may capture) in the GDScript file for that rule and confirm the board enforces the new rule on the next match.

**Acceptance Scenarios**:

1. **Given** a new match, **When** the first player flips a face-down piece, **Then** that piece's color becomes their color, the other side receives the opposite color, and every later action follows the same Dark Chess rules as the current game.
2. **Given** a face-up piece of the side to move, **When** the player selects it, **Then** empty steps and legal captures are marked, illegal destinations are refused, and the board does not change.
3. **Given** the rules, opponent, board, and fight scenes of a finished match, **When** a maintainer looks up any one of those behaviors, **Then** they find it in the GDScript file for that job and do not need a second language to change it.

---

### User Story 2 - Two players on one device (Priority: P1)

Two people pass one device back and forth, each taking a turn, until the match ends.

**Why this priority**: Pass-and-play is the smallest complete game. It proves the rules, the board, and the end of the match before the computer opponent is added.

**Independent Test**: Two people play from the first flip to a announced result with no computer turns.

**Acceptance Scenarios**:

1. **Given** pass-and-play is selected, **When** players alternate flips, moves, and captures, **Then** only the side to move can act, and a capture removes the defender and plays a fight scene.
2. **Given** a pass-and-play match in progress, **When** a player undoes, **Then** only the last ply is restored, including any piece that was captured.
3. **Given** one side has no pieces left, or has pieces but no legal action, or 100 plies have passed with no flip and no capture, or a player resigns, **When** that condition becomes true, **Then** the match announces victory or a draw and stops accepting moves.

---

### User Story 3 - A person against the computer (Priority: P2)

One person plays the computer. The computer answers with a legal action, and the person can take back both their move and the computer's answer.

**Why this priority**: The computer is part of the current game, but a two-player match is already useful without it.

**Independent Test**: Start a person-versus-computer match, flip or move, and receive a legal computer reply until the match ends. Undo once and confirm both the computer reply and the person's previous ply are gone.

**Acceptance Scenarios**:

1. **Given** a person-versus-computer match whose color has been assigned, **When** it is the computer's turn, **Then** the computer plays one legal flip, move, or capture, the board updates, and the person cannot act while that reply is being chosen.
2. **Given** at least two difficulty choices, **When** the person picks one before the match, **Then** the computer uses that choice for the whole match.
3. **Given** the computer has just replied, **When** the person undoes, **Then** both the computer's reply and the person's previous ply are restored.

---

### User Story 4 - Fights that stay readable (Priority: P3)

A capture shows a short fight that matches the kind of capture, then the board shows the result. The player can skip the fight.

**Why this priority**: The requester asked for a more beautiful game. The fight is the moment that should look clearer, after the rules already work.

**Independent Test**: Capture with an ordinary piece, with a Cannon jumping a screen, with a General, and with a Soldier taking a General. Each fight looks different, ends on the updated board, and can be skipped.

**Acceptance Scenarios**:

1. **Given** a legal capture, **When** it is committed, **Then** a fight plays and the captured piece appears in that side's captured tray when the fight ends.
2. **Given** a fight in progress, **When** the player skips it or has chosen fast fights, **Then** the fight ends at once and the board shows the result.
3. **Given** a Cannon capture, a General capture, a Soldier-takes-General capture, and any other capture, **When** each is played, **Then** the four fights are visually distinct.

---

### User Story 5 - Pick how to play from a title menu (Priority: P1)

The game opens on a title screen, the way an old arcade game does, before any pieces are dealt. A short list shows the ways to play. Exactly one row is marked. The player moves that mark and confirms. The board appears only after that confirmation.

**Why this priority**: Pass-and-play and the computer match both start from this choice. If the board appears first, the player never gets to pick.

**Independent Test**: Open the game, move the mark, confirm two players, and see a face-down board. Return to the title, confirm versus computer at a named strength, and see the computer answer after the first human action.

**Acceptance Scenarios**:

1. **Given** the game has just opened, **When** nothing has been confirmed, **Then** a title and a list are shown, exactly one row is marked, and the board is not shown.
2. **Given** the title list, **When** the player marks "two players" and confirms, **Then** a pass-and-play match starts with all pieces face-down.
3. **Given** the title list, **When** the player marks "versus computer" and confirms, **Then** a second list offers the strengths and a way back. Confirming a strength starts that match. Choosing back returns to the title list and does not deal pieces.
4. **Given** a match in progress or a finished match, **When** the player asks for a new match, **Then** the title list returns, one row is marked, and the previous pieces are gone.

---

### Edge Cases

- The first click is on an empty square or on a face-up enemy piece before the player has selected their own piece. Nothing about the match changes.
- A Cannon has no single screen between itself and the target, or the landing square is not the captured piece. The capture is refused.
- The player starts a new match while a fight is playing or while the computer is choosing. The old match is discarded and the title list returns. No new pieces are dealt until a way to play is confirmed again.
- The player moves the mark above the first row or below the last row. The mark stays on that end row.
- The player confirms "versus computer" and then goes back. No match starts.
- Undo is requested on the opening position, or when the computer is mid-reply. The board stays as it is until the reply finishes or the request is ignored.
- Skip is pressed when no fight is playing. The match is unchanged.
- The same position and the same sequence of choices always produce the same piece placement and the same results. A new match uses a new shuffle.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The migrated game MUST offer every player-facing behavior of the current Chinese Dark Chess game: the 4×8 board, the 32-piece set, color from the first flip, orthogonal one-step moves, rank capture, Cannon movement and screen capture, Soldier-takes-General, pass-and-play, play against the computer, fight scenes, skip or fast fights, turn and color display, captured trays, last-move marking, quiet-ply count, victory, draw at 100 quiet plies, resign, undo, and new match.
- **FR-002**: A maintainer MUST be able to change any of those behaviors, including the title menu, in GDScript only, split by job across `game/engine/` and `game/presentation/`. Rules, the computer opponent, the board, fight scenes, and the title menu MUST NOT require a second language.
- **FR-003**: Rule decisions MUST stay separate from pictures and sound, and MUST be checkable in an automated run that does not open a window. The same starting arrangement and the same actions MUST always yield the same result.
- **FR-004**: Illegal actions MUST be refused with the board left unchanged. The match MUST NOT stop or lose pieces because of a bad click.
- **FR-005**: The board MUST show whose turn it is, which pieces are that side's, where a selected piece may go, and where the last action happened, without a written manual.
- **FR-006**: Selecting a piece, marking destinations, and playing a non-computer action MUST show the result on the next frame, within 16 ms, and MUST NOT block the picture thread. The picture MUST keep updating while the computer chooses, and the computer's visible reply, including its natural pause, MUST finish within 1.5 seconds.
- **FR-007**: Every capture MUST show the updated board as soon as the capture is accepted, then play a fight that finishes within 1.5 seconds, or within 0.2 seconds when skipped or when fast fights are on. The fight MUST NOT delay that board update.
- **FR-008**: The previous program MUST be retired once the new game passes the same play checks. Players MUST have one game, not two copies to keep in step.
- **FR-009**: When the game opens, and whenever the player leaves a match to start another, the system MUST show a title list with exactly one marked row, and MUST NOT show the board until the player confirms a way to play.
- **FR-010**: The title list MUST offer two players and versus computer. Versus computer MUST open a second list with at least casual and challenging, the middle strength when it exists, and a back choice that does not start a match.
- **FR-011**: The player MUST be able to move the marked row and confirm it both from the keyboard and from a pointer. Confirming a way to play MUST start that match with a new shuffle.

### Key Entities

- **Board**: 32 squares, 4 by 8. Each square is empty or holds one piece, face down or face up.
- **Piece**: One of 32 pieces, with a side, a rank from Soldier through General, a face, and whether it has been captured.
- **Match**: Mode, computer strength, side to move, colors after the first flip, history for undo, quiet-ply count, and result.
- **Fight**: The attacker, the defender, the squares involved, and which of the four fight kinds applies.
- **Title menu**: The list on screen before a match. It is not part of the match. It remembers which row is marked and whether the player is choosing a way to play or a computer strength.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Two people can finish a pass-and-play match from the first flip to an announced victory or draw, and every accepted action matches the current Dark Chess rules. Across a scripted set of illegal clicks, none of them change the board.
- **SC-002**: In a person-versus-computer match, the computer's visible reply arrives within 1.5 seconds of the person's action on every turn of a full match, and the person can still see the board update during that wait.
- **SC-003**: Every capture in a sample that covers all four fight kinds shows a distinct fight that ends within 1.5 seconds, or within 0.2 seconds when skipped, and the tray and board match the result.
- **SC-004**: For each behavior named in FR-001, a maintainer can point to the GDScript file that implements it. A reviewer comparing the new match with the current match finds no missing player action.
- **SC-005**: A person who already knows the current game can start a match, flip, move, capture, undo, and read the result with no new instructions. In a five-person check, at least four complete that path on the first try.
- **SC-006**: A person opening the game for the first time can start two-player or versus-computer from the title list in under 15 seconds with no instructions. In a five-person check, at least four do so on the first try.

## Assumptions

- The behavior to preserve is the Chinese Dark Chess game already specified for this project, not a 9×10 palace-and-river game. This feature does not add online play, accounts, or new piece types.
- "More beautiful" means one readable script plus fight scenes that stay as clear as today's. The title screen is the exception the requester added: it behaves like an old arcade menu. The board and the four fights do not take on a new art style. Fight kinds stay ordinary clash, Cannon strike, General strike, and Soldier-takes-General.
- "Game plan" means the way to play chosen on that title menu: two players on one device, or one player against the computer at a chosen strength. It does not add a second board game, a saved campaign, or accounts.
- The requester's named script, and the game application that normally runs it, is the only language used for rules, opponent, board, and fights. Planning records that name. This specification accepts the result when play matches and a maintainer does not need a second language.
- The computer still offers at least the current casual and challenging strengths. A middle strength may remain if it already exists.
- One person plays locally. The game is not built for many people on one match at the same time.
- The old program is removed only after the play checks pass, so there is no period with two games to maintain.
