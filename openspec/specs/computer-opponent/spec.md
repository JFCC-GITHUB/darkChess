# computer-opponent Specification

## Purpose

Defines how the computer plays Banqi against a person: it sees only what a human opponent can see, offers several strength levels, and always answers with a legal move in a bounded time.

## Requirements

### Requirement: Computer sees only public information
The computer SHALL decide its moves using only information a human player has: face-up pieces, captured pieces, the full piece set, the side to move and the match history. It SHALL NOT use the identity of any face-down piece.

#### Scenario: Same decision whatever is hidden
- **WHEN** two positions have the same public information but different hidden piece identities under their face-down squares
- **THEN** the computer chooses the same move in both, at the same level

#### Scenario: Flips judged by chance
- **WHEN** the computer considers flipping a face-down piece
- **THEN** it values the flip by the pieces that could still be face-down, not by the piece actually there

### Requirement: Five strength levels
The title menu SHALL offer five computer strengths: 入門 (beginner), 休閒 (casual), 標準 (standard), 挑戰 (challenging) and 大師 (master), each selectable by keyboard and pointer.

#### Scenario: Choosing a level
- **WHEN** the player picks User vs. Computer and chooses one of the five levels
- **THEN** a match starts against the computer at that level

#### Scenario: Menu fits
- **WHEN** the strength list is shown at the minimum window size
- **THEN** all five levels and the back row are visible and reachable

### Requirement: Higher levels play stronger
A higher level SHALL win more games than a lower level against the same opponent over many matches.

#### Scenario: Level ordering by self-play
- **WHEN** each level plays a fixed set of seeded games against the next lower level, alternating sides
- **THEN** the higher level wins more than half of the decided games

### Requirement: Always a legal move in time
At every level the computer SHALL return a legal move for any position where one exists, within that level's time budget, and SHALL NOT freeze the interface while thinking.

#### Scenario: Time budget respected
- **WHEN** the computer is asked for a move at any level
- **THEN** it returns within its budget plus a small margin, and the move is legal

#### Scenario: Interface stays responsive
- **WHEN** the computer is thinking
- **THEN** the window keeps drawing and the player can still use the menu and options

### Requirement: Repeatable decisions
For a given position, level and seed, the computer SHALL choose the same move every time it is asked, as long as its time budget is not the limiting factor.

#### Scenario: Same position, same move
- **WHEN** the computer is asked twice for the same position and level with ample time
- **THEN** it returns the same move
