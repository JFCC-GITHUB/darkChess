# Quickstart: Game Audio and Sound Options

**Feature**: `specs/006-game-audio` | **Date**: 2026-11-19

How to prove the sounds, the music, and the options work. Details live in [contracts/sound.md](./contracts/sound.md) and [data-model.md](./data-model.md).

## Prerequisites

- `godot` 4.7.2 on the path.
- Speakers or headphones for scenarios A through D. The headless run needs none.
- Start from a clean state: delete `user://sound.cfg` (on Linux, under `~/.local/share/godot/app_userdata/Banqi/`) for scenario A.

## Headless gate

```sh
godot --headless --path game -s res://tests/run.gd
```

Expected: the line `checks N failed 0` and exit code 0. Then:

```sh
find game -type f \( -name '*.wav' -o -name '*.ogg' -o -name '*.mp3' -o -name '*.png' -o -name '*.svg' \)
```

Expected: no paths printed.

## Scenario A: first run, music and defaults

1. Run `./play` at the repo root.
2. Within two seconds of the title appearing, the music starts at a gentle level.
3. Move the red `>` with the arrow keys. Each move ticks. Confirm 對電腦 and then 返回. Each confirm clicks.
4. Expected: no error text anywhere, and the music never restarts.

## Scenario B: sounds through a match

1. Confirm 兩人對弈. The music keeps playing without restarting.
2. Flip a piece, slide one, capture one, then pick a square that is not legal.
3. Expected: flip, slide, fight, and refusal each sound different, and each effect is clearly louder than the music. The fight sound ends with the fight picture. The refused pick changes nothing.
4. Turn on 加快或略過戰鬥, capture again, and expect the fight sound to stop with the short fight.
5. Press 悔棋. Expected: only the undo sound. Press 認輸. Expected: the resign sound, then the win sound, and 紅方勝 or 黑方勝 shows.
6. Press 新局. Expected: click, the title, and the music still playing.

## Scenario C: options

1. On the title, open 聲音設定. Turn 音樂 off: the music stops. Turn it on: it returns.
2. Turn 音效 off: choose 返回, start a match, and flips and slides are silent. Open 聲音設定 from the panel during the match. Expected: the board, the turn, and the pieces are unchanged.
3. Change 音樂音量 and 音效音量. Expected: each change is audible at once and plays a sample tick.
4. Turn 全部靜音 on: nothing plays. Turn it off: music and effects return at their saved levels.
5. Close the game and run `./play` again. Expected: every box and level is as left.

## Scenario D: failure behavior

1. Delete or damage `user://sound.cfg`. Run `./play`. Expected: defaults (music 4, effects 7, both on) and no error.
2. Run with no audio device, for example `godot --audio-driver Dummy --path game`. Play from the title to 新局. Expected: silence, no error, and every control works.
3. At a window of about 1280 by 720, open 聲音設定 from the title and the panel. Expected: every phrase, icon, and level row fits and nothing is cut off.
