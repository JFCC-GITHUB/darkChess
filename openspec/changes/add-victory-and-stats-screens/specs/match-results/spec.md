# Spec Delta

## Purpose
Give every finished match a clear ending moment: a victory screen that states the outcome and summarizes the match.

## ADDED Requirements

### Requirement: Result screen on match end
The game SHALL show a result screen when a match ends by win, loss, draw or resignation, after any capture fight in progress has finished.

#### Scenario: Win by capture
- **WHEN** a move leaves one side with no pieces and the last fight has finished
- **THEN** the result screen appears naming the winning side

#### Scenario: Computer match from the player's view
- **WHEN** a computer match ends
- **THEN** the screen says whether the player won or lost, not only which color won

#### Scenario: Draw
- **WHEN** a match ends by the quiet-ply limit
- **THEN** the result screen shows a draw

#### Scenario: Resignation
- **WHEN** a player resigns
- **THEN** the result screen shows the other side as winner and states resignation as the reason

### Requirement: Match summary
The result screen SHALL show the number of moves played, the pieces each side captured, and how the match ended.

#### Scenario: Summary contents
- **WHEN** the result screen is shown
- **THEN** it lists total moves, captured pieces for red and for black, and the end reason

### Requirement: Result screen actions
The result screen SHALL offer starting a new match, viewing stats, and viewing the final board, operable by keyboard and mouse.

#### Scenario: View final board
- **WHEN** the player chooses to view the board
- **THEN** the screen closes and the finished board is shown with undo, resign and new match still available as before

#### Scenario: New match
- **WHEN** the player chooses a new match
- **THEN** the game returns to the title menu

### Requirement: Result screen text
All text on the result screen SHALL be in Traditional Chinese.

#### Scenario: Language
- **WHEN** the result screen is shown
- **THEN** every label uses Traditional Chinese
