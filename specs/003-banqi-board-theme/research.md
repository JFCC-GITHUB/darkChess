# Research: Traditional Banqi Board Theme

**Feature**: `specs/003-banqi-board-theme` | **Date**: 2026-11-11

## Decision 1: 2.5D discs on the current flat board

- **Decision**: Draw the board and the pieces in the existing 2D picture, straight from above. Each disc gets a soft shadow, a body that is lighter toward the top, and a rim. That is the 2.5D. Do not add a 3D scene, a camera, a light, a mesh, or a perspective tilt.
- **Rationale**: The reference is a top-down cream board. The discs look thick because of shading and a rim, not because the camera orbits them. The current window already maps a click to a square in `board_view.gd`. A 3D board would replace that hit test, distort the 4×8 grid, and add a second picture path while the spec only changes color and disc shape. Constitution V rejects a renderer the look does not need. Painted thickness keeps the 16 ms picture update on the same thread that already draws the board.
- **Alternatives considered**: A Godot `Node3D` board with cylinder pieces and an orbit camera. It can show real thickness, and it makes squares harder to click, fights harder to place, and the title a separate world. A tilted 2.5D camera (isometric) hides the far row and breaks the equal squares in the reference. Both are rejected.

## Decision 2: One cream field, not a checkerboard

- **Decision**: Fill the board once with cream `#F4E4C4`. Draw the grid with dark lines `#5C4632` at about 2 px. Draw a warmer frame `#C4A574` around the grid, a few pixels thick, on a page color `#E7D3B0`. Do not pick a fill from `(row + col) % 2`.
- **Rationale**: The reference has one parchment field. The current `board_view.gd` alternates `_WOOD_LIGHT` and `_WOOD_DARK`, which reads as Western chess. FR-001 forbids that alternation.
- **Alternatives considered**: Two close wood tones. That is still a checkerboard. A photograph of wood. That is an imported art file the rest of the game does not use.

## Decision 3: Disc colors and characters

- **Decision**: Face-down disc `#5E7C8A`, lighter cap `#7F9AAA`, dark rim `#3E5560`, no character. Face-up body `#F7F3EA`. Red rim and character `#C4232A`. Black rim and character `#1C1C1C`. Keep the traditional glyphs already in `board_view.gd` (red 帥仕相俥傌炮兵, black 將士象車馬包卒). Shadow is black at about 25% alpha, offset down and right by roughly 6% of the cell.
- **Rationale**: The reference uses blue-gray blanks and white faces with red or black writing. Sharing one face-down color keeps a hidden piece from revealing its side. The glyph map is already the piece names the spec keeps.
- **Alternatives considered**: Different backs per side. That leaks color before the flip. Letter discs (`K`, `A`, …) instead of characters. Constitution IV asks for traditional characters or icons, and the reference uses characters.

## Decision 4: Marks are rims

- **Decision**: A selected square gets a gold rim `#C4A046` inside the cell, not a new fill. A slide destination gets a green rim `#2F7D4A`. A capture destination gets a red rim `#A33B32`. The last action gets a short gold corner mark. The cream fill is drawn first and is not replaced.
- **Rationale**: FR-007 requires the marks and forbids covering the square with a second wood color or a solid green, red, or gold fill. Rims stay visible on one field.
- **Alternatives considered**: The current tinted rectangles. They recolor the square and fight the one-field board.

## Decision 5: The rest of the window uses the same tokens

- **Decision**: Welcome background, HUD background, and the fight backdrop use cream `#F4E4C4` and ink `#3A2E22`. The blinking `>` is red `#C4232A`. Buttons are cream with a dark rim and dark text, not the default dark-gray theme buttons. Fight strokes use ink, red, and blue-gray `#5E7C8A` instead of the current bright FX colors. Timing stays 1.2 s, or under 0.2 s when fast or skipped.
- **Rationale**: FR-005 asks for one theme. The title behavior (two lists, one mark, no deal until confirm) stays. Only the colors change.
- **Alternatives considered**: Leave the title on the dark arcade page. The spec now includes the title in the whole theme, so the dark page would fail FR-005.

## Decision 6: No new match data

- **Decision**: Do not store colors, disc kind, or a theme name in the match dictionary. `board_view.gd` reads `color`, `type`, and `face_up` and chooses the disc. Engine files are not edited.
- **Rationale**: Principle II. A theme field in the rules would make a visual change a rules change and would show up in the board string.
- **Alternatives considered**: A `theme` key on the match. It does not affect play and would have to be stripped from `encode`.
