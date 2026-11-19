# Sound Contract

**Feature**: `specs/006-game-audio` | **Date**: 2026-11-19

What the player hears, when, and the words and icons of the options. This does not change the engine contract or the colors in `game/presentation/theme.gd`. Scripts in `game/engine/` are not edited. No audio file is loaded.

## Events

| Event | Sound | Where it fires | Notes |
|-------|-------|----------------|-------|
| Flip a face-down piece | `flip` | `main.gd` `_commit`, kind `flip` | Once |
| Slide to an empty square | `slide` | `main.gd` `_commit`, kind `slide` | Once |
| Capture | `fight` | `main.gd` `_play_fight` | Stops on `fights.finished`, on skip, and on abort |
| Destination refused | `refuse` | `main.gd` `_on_square`, no legal move chosen | Match unchanged |
| 悔棋 | `undo` | `main.gd` `_on_undo`, when an undo happened | Only this sound, not the removed move's |
| 認輸 | `resign` | `main.gd` `_on_resign`, when a resign happened | Then `win` as below |
| Match won | `win` | After the fight ends, or at once with no fight | Once |
| Match drawn | `draw` | Same as `win` | Once |
| Title selection moves | `tick` | `welcome.gd` `cursor_moved` | |
| Title row confirmed, 新局, 聲音設定, 返回 | `click` | `welcome.gd` `row_confirmed`, `hud.gd` buttons | 悔棋 and 認輸 use their own sound instead |
| Option changed | none, except `tick` as the level sample | `options.gd` | The sample plays after the level applies |

Computer moves play the same sounds as the player's moves.

## Music

One looping tune starts when it is ready and the title is up. It is never restarted by a new match, 新局, or the options overlay. It plays through the Music bus.

## Options overlay

Opened by the title row 聲音設定 and by the panel button 聲音設定. It covers the window, does not pause the match, and returns to where it came from on 返回 or Esc.

| Row | Words | Control | Saved field |
|-----|-------|---------|-------------|
| 1 | 音樂 | on or off box (the skip-box mark) | music_on |
| 2 | 音樂音量 | `-` and `+` with 10 pixel blocks | music_level |
| 3 | 音效 | on or off box | effects_on |
| 4 | 音效音量 | `-` and `+` with 10 pixel blocks | effects_level |
| 5 | 全部靜音 | on or off box | mute_all |
| 6 | 返回 | closes the overlay | none |

Keys: up and down move the red `>`, left and right change a level or flip a box, Enter or Space changes the row, Esc closes. A click on a row changes it. The same keys and the red `>` as the title.

## New words

All Traditional Chinese as written in Taiwan. The 27 phrases from `specs/005-taiwan-menu-icons/contracts/phrases.md` are unchanged.

| Id | Words | Where |
|----|-------|-------|
| sound_options | 聲音設定 | Title row, panel button |
| music | 音樂 | Overlay row 1 |
| music_level | 音樂音量 | Overlay row 2 |
| effects | 音效 | Overlay row 3 |
| effects_level | 音效音量 | Overlay row 4 |
| mute_all | 全部靜音 | Overlay row 5 |

`back` (返回) is reused for row 6. That makes 5 new ids and 32 phrases in all. The 開 and 關 states are shown by the box mark, not by a word.

## New icons

Every new id has its own 16×16 mask in `copy.gd`, in ink, red, black, and blue-gray, distinct from the 26 existing masks. That makes 5 new icons and 31 in all. `back` reuses its existing icon. An unknown id draws nothing.

## Order of the title rows

兩人對弈, 對電腦, 聲音設定. The red `>` and the keys work as before. `new_match` is not called until a way to play is confirmed, and 聲音設定 deals nothing.

## Corner ornament

The overlay draws the same four corner clusters as the title, inside its outer margin. They do not cover the words, the red `>`, or the level blocks.

## What does not change

`new_match`, `apply_move`, `undo`, `resign`, `legal_moves`, `choose_ai_move`, `encode`, and `decode` keep their current dictionaries. A sound name or an option is not an argument. The board string, the discs, the grid, and the fights stay as they are.
