# Feature Specification: Game Audio and Sound Options

**Feature Branch**: `006-game-audio` (spec folder only; the work lands on master)

**Created**: 2026-11-19

**Status**: Draft

**Input**: User description: "add background music and sounds and relative options"

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Sounds that answer each action (Priority: P1)

A player flips a piece, slides one, captures, undoes, resigns, and finishes a match. Each of these makes a short, distinct sound, so the player can follow the game by ear as well as by eye. A fight makes a fight sound that lasts as long as the fight picture does. Choosing a row on the title and pressing a panel button also make a small click. A move the rules refuse makes a soft "no" sound and changes nothing.

**Why this priority**: Sound effects give feedback for every action and work on their own, without music or options. They are the smallest slice that makes the game feel alive.

**Independent Test**: Start a two-player match. Flip a piece, slide one, capture one, try an illegal move, press 悔棋, and finish a match by capture or by 認輸. Each action plays its own sound, and the match behaves exactly as before.

**Acceptance Scenarios**:

1. **Given** a match, **When** the player flips a face-down piece, **Then** a flip sound plays once.
2. **Given** a piece is selected, **When** the player slides it to an empty square, **Then** a move sound plays once.
3. **Given** a capture, **When** the fight picture runs, **Then** a fight sound plays and ends with the picture. **When** the player has chosen 加快或略過戰鬥 and the fight is skipped, **Then** the fight sound is cut short with it.
4. **Given** a piece is selected, **When** the player picks a square that is not a legal destination, **Then** a soft refusal sound plays and the match is unchanged.
5. **Given** a match, **When** the player presses 悔棋, 認輸, or 新局, **Then** that button plays its click and then does what it does today.
6. **Given** a match ends in a win or a draw, **When** the result line appears, **Then** a short win sound or a short draw sound plays once.
7. **Given** the title, **When** the player moves the selection or confirms a row, **Then** a small tick or click plays.

---

### User Story 2 - Background music (Priority: P1)

The game plays a calm background tune that suits a cream-paper board game with a Taiwan flavor. It starts with the title and keeps playing through matches without a gap or a restart when a match begins. It loops without an obvious seam and stays quieter than the sound effects, so a flip or a fight can always be heard over it. A second, livelier tune is not required.

**Why this priority**: The player asked for background music by name. It is as important as the sounds and can be built and judged on its own.

**Independent Test**: Open the game and listen on the title. Start a match and keep playing for five minutes. The music plays the whole time, loops without stopping, and every sound effect is clearly louder than the music.

**Acceptance Scenarios**:

1. **Given** the game opens, **When** the title appears, **Then** the background music starts by itself at a comfortable level.
2. **Given** the music is playing on the title, **When** the player starts a match, **Then** the music continues without restarting.
3. **Given** the music reaches its end, **When** it repeats, **Then** it loops without a pause or a click.
4. **Given** music and a sound effect play together, **When** the player listens, **Then** the effect is clearly audible over the music.
5. **Given** 新局 returns to the title, **When** the title shows, **Then** the music continues without restarting.

---

### User Story 3 - Sound options the player controls (Priority: P2)

The player opens a small sound options area from the title and from the match panel. It has 音樂 on and off, 音效 on and off, and a level for each, plus a way to silence everything at once. The words are Traditional Chinese with a pixel icon beside each, in the same style as the rest of the menu. Changes take effect at once, can be heard right away, and are remembered the next time the game opens.

**Why this priority**: The player asked for "relative options". Sound without a way to turn it off is a problem in many places, but the sounds and the music already deliver value without it.

**Independent Test**: Open the sound options. Turn 音樂 off and confirm the music stops. Turn it on and confirm it returns. Turn 音效 off and confirm flips and moves are silent. Lower each level and confirm it gets quieter. Close the game, open it again, and confirm every setting is as it was left.

**Acceptance Scenarios**:

1. **Given** the title, **When** the player opens the sound options, **Then** the player sees 音樂, 音效, a level for each, and 全部靜音, each with an icon. **Given** a match, **When** the player opens the sound options from the panel, **Then** the same options show and the match is not changed.
2. **Given** the options are open, **When** the player turns 音樂 off, **Then** the music stops at once. **When** the player turns it on, **Then** the music returns.
3. **Given** the options are open, **When** the player turns 音效 off, **Then** no sound effect plays. **When** the player turns it on, **Then** effects play again.
4. **Given** the options are open, **When** the player changes a level, **Then** the sound gets louder or quieter at once, and a sample is heard so the change can be judged.
5. **Given** the player chose 全部靜音, **When** it is on, **Then** nothing plays. **When** the player turns it off, **Then** the music and effects return at their saved levels.
6. **Given** the player changed the options, **When** the game is closed and opened again, **Then** every on or off choice and every level is as it was.

---

### Edge Cases

- No sound device, or a sound that cannot be played: the game runs in silence, nothing is cut off, and no error stops play.
- Many actions in a short time, such as fast flips, a skipped fight, then 悔棋: sounds do not pile up into noise or delay a move. A sound that is already playing is cut off or replaced by the next one of the same kind.
- A fight sound is cut with the fight when the player skips it. A sound never plays after its action is gone.
- 悔棋 plays only its own sound, not the sound of the move it removes.
- Music keeps its place when the player opens or closes the options, and when 新局 returns to the title.
- Opening the options during a match does not pause the match, change the turn, or change a piece. The board stays as it is.
- All levels at their lowest, or 全部靜音 on, play nothing. All on and at their highest do not distort or become painfully loud.
- A first run has no saved options: music and effects are on at a comfortable default level.
- A saved options record that cannot be read: the game uses the defaults and runs normally.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The game MUST play a distinct sound effect for each of these: a flip, a slide to an empty square, a capture or fight, a refused move, 悔棋, 認輸, a win, a draw, a title selection move, and a button or row confirmation.
- **FR-002**: A fight sound MUST end with its fight picture. When the fight is skipped, the sound MUST stop too.
- **FR-003**: A sound effect MUST NOT delay a move, a flip, the fight picture, or any control. The match MUST behave exactly as it does without sound.
- **FR-004**: The game MUST play looping background music that starts with the title and continues through matches, 新局, and the options without restarting or leaving a gap.
- **FR-005**: The music MUST sit quieter than the sound effects at the default levels, so every effect is clearly audible over it.
- **FR-006**: The sound options MUST be reachable from the title and from the match panel, and MUST NOT change or pause the match when opened or closed.
- **FR-007**: The sound options MUST offer: 音樂 on or off, 音效 on or off, a level for 音樂, a level for 音效, and 全部靜音.
- **FR-008**: A change to any option MUST take effect at once. Changing a level MUST play a short sample so the player can judge it.
- **FR-009**: The options MUST be remembered between runs. A first run, or a saved record that cannot be read, MUST use the defaults: music on, effects on, and comfortable levels.
- **FR-010**: Every new word on screen MUST be Traditional Chinese as written in Taiwan, and every option MUST have its own pixel icon beside the words, in the existing cream, ink, red, and blue-gray colors, matching the style of the existing title and panel.
- **FR-011**: If no sound can be played, the game MUST run in silence with no error shown, and every control MUST still work.
- **FR-012**: All sound and music MUST be original to this project or free to use and ship with the game, and MUST NOT need a download, an account, or a network connection while playing.
- **FR-013**: This feature MUST NOT add a language switch, a new way to play, online play, a share link, a fullscreen control, an analysis panel, or any change to the rules, the written match record, the board, the discs, or the fights.

### Key Entities

- **Sound effect**: A short sound tied to one kind of action. It has a name, such as flip, slide, capture, refuse, undo, resign, win, draw, tick, and click. It is played when that action happens.
- **Background music**: One looping tune that plays from the title through every match.
- **Sound options**: The player's choices: music on or off, effects on or off, a level for each, and mute all. They are remembered between runs and have the defaults described in the assumptions.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: In a full two-player match that includes a flip, a slide, a capture, a refused move, 悔棋, and a finish, each of those actions is heard as its own distinct sound, and a listener can tell the flip, slide, capture, and refusal apart with the screen hidden.
- **SC-002**: The music starts within two seconds of the title appearing, plays through a five-minute match without stopping, and loops with no audible gap.
- **SC-003**: A player can find the sound options and turn music off in under ten seconds from the title, and in under ten seconds during a match, without changing the match.
- **SC-004**: After the player sets every option and restarts the game, all choices and levels are as left in 100% of runs.
- **SC-005**: With sound on, no move, flip, or fight starts later than it does with sound off, and the 16 ms drawing budget in the constitution still holds.
- **SC-006**: With no sound device, a full match from title to 新局 completes with no error shown and every control working.
- **SC-007**: The same match record still shows the same pieces, the same face-down squares, and the same win or draw as before this feature.

## Assumptions

- The player wants calm, short, tasteful sounds. A single music tune is enough, and sound effects are short and not harsh.
- Defaults are music on at a gentle level, effects on at a comfortable level, and effects louder than the music. Exact levels are for the plan to tune by ear.
- The sound options are one small area on the title and in the match panel, with Traditional Chinese labels and pixel icons like the rest of the menu. The exact words, such as 音樂, 音效, and 全部靜音, are taken from this spec.
- Sounds are original or free-to-use pieces shipped with the game, not recordings of a person. Where they come from is a planning decision.
- One person plays at this machine. A phone layout, a second game, spoken voice lines, and per-piece or per-rank sounds are out of scope.
- The desktop window, the wide board, the side panel, the fights, and the rules stay as they are after the earlier features.
- The player's options are stored per computer, for the one player using it.
