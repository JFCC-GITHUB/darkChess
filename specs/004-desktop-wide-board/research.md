# Research: Desktop Wide Board

**Feature**: `specs/004-desktop-wide-board` | **Date**: 2026-11-12

## Decision 1: Pixel style with no picture

- **Decision**: Draw the whole window from code. Frames, the grid, discs, button rims, the skip box, fight shapes, and the title frame are filled rectangles on an integer pixel grid. Piece characters and the words on the title and the panel stay text, drawn with the font Godot already provides, snapped to that grid. Add no `.png`, `.jpg`, `.webp`, `.svg`, or `.bmp`, and no `Texture2D`, `ImageTexture`, `Sprite2D`, `AnimatedSprite2D`, font file, or imported art under `game/`.
- **Rationale**: The player asked for a pixel-style UI that does not need a picture. The game already has no image files. Smooth circles, arcs, and the engine's checkbox icon are what still look like painted vectors. Rectangles keep one drawing path and stay inside 16 ms. Constitution IV still needs the traditional characters. A font glyph is text, not a picture file, and Godot already has that font. A new bitmap of 帥仕相俥傌炮兵 and 將士象車馬包卒 would be a picture.
- **Alternatives considered**: A sprite sheet or a painted disc PNG. That is the picture this decision refuses. A bundled pixel font or a hand-drawn glyph image. That is another asset, and it duplicates characters the font already draws. Keeping `draw_circle` and `draw_arc` for a softer disc. That is not pixel style. A `Node3D` board of voxel blocks. Constitution V rejects a second renderer.

## Decision 2: How a pixel disc and a pixel control are built

- **Decision**: A disc is a small mask written as a script constant, about 16 by 16 cells, the same mask for every piece. Scale it by an integer pixel size. The body uses the existing hidden or face token, a one-step band at the top uses the existing cap token, the edge uses the existing rim token, and one step down-right uses the existing shadow token. Marks are a one-step outline in the existing gold, green, or red mark tokens, plus short corner blocks for the last move. They do not replace the cream fill. Buttons use a flat style with square corners and a dark rim. The Fast/Skip control is a drawn square that fills when it is on, plus the existing label. It does not use the engine checkbox icon.
- **Rationale**: The mask is source text, so the disc has no file. Reusing `game/presentation/theme.gd` keeps the cream theme from feature 003. Flat bands replace the smooth cap blend. A square skip box removes the last built-in picture from the panel.
- **Alternatives considered**: A gradient across the disc. That fights the pixel grid. A unique mask per piece type. The spec keeps one face-down look and one face-up look. Corner radius on buttons. That rounds the pixel frame.

## Decision 3: Desktop window and the side panel

- **Decision**: Set the Godot window to 1280 by 720, with the same minimum, stretch mode `canvas_items`, and stretch aspect `expand`. Snap 2D transforms, 2D vertices, and controls to pixels. During a match the board occupies the left and a panel occupies the right. The panel is a quarter of the width and at least 320 px, so the board stays the larger part. Fights use the board's rectangle only. The title covers the whole window and hides the board and the panel until confirm. When the window grows, pick the largest integer pixel size that still fits square cells, 8 across and 4 down, in the left area. Leftover margin uses the page color.
- **Rationale**: FR-001 asks for 1280 by 720 or larger with no scrolling. FR-004 and FR-009 ask for a side panel that grows with the window while the board stays 8 by 4 and remains the main view. `expand` gives the layout the extra pixels. An integer pixel size keeps squares chunky when the window is larger. At 1280 by 720 the left area is about 960 by 720, so a square cell is 120 px and a pixel size of 4 divides it evenly.
- **Alternatives considered**: Leave the window at 480 by 800. That is the phone shape the spec replaces. Godot integer stretch that locks the viewport at 1280 by 720. Extra space becomes a margin instead of a larger board and panel, which misses FR-009. A panel under the board. That keeps the tall stack.

## Decision 4: Column mapping without a new board string

- **Decision**: Leave `game/engine/` and the record order alone. The engine index stays `old_row * 4 + old_col` with `old_row` from 0 to 7 and `old_col` from 0 to 3. On screen, `visual_col = index / 4` (0 to 7, left to right) and `visual_row = index % 4` (0 to 3, top to bottom). The inverse is `index = visual_col * 4 + visual_row`. Hit testing, `square_center`, and fight endpoints use that mapping. Index 0 is the top of the left column. Index 1 is below it. Index 4 is the top of the next column. Index 31 is the bottom of the right column.
- **Rationale**: FR-002 defines those columns. FR-005 says the written record keeps today's order. Orthogonal neighbors stay orthogonal: the old step to the right becomes a step down, and the old step down becomes a step to the right. Cannon screens stay straight because the engine still measures them. A click has to name the engine index the player sees, or the wide board would play a different square.
- **Alternatives considered**: Store the board as eight-across text. That reorders the record and breaks the current tests. Rotate the other way, so the first line of four is the right column. FR-002 places that line on the left. Change engine `COLS` to 8. That is a rules-layout change the spec does not ask for.

## Decision 5: Same colors, same fights, tray on the right

- **Decision**: Keep the tokens in `theme.gd`: cream `#F4E4C4`, page `#E7D3B0`, frame `#C4A574`, ink `#3A2E22`, hidden `#5E7C8A`, hidden-cap `#7F9AAA`, hidden-rim `#3E5560`, face `#F7F3EA`, red `#C4232A`, black `#1C1C1C`, shadow black at 25% alpha, selected `#C4A046`, slide `#2F7D4A`, capture `#A33B32`. Fight length stays 1.2 s, and the fast or skipped end stays 0.12 s. Fight strokes use ink, red, and hidden blue as blocks, not arcs. The captured character travels to the red or black tray in the side panel. The fight ink uses the theme red and black.
- **Rationale**: FR-003 and FR-008 keep the cream theme and the four fights. The old tray point `Vector2(36, 28)` or `Vector2(36, 72)` belongs to the phone-sized stack. On the wide window that point is not the tray.
- **Alternatives considered**: A new pixel palette. The spec keeps the cream discs. Leaving the tray point unchanged. The glyph would fly to the left edge instead of the panel.

## Decision 6: What the headless run checks

- **Decision**: Do not add a rule test. Extend the existing flow test so a wide window is at least 1280 by 720, the board is wider than it is tall, the panel is to the right of the board, and the pure mapping matches Decision 4 both ways. The rule suite is still required to exit 0.
- **Rationale**: A wrong column map would send a click to the wrong engine square while every rule test still passed. The mapping is a pure function, so the headless run can check it without a picture. Principle III is unchanged because no rule is being fixed.
- **Alternatives considered**: A screenshot-only check. The map can be wrong and still look like 8 by 4. A new test runner. The current `res://tests/run.gd` already runs the flow test.
