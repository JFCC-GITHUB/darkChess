# Spec Delta

## Purpose
Keep a lasting record of finished matches and show the player's win rate and status on a stats screen.

## ADDED Requirements

### Requirement: Record finished matches
The game SHALL record each match that ends by win, loss, draw or resignation exactly once.

#### Scenario: Computer match counted
- **WHEN** a computer match ends
- **THEN** the match is added to the player's totals under its difficulty, as a win, loss or draw for the human

#### Scenario: Resignation is a loss
- **WHEN** the player resigns a computer match
- **THEN** it is recorded as a loss

#### Scenario: Abandoned match
- **WHEN** the player returns to the title before the match ends
- **THEN** nothing is recorded

#### Scenario: Undo after the end
- **WHEN** a finished match is undone, then finished again
- **THEN** the match is recorded once, with its final outcome only

#### Scenario: Two-player match
- **WHEN** a two-player match ends
- **THEN** it counts as a game played and increases red wins, black wins or draws, and does not change the personal win rate

### Requirement: Stats survive restarts
Recorded stats SHALL persist between sessions on the same device.

#### Scenario: Restart
- **WHEN** the game is closed and opened again
- **THEN** the stats screen shows the same totals

#### Scenario: Unreadable record
- **WHEN** the stored record is missing or damaged
- **THEN** the game starts with empty stats and still works

### Requirement: Stats screen
The game SHALL provide a stats screen, reachable from the title menu and the result screen, showing games played, wins, losses, draws, win rate, current win streak and best win streak, overall and for each computer difficulty.

#### Scenario: Win rate
- **WHEN** the player has 3 wins, 1 loss and 1 draw in computer matches
- **THEN** the win rate shows 60% (wins divided by games played)

#### Scenario: No games yet
- **WHEN** no matches are recorded
- **THEN** the screen shows zero counts and a placeholder instead of a win rate, with no error

#### Scenario: Streaks
- **WHEN** the player wins two computer matches in a row after a loss
- **THEN** the current streak is 2, and the best streak is at least 2

### Requirement: Reset stats
The stats screen SHALL let the player clear all stats after a confirmation.

#### Scenario: Confirmed reset
- **WHEN** the player confirms the reset
- **THEN** all counts return to zero

#### Scenario: Cancelled reset
- **WHEN** the player cancels the confirmation
- **THEN** the stats are unchanged

### Requirement: Stats screen text
All text on the stats screen SHALL be in Traditional Chinese.

#### Scenario: Language
- **WHEN** the stats screen is shown
- **THEN** every label uses Traditional Chinese
