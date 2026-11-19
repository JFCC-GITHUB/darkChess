# Implementation Plan: Game Audio and Sound Options

**Branch**: `006-game-audio` (spec folder only; work lands on master) | **Date**: 2026-11-19 | **Spec**: [spec.md](./spec.md)

**Input**: Feature specification from `/specs/006-game-audio/spec.md`

**Note**: This template is filled in by the `/speckit-plan` command; its definition describes the execution workflow.

## Summary

Add ten short sound effects, one looping background tune, and a sound options overlay with remembered settings. All audio is made by code at startup on a worker thread (original, no audio files, no download), played through two audio buses (Music and Effects) so on/off, levels, and mute are bus settings. A new `audio.gd` node owns the sounds, the buses, and the saved options. `main.gd` and the title call it at the action points that already exist. The overlay `options.gd` follows the Traditional Chinese and pixel icon style from feature 005. The engine, the match dictionary, the board string, the fights, and the rules are not changed.

## Technical Context

**Language/Version**: GDScript on Godot 4.7.2 (already installed as `godot`)

**Primary Dependencies**: Godot's built-in audio (`AudioStreamWAV`, `AudioStreamPlayer`, `AudioServer` buses) and `ConfigFile`. No asset pack, no audio file, no addon.

**Storage**: One `ConfigFile` at `user://sound.cfg` (per computer). Keys: `music_on`, `effects_on`, `music_level`, `effects_level`, `mute_all`. Not part of the match dictionary or the board string.

**Testing**: `godot --headless --path game -s res://tests/run.gd` must exit 0. The flow test gains audio checks (sound table, option defaults, save and load round trip, bus mute and level, no match change when the options open or a move is refused). The headless run uses Godot's dummy audio driver, which is also the no-device case.

**Target Platform**: Desktop window, the same 1280×720 opening size as the earlier features.

**Project Type**: Desktop game. This feature adds a presentation audio node and an overlay; it does not touch `game/engine/`.

**Performance Goals**: Sound and music start within the 16 ms frame budget of the action that triggers them. Generating the samples runs on a worker thread, never in a frame. The music starts within two seconds of the title appearing.

**Constraints**: Do not edit `game/engine/`, `board_view.gd`, or `fights.gd`. No audio file, no import step, no network. A sound that cannot play leaves the game silent and working. An unreadable `sound.cfg` falls back to the defaults. A new word is Traditional Chinese with its own pixel icon.

**Scale/Scope**: 10 sound effects, 1 music loop, 1 overlay, 5 saved options, 6 new phrases, 6 new icons, 1 new title row, 1 new panel button.

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principle | Result | Evidence |
|-----------|--------|----------|
| I. Authentic Banqi rules | PASS | No rule, piece, or board-string change. Sound is a response to a result the engine already returned. |
| II. Decoupled engine and presentation | PASS | `audio.gd`, `options.gd`, and the sound table live in `game/presentation/`. The engine returns the same dictionaries and never calls audio. |
| III. Test-first rules | PASS | No rule changes. The headless suite stays the gate. New flow checks cover audio state and the unchanged match, which is presentation, not a rule bugfix. |
| IV. Readable experience | PASS | Effects are louder than the music, give feedback within one frame, and never delay a move. Samples are generated off the main thread. A refused move gets a sound and no state change. |
| V. Simplicity | PASS | Code-made sounds on two buses with one saved file. An audio-file pack, a mixer addon, a per-piece sound set, and a second tune were rejected in research Decisions 1, 2, and 6. |

Post-design re-check: the same rows still pass. The sound contract is presentation-only. The match dictionary and the board string are unchanged, and no audio file is part of the design.

## Project Structure

### Documentation (this feature)

```text
specs/006-game-audio/
├── plan.md
├── research.md
├── data-model.md
├── quickstart.md
├── contracts/
│   └── sound.md
└── tasks.md             # /speckit-tasks, not this command
```

### Source Code (repository root)

```text
game/
├── engine/                      # unchanged
├── presentation/
│   ├── theme.gd                 # unchanged colors
│   ├── copy.gd                  # + 6 phrases, + 6 icon masks (sound options, music, music level, effects, effects level, mute)
│   ├── synth.gd                 # NEW: makes the 10 effect buffers and the music loop from code
│   ├── audio.gd                 # NEW: sound table, music loop, buses, options, save and load
│   ├── options.gd               # NEW: sound options overlay (toggles, levels, 全部靜音, 返回)
│   ├── welcome.gd               # + 聲音設定 row, + cursor_moved and row_confirmed signals
│   ├── hud.gd                   # + 聲音設定 button, + options_pressed signal
│   ├── main.gd                  # create audio and options, call audio at action points
│   ├── board_view.gd            # unchanged
│   └── fights.gd                # unchanged
└── tests/
    └── flow_test.gd             # audio and options checks; title rows now three
```

**Structure Decision**: Keep the Godot project under `game/`. Add one audio node and one overlay in `game/presentation/`, and wire them in `main.gd` where the actions already happen. The engine, the board picture, and the fights stay put.

## Complexity Tracking

No constitution violations.
