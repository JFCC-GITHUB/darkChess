# Banqi 暗棋 🇹🇼

**English** | [正體中文](README.zh-TW.md)

Made in Taiwan 🇹🇼. A Taiwan-rules version of Banqi (暗棋, Chinese dark chess), built with
[Godot](https://godotengine.org) 4.7.2 and GDScript. Play two players on one screen, or
play against the computer at five strength levels. The interface is in Traditional Chinese.

![Title screen](docs/screenshots/title.png)
![A match on the Three Kingdoms board](docs/screenshots/board.png)

## Play

| Platform | Get it |
| --- | --- |
| 🌐 **Web (HTML5)** | [Play in your browser](https://jfcc-github.github.io/darkChess/) |
| 🪟 Windows | `banqi-<version>-windows.zip` from [Releases](https://github.com/JFCC-GITHUB/darkChess/releases/latest) |
| 🐧 Linux | `banqi-<version>-linux.tar.gz` from [Releases](https://github.com/JFCC-GITHUB/darkChess/releases/latest) |
| 🍎 macOS | `banqi-<version>-macos.zip` from [Releases](https://github.com/JFCC-GITHUB/darkChess/releases/latest) |
| 🌐 Web, self-hosted | `banqi-<version>-web.zip` from [Releases](https://github.com/JFCC-GITHUB/darkChess/releases/latest) |

The desktop builds are **not code-signed**, so Windows and macOS warn you the first time.
See [Platform notes](#platform-notes) for what to click.

## The game

Banqi is played on a 4 × 8 board. All 32 pieces start face down and shuffled.

- On your turn, flip one face-down piece, or move one of your face-up pieces one step
  up, down, left or right.
- The first piece flipped decides which side (red or black) each player has.
- A piece captures an enemy piece of equal or lower rank. The Soldier is the exception:
  it can capture the General, and the General cannot capture a Soldier.
- The Cannon captures by jumping over exactly one piece, face up or face down, in a straight line.
- You win by capturing all enemy pieces or leaving the opponent with no legal move.

The start screen offers three rule sets (the default, 標準, is the rules above):

- **明棋連吃 (chain capture):** after a capture, the same piece may keep capturing face-up enemies, without
  limit; a cannon still needs exactly one screen. Press 停手 to stop; the turn ends by itself when nothing is
  left to capture. No stepping onto an empty square during a chain.
- **暗棋連吃 (blind capture):** chain capture, plus a face-up piece (not a cannon) may attack an adjacent
  face-down piece. An enemy it can beat is captured and the chain may go on; an enemy it cannot beat removes the
  attacker and stays face-up; your own piece is only revealed, and the turn ends.

### Three-way battle (三方混戰)

The 三方混戰 row on the title screen opens a menu of its own: three players on one device, or one player against two computers, with the same three rule sets.

- The board is 6 × 8 with 16 red, 16 black and 16 green pieces. Green's characters are 王 (general), 侍 (advisor), 丞 (elephant), 軒 (chariot), 騎 (horse), 拋 (cannon) and 勇 (soldier).
- The first piece flipped gives the first player's color; play then goes red, black, green. Any side can capture either of the others.
- A side with no pieces is out, and the last side left wins. While three sides remain, one that cannot move is skipped; with two left, it loses.
- A side that resigns is out, its pieces stay on the board and the others play on. 150 moves in a row without a capture or a flip is a draw.
- Three-way matches are not counted in the statistics.

The full rules and the reasoning behind them are in
[`specs/001-banqi-combat-game/spec.md`](specs/001-banqi-combat-game/spec.md).

## Features

- Two players on one device, or one player against the computer.
- Pick the board look on the start screen: Three Kingdoms (default, sprite-stacked warriors) or wooden chessmen. Upright and sideways; touch, mouse or keyboard only.
- Five computer levels: beginner, casual, standard, challenging, master. The AI searches
  with expectiminimax, so it plays around the pieces it cannot see.
- Every capture plays on the board, each rank in its own way: the general's sword from the sky, the advisor's trigrams and whirlwind, the elephant's stamp, the chariot running the foe over, the horse's leap, the catapult's boulder, the soldier's spear thrusts.
- Every sound effect and the music are synthesized in code. The game ships no audio files.
- After a match, 再來一局 deals the same kind of match again at once. After a loss to the computer the result shows how many
  pieces it had left, next to your closest loss so far (three-way matches keep no record).
- A bundled pixel font, so Chinese text shows correctly everywhere, even on a computer with
  no Chinese fonts installed.
- A test suite for the rules, the AI, the interface flow and font coverage.

## Changelog

**0.8.1 (2026-12-23):** larger, crisper text on phones in the same pixel font, and a rearranged side panel to fit it.

**0.8.0 (2026-12-23):** Three Kingdoms and wooden-chessmen boards, upright and sideways layouts, touch / mouse /
keyboard play, and a capture animation and sound for each rank in the attacking side's colour. Details (in
Chinese): [更新紀錄](README.zh-TW.md#更新紀錄).

## Platform notes

What was tested, and what was not. I could test on Linux and in Chrome only.

| Platform | Needs | Notes |
| --- | --- | --- |
| **Windows** | 64-bit (x86-64) Windows 10 or later ([Godot requirements](https://docs.godotengine.org/en/4.7/about/system_requirements.html)) | Not signed. SmartScreen shows "Windows protected your PC": choose **More info**, then **Run anyway**. **Not tested on real Windows.** |
| **Linux** | 64-bit (x86-64), glibc 2.28 or newer (for example Debian 10, Ubuntu 20.04, RHEL 8 or newer), X11 or Wayland, a Vulkan or OpenGL graphics driver | Unpack, then run `./banqi`. Tested on Fedora, including with **no system fonts installed**. No ARM build. If the window does not open on an old graphics card or in a virtual machine, run `./banqi --rendering-method gl_compatibility`. Sound needs PulseAudio, PipeWire or ALSA. |
| **macOS** | macOS 11 or later on Intel, macOS 13 or later on Apple Silicon (one universal app) | Ad-hoc signed, **not notarized**. Open `Banqi.app` once, then go to **System Settings → Privacy & Security** and choose **Open Anyway**. On macOS 15 and later the old right-click → Open shortcut no longer works. Or run `xattr -dr com.apple.quarantine Banqi.app` in Terminal. **Not tested on a real Mac.** |
| **Web** | A current Chrome, Edge, Firefox or Safari with WebGL 2, over **HTTPS** (or `localhost`) | The first visit reloads the page once; this turns on the threads the computer player needs. Firefox **private windows** block this, so use a normal window. Do not open `index.html` from a folder (`file://`). Sound starts after your first click. About 13 MB to download. Tested in Chrome only; Safari and real phones are **not tested**. |

## Run from source

You need [Godot 4.7.2](https://godotengine.org/download) with `godot` on your `PATH`.

```
./play
```

Run the tests:

```
godot --headless --path game --script res://tests/run.gd
```

It prints `checks N failed 0` when everything passes.

## Build

```
./build [linux|windows|macos|web|all]
```

This writes archives to `dist/`. See [BUILDING.md](BUILDING.md) for the one-time setup
and for hosting the web build.

## Project layout

| Path | What is in it |
| --- | --- |
| `game/engine/` | Rules, board, match state and the AI. No interface code. |
| `game/presentation/` | Screens, board drawing, fight animations, sound synthesis. |
| `game/assets/stacks/` | Warriors, scenery and wooden pieces, made by `godot --headless --path game --script res://tools/bake.gd`; do not edit by hand. |
| `game/tools/` | The models and baking script for those images; not shipped. |
| `game/assets/fonts/` | The bundled pixel font and its licenses. |
| `game/tests/` | The test suite. |
| `specs/`, `openspec/` | Design specs and change proposals. |

## Privacy

Banqi collects no data and makes no network requests. Your sound settings are saved on your
own device (in the game's user data folder, or in your browser's storage for the web version).

## License ⚖️

**Free for noncommercial use. Not for commercial use without permission.**

- Source code: [PolyForm Noncommercial License 1.0.0](LICENSES/PolyForm-Noncommercial-1.0.0.md)
- Art, sound and documents: [CC BY-NC-SA 4.0](LICENSES/CC-BY-NC-SA-4.0.txt)
- Third-party: the Godot Engine (MIT) and the Fusion Pixel Font (SIL OFL 1.1) keep their own
  licenses, in [THIRD_PARTY_LICENSES.txt](THIRD_PARTY_LICENSES.txt).

See [LICENSE](LICENSE) for what covers what. To ask about commercial use, open an
[issue](https://github.com/JFCC-GITHUB/darkChess/issues). Every release archive includes all
the license files.

Banqi 暗棋 by JFCC 🇹🇼
