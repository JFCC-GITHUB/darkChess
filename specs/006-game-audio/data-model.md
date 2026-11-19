# Data Model: Game Audio and Sound Options

**Feature**: `specs/006-game-audio` | **Date**: 2026-11-19

Presentation-only state. Nothing here is stored in the match dictionary or the board string, and the engine never reads it.

## Sound effect

| Field | Meaning |
|-------|---------|
| name | One of `flip`, `slide`, `fight`, `refuse`, `undo`, `resign`, `win`, `draw`, `tick`, `click` |
| stream | A 16-bit mono 22050 Hz sample buffer made at startup. Absent until the worker thread finishes |
| max length | `fight` up to 1.1 s so it ends inside a normal 1.2 s fight. Others up to 0.8 s |

Rules: playing a name whose stream is absent does nothing. Playing a name takes the oldest effect player, which cuts that older sound. `fight` has its own player so skip, abort, and finish can stop it.

## Background music

| Field | Meaning |
|-------|---------|
| stream | One looping buffer of about 24 s, loop mode forward, loop points at the first and last sample |
| started | True once the buffer is ready and the player is running. Never restarted by a screen change |

## Sound options

| Field | Type | Default | Rule |
|-------|------|---------|------|
| music_on | bool | true | Mutes the Music bus when false |
| effects_on | bool | true | Mutes the Effects bus when false |
| music_level | int 0 to 10 | 4 | Clamped. 0 is silence |
| effects_level | int 0 to 10 | 7 | Clamped. 0 is silence |
| mute_all | bool | false | Mutes both buses and keeps the levels |

Saved to `user://sound.cfg`, section `sound`, one key per field. A missing or unreadable file gives the defaults. Any other value type gives that field's default.

## Buses

| Bus | Parent | Volume | Mute |
|-----|--------|--------|------|
| Music | Master | table[music_level] | not music_on, or mute_all |
| Effects | Master | table[effects_level] | not effects_on, or mute_all |

## State transitions

- Title opens: music starts if ready, and keeps playing for the whole session.
- Option changes: bus properties update at once, the file is saved, and a level change plays `tick` as the sample.
- Overlay opens or closes: no change to the match, the music, or any effect that is playing.
- Fight ends, is skipped, or is aborted: the `fight` player stops.
- Match ends (win or draw): `win` or `draw` plays once, after the fight when there is one.

## Not changed

`new_match`, `apply_move`, `undo`, `resign`, `legal_moves`, `choose_ai_move`, `encode`, and `decode` keep their current dictionaries. A sound name or an option is not an argument to any of them. The board string, the discs, the grid, and the fights stay as they are.
