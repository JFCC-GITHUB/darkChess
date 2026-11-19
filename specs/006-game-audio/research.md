# Research: Game Audio and Sound Options

**Feature**: `specs/006-game-audio` | **Date**: 2026-11-19

## Decision 1: Sounds and music are made by code

- **Decision**: At startup a worker thread fills 16-bit mono `AudioStreamWAV` buffers at 22050 Hz: ten effects (a few dozen to a few thousand samples each, built from short decaying sine tones and a little noise) and one music loop of about 24 seconds built from a pentatonic melody over a soft sustained bass. No `.wav`, `.ogg`, `.mp3`, or import file is added to `game/`. A sound that is not ready yet plays nothing.
- **Rationale**: FR-012 wants original or free sound that ships with the game and needs no download. The project already draws every picture from code (discs, icons, fights), so code-made sound is the same approach with no licence question, no importer, and no binary in git. A pentatonic tune gives a calm Taiwan flavor. Samples are made off the main thread so no frame is blocked and the music can start within two seconds.
- **Alternatives considered**: Free sound files from the web. They add licence tracking, binary files, and an import step, and the spec rules out a download. Recording or buying a pack. Not original, not free. `AudioStreamGenerator` pushing samples every frame. It needs a feed loop on the main thread and cannot loop cleanly without a gap risk.

## Decision 2: Two buses, one node

- **Decision**: `audio.gd` is a node that adds two buses at startup, `Music` and `Effects`, both sending to Master. On/off and 全部靜音 set the bus mute. A level (0 to 10) sets the bus volume in decibels through a fixed table, with 0 as silence. Effects play through a pool of four `AudioStreamPlayer` nodes, and one player is kept for the fight sound so it can be stopped. The music has its own player with loop mode set to forward and loop points at the first and last sample.
- **Rationale**: Buses make every option one property, and mute leaves the saved levels untouched, which is what FR-007 and FR-008 ask. A fixed pool stops sounds piling up: a new sound takes the oldest player of the pool, which cuts that older sound. A dedicated fight player lets skip and abort stop the fight sound at once.
- **Alternatives considered**: One player per sound, created on demand. It leaks nodes under fast play. Setting each player's volume directly. Every option would need to be pushed into every player.

## Decision 3: Defaults and levels

- **Decision**: Levels are whole steps 0 to 10. Defaults: 音樂 on at 4, 音效 on at 7, 全部靜音 off. The step-to-decibel table runs from silence at 0 to about −2 dB at 10 for effects and about −6 dB at 10 for music, so even at the same step the effects sit above the music. Tuning is by ear during the quickstart.
- **Rationale**: FR-005 says effects must stay clearly audible over the music at the defaults. Whole steps are easy to show as a row of pixel blocks and easy to test.
- **Alternatives considered**: A continuous slider. It needs a drag control the game does not have, and a pixel block row reads better. Percent text. The pixel row is already the visual language.

## Decision 4: Where each sound fires

- **Decision**: `main.gd` calls `audio.play(name)` at the points where it already acts. A flip or a slide is played in `_commit` right after the engine accepts the move. A capture starts the fight sound with `_play_fight` and stops it on `fights.finished`, on skip, and on abort. A refused destination in `_on_square` plays `refuse` and changes nothing. `_on_undo` plays `undo`, `_on_resign` plays `resign`. A match that ends plays `win` or `draw` when the fight ends, or at once when no fight is running. The title emits `cursor_moved` and `row_confirmed`, and `main.gd` forwards those to `tick` and `click`. The panel's 聲音設定 button and 新局 button play `click`.
- **Rationale**: Every trigger already exists as a call in `main.gd` or as a signal, so no rule code changes. Starting the result sound after the fight keeps the fight sound from fighting with it, and the result line is already drawn at that time.
- **Alternatives considered**: Sounds called from the engine. Constitution II forbids it. A sound per animation frame in the fight layer. `fights.gd` is out of scope and the fight is one event.

## Decision 5: The options are an overlay

- **Decision**: `options.gd` is a full-window overlay with a cream backdrop and the same frame and corner ornaments as the title. Rows: 音樂 (on or off), 音樂音量 (level), 音效 (on or off), 音效音量 (level), 全部靜音 (on or off), and 返回. Up and down move the red `>`, left and right or Enter change the row, a click changes the row, and Esc closes it. Opened from the title or from the panel, it returns to where it came from. The match is not paused and no match field is read or written.
- **Rationale**: FR-006 needs one place reachable from both screens that does not touch the match. An overlay reuses the title's row look and key handling, which the player already knows. The side panel is only 320 pixels wide and cannot hold five rows with icons and level bars.
- **Alternatives considered**: Embed the rows in the side panel. They do not fit beside 悔棋, 認輸, 新局, and the trays. A separate scene. The game is one scene and a second one adds navigation for nothing.

## Decision 6: One tune, ten effects

- **Decision**: One music tune and ten effects: `flip`, `slide`, `fight`, `refuse`, `undo`, `resign`, `win`, `draw`, `tick`, `click`. No per-piece, per-rank, or per-fight-kind sound. The four fight pictures share the one `fight` sound.
- **Rationale**: The spec asks for one distinct sound per action and one tune, and its assumptions rule out per-piece sounds. Fewer sounds are fewer things to tune by ear.
- **Alternatives considered**: A tune for the title and another for the match. The spec says a second tune is not required and music must continue without restarting. A sound per fight kind. It is a small step later if wanted.

## Decision 7: Saving and failure behavior

- **Decision**: Options save to `user://sound.cfg` each time one changes, and load at startup. A missing, unreadable, or out-of-range record gives the defaults, and out-of-range levels are clamped. If the audio server has no output, Godot's dummy driver takes over and every call is harmless. Every `audio.gd` entry point checks that the sound exists before it plays.
- **Rationale**: FR-009 and FR-011 need the game to start and run in both cases, with no error shown. Saving on each change survives a crash and needs no quit hook.
- **Alternatives considered**: Save on quit only. A crash would lose the change. A custom file format. `ConfigFile` already reads and writes this shape.

## Decision 8: What the headless run checks

- **Decision**: Extend the flow test. It checks that the sound table has the ten names and that each buffer is not empty, that the music loops, the defaults, a save and load round trip through a temporary path, level and mute effects on the bus, an out-of-range record is clamped, and that opening the overlay, and a refused move, leave the match dictionary equal to a copy taken before. The title now has three rows and the phrase and icon counts become 32 and 31, so the existing index and count checks change. The rule suite still exits 0. Listening is part of the quickstart, not the headless run.
- **Rationale**: Wrong state or a changed match would ship while every rule test passed. The headless run cannot hear, so it checks the state that decides what is heard.
- **Alternatives considered**: Record the output and compare waveforms. The headless driver has no output, and by-ear tuning is the point.
