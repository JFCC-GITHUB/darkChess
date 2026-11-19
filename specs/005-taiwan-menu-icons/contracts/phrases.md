# Phrase Contract

**Feature**: `specs/005-taiwan-menu-icons` | **Date**: 2026-11-19

What the player reads, and the icon beside it. This does not change the engine contract or the colors in `game/presentation/theme.gd`. Scripts in `game/engine/` are not edited. No picture file is loaded.

## Words

`game/presentation/copy.gd` is the only copy of these phrases. `welcome.gd` and `hud.gd` read them from there.

| Id | Words | Where | Replaces |
|----|-------|-------|----------|
| title | 暗棋 | Title, no icon | the game title |
| two_players | 兩人對弈 | Title row | Two players |
| computer | 對電腦 | Title row | Versus computer |
| casual | 休閒 | Strength row | Casual |
| standard | 標準 | Strength row | Standard |
| challenging | 挑戰 | Strength row | Challenging |
| back | 返回 | Strength row | Back |
| turn_none | 回合：尚未分邊 | Panel, empty turn | Turn: unassigned |
| turn_red | 回合：紅方 | Panel | Turn: red |
| turn_black | 回合：黑方 | Panel | Turn: black |
| sides_pvp | 紅方對黑方 | Panel, two players | Red: red Black: black |
| you_none | 你：尚未分邊 | Panel, before the first flip | You: unassigned |
| opponent_none | 對手：尚未分邊 | Panel, before the first flip | Opponent: unassigned |
| you_red | 你：紅方 | Panel | You: red |
| you_black | 你：黑方 | Panel | You: black |
| opponent_red | 對手：紅方 | Panel | Opponent: red |
| opponent_black | 對手：黑方 | Panel | Opponent: black |
| tray_red | 紅方吃子 | Panel caption | Red captured |
| tray_black | 黑方吃子 | Panel caption | Black captured |
| quiet | 未吃子步數 | Panel, then the count | Quiet plies |
| win_red | 紅方勝 | Panel, when red wins | red wins |
| win_black | 黑方勝 | Panel, when black wins | black wins |
| draw | 和棋 | Panel, when drawn | Draw |
| undo | 悔棋 | Button | Undo |
| resign | 認輸 | Button | Resign |
| new_match | 新局 | Button | New match |
| skip | 加快或略過戰鬥 | Skip row | Fast/Skip Fight Animations |

Confirm still passes `casual`, `standard`, or `challenging` into the match. The row text is only the words above.

## Icons

Every id except `title` has its own 16×16 mask. The mask is drawn to the left of the words at a square of 16 theme pixels, or larger by whole pixels if the row is taller, and the mask still fits. The icon ignores the mouse. An unknown id draws nothing.

The side line against the computer shows two phrases, so it shows two icons. A two-player side line shows `sides_pvp` and one icon. The result icon appears only while the result line is visible.

## Ornament

`welcome.gd` and `hud.gd` each draw four corner clusters inside their own control. Blocks are ink and red. They stay in the outer margin. The title frame and the red `>` stay. The board script does not draw this ornament.

## What does not change

`new_match`, `apply_move`, `undo`, `resign`, `legal_moves`, `choose_ai_move`, `encode`, and `decode` keep their current dictionaries. A phrase id is not an argument. The board string, the discs, the grid, and the fights stay as they are.
