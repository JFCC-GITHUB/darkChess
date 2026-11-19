# Research: Taiwan Menu and Icons

**Feature**: `specs/005-taiwan-menu-icons` | **Date**: 2026-11-19

## Decision 1: Pixel icons are script masks

- **Decision**: Each icon is a 16×16 mask of filled and empty cells, drawn with filled rectangles in the theme colors. The player sees a pixel picture beside the words. No `.png`, `.jpg`, `.webp`, `.svg`, `.bmp`, `Texture2D`, or `Sprite2D` is added. A missing mask draws nothing.
- **Rationale**: The discs are already drawn this way. A picture file would need an importer and a second way to draw. The spec asks for a pixel picture beside the words, and for the words to remain when the picture cannot be shown. A missing mask is that case. Twenty-six icons at 16×16 stay inside a 16 ms frame.
- **Alternatives considered**: A folder of icon files. That is a picture pack this game has not used, and a missing file is a harder failure than a missing mask. A sprite sheet. One sheet is still an imported picture, and the icons are not an animation. Generating art outside the theme colors. The spec keeps the cream, ink, red, and blue-gray set.

## Decision 2: One phrase table

- **Decision**: `game/presentation/copy.gd` holds the 27 phrases, the map from engine values (`red`, `black`, and the empty turn) to 紅方, 黑方, and 尚未分邊, the 26 icon masks, and one draw call that paints a mask into a rectangle. `welcome.gd` and `hud.gd` read that table. They do not each keep a private copy of the words.
- **Rationale**: The spec is a fixed list. One table is the list a test can read. Two copies would drift.
- **Alternatives considered**: Replace the strings in place inside `welcome.gd` and `hud.gd`. The words would be right, and the icons would have no single home. A translation file loaded at runtime. The game has one language and no switch.

## Decision 3: Translate at the edge

- **Decision**: The match dictionary keeps `turn`, `winner`, `mode`, and `ai_difficulty` as they are today. The panel formats those values into the phrases in [phrases.md](./contracts/phrases.md) when it draws. `main.gd` is not required to change. Confirm still emits the same difficulty strings the engine already accepts: `casual`, `standard`, `challenging`.
- **Rationale**: Constitution II keeps the engine free of presentation. A language field on the match would change the record for a coat of paint.
- **Alternatives considered**: Store 紅方 on the match. The board string and the rule tests would pick up a presentation word. A language argument on `new_match`. The spec does not add a language switch.

## Decision 4: The icon sits beside the words and does not take the click

- **Decision**: Each row, status line, and button keeps its current control. A child control to the left of the words draws the icon and ignores the mouse. The row, the button, and the skip box keep today's click and key behavior. The skip box stays the on/off mark. The fight phrase's icon is a separate picture beside those words.
- **Rationale**: The spec adds a picture. It does not replace the red `>` mark, the buttons, or the skip box. An icon that takes the click would fight the row that already handles it.
- **Alternatives considered**: Put the mask on a button icon property. That builds a texture, which Decision 1 refuses. Replace the `>` with the icon. The spec keeps the red mark.

## Decision 5: Ornaments are corner blocks

- **Decision**: The title and the panel each draw four corner clusters of pixel blocks in ink and red, inside the control and inside the outer margin, so they do not cover the centered title words, the red mark, or the panel text. The existing title frame stays. The board script is not edited.
- **Rationale**: The spec asks for a decoration in the existing colors, not a new frame around the board and not a new palette. Corners are empty on both screens.
- **Alternatives considered**: A full illustrated border. It would cover the frame or the text. An ornament on the board. The spec keeps discs, the grid, and fights as they are.

## Decision 6: What the headless run checks

- **Decision**: Do not add a rule test. Extend the flow test so the title rows read 兩人對弈 and 對電腦, the strength rows read 休閒, 標準, 挑戰, and 返回, and a new two-player match shows 回合：尚未分邊, 紅方對黑方, 悔棋, 認輸, 新局, and 加快或略過戰鬥. The rule suite still exits 0.
- **Rationale**: A wrong word would ship while every rule test passed. The phrases are plain text, so the headless run can read them. Principle III is unchanged because no rule is being fixed.
- **Alternatives considered**: A screenshot check. The words can be wrong in a picture that still looks decorated. A new test runner. `res://tests/run.gd` already runs the flow test.
