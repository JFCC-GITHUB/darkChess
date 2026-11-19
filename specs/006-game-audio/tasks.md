# Tasks: Game Audio and Sound Options

**Input**: Design documents from `/specs/006-game-audio/`

**Prerequisites**: plan.md, spec.md, research.md, data-model.md, contracts/sound.md, quickstart.md

**Tests**: The spec does not request a new rule suite. Polish extends the existing flow test with audio state checks, then runs the headless suite and the quickstart. Listening is a manual step.

**Organization**: Tasks are grouped by user story so each story can be implemented and checked on its own.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Can run in parallel (different files, no dependencies)
- **[Story]**: Which user story this task belongs to (US1, US2, US3)
- Include exact file paths in descriptions

## Path Conventions

- Godot project: `game/`
- Sample making: `game/presentation/synth.gd`
- Audio node, buses, options, saving: `game/presentation/audio.gd`
- Options overlay: `game/presentation/options.gd`
- Words and icons: `game/presentation/copy.gd`
- Rules stay in `game/engine/` and are not edited. `board_view.gd` and `fights.gd` are not edited

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Add the new scripts and keep audio files out of the project

- [X] T001 Create `game/presentation/synth.gd` as `extends RefCounted`, `game/presentation/audio.gd` as `extends Node`, and `game/presentation/options.gd` as `extends Control`, each with only its header for now. Do not add a `.wav`, `.ogg`, `.mp3`, `.mid`, or any imported audio under `game/`. Do not edit any file in `game/engine/`, `game/presentation/board_view.gd`, or `game/presentation/fights.gd`. Leave `game/presentation/theme.gd` unchanged per `specs/006-game-audio/research.md` Decision 1

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Make the sounds, the options state, the buses, and the player API before any story calls them

**⚠️ CRITICAL**: No user story work can begin until this phase is complete

- [X] T002 [P] In `game/presentation/synth.gd`, build every sound as a 16-bit mono 22050 Hz `AudioStreamWAV` from code: `effect(name)` for `flip`, `slide`, `fight`, `refuse`, `undo`, `resign`, `win`, `draw`, `tick`, and `click`, and `music()` for one loop. Each effect is a different short sound made from decaying sine tones and a little noise. `fight` is at most 1.1 seconds. Every other effect is at most 0.8 seconds. `win` rises and `draw` stays even. `music()` is about 24 seconds, a calm pentatonic melody over a soft sustained bass, with `loop_mode` forward, `loop_begin` 0, and `loop_end` at the last sample, and the first and last samples both near zero so the loop has no click. Peak levels keep every effect clearly above the music at the default levels. An unknown name returns null. Per `specs/006-game-audio/research.md` Decision 1 and Decision 6

- [X] T003 In `game/presentation/audio.gd`, add the sound options and the buses. Fields: `music_on` bool default true, `effects_on` bool default true, `music_level` int 0 to 10 default 4, `effects_level` int 0 to 10 default 7, and `mute_all` bool default false, clamped on every set. Add a `config_path` variable that defaults to `user://sound.cfg`, save to it on every change with `ConfigFile` section `sound` and one key per field, and load it at startup. A missing, unreadable, or wrong-typed value gives that field's default. Create the buses `Music` and `Effects` under Master if they are missing. Set each bus's mute to `not on or mute_all` and its volume from a fixed step table: step 0 is silence, step 10 is about -6 dB for Music and about -2 dB for Effects, and at every step Effects is louder than Music. `mute_all` keeps the saved levels. Do not touch `game/engine/`. Per `specs/006-game-audio/data-model.md` and research Decision 2, Decision 3, and Decision 7

- [X] T004 In `game/presentation/audio.gd` (after T002 and T003), build the sounds on a worker thread with `WorkerThreadPool` and poll for completion in `_process`, so no frame is blocked. Add `play(name)` over a pool of four `AudioStreamPlayer` nodes on the Effects bus, where a new sound takes the oldest player and cuts that older sound. Add a dedicated player for `fight` and `stop_fight()`. Add `start_music()` that starts one looping player on the Music bus once its buffer is ready and never restarts a running one. Every entry point does nothing when its stream is absent, and no call raises an error when there is no audio device. Per research Decision 2 and Decision 7

**Checkpoint**: Audio can play any of the ten sounds and the music, with options applied to the buses. Story work can begin.

---

## Phase 3: User Story 1 - Sounds that answer each action (Priority: P1) 🎯 MVP

**Goal**: A flip, a slide, a fight, a refused move, 悔棋, 認輸, a win, a draw, a title move, and a confirm each make their own sound.

**Independent Test**: Start 兩人對弈. Flip, slide, capture, try an illegal move, press 悔棋, and finish by 認輸. Each plays its own sound and the match behaves as before. On the title, each selection move ticks and each confirm clicks.

### Implementation for User Story 1

- [X] T005 [US1] In `game/presentation/main.gd`, create the `audio.gd` node as a child in `_ready`. In `_commit`, play `flip` for kind `flip` and `slide` for kind `slide` right after the engine accepts the move, for the player and for the computer. In `_play_fight`, play `fight`, and call `stop_fight()` in `_on_fight_finished`, in `_on_skip`, and wherever a fight is aborted. In `_on_square`, play `refuse` when no legal move is chosen, and change nothing else. In `_on_undo`, play `undo` only when an undo happened and no other sound. In `_on_resign`, play `resign`. When a match ends, play `win` or `draw` once, after the fight ends or at once when no fight is running. No sound call may delay or gate a move. Per `specs/006-game-audio/contracts/sound.md` Events

- [X] T006 [P] [US1] In `game/presentation/welcome.gd`, add the signals `cursor_moved` and `row_confirmed`. Emit `cursor_moved` when `_move` changes the selection, and `row_confirmed` when a row is confirmed. Keep the red blinking `>`, the same keys, and the rule that `new_match` is not called until a way to play is confirmed. Per `specs/006-game-audio/contracts/sound.md` Events

- [X] T007 [US1] In `game/presentation/main.gd` (after T005 and T006), connect `welcome.cursor_moved` to `tick` and `welcome.row_confirmed` to `click`, and play `click` when 新局 is pressed. 悔棋 and 認輸 keep their own sounds and do not click. Per `specs/006-game-audio/contracts/sound.md` Events

**Checkpoint**: Every action in the contract is heard, and the match behaves as before.

---

## Phase 4: User Story 2 - Background music (Priority: P1)

**Goal**: One calm tune starts with the title, loops without a gap, stays under the effects, and is never restarted by a new match, 新局, or the options.

**Independent Test**: Open the game. The music starts within two seconds. Start a match and play for five minutes. The music never stops or restarts, and every effect is clearly louder than it.

### Implementation for User Story 2

- [X] T008 [US2] In `game/presentation/main.gd` (after T007), call `audio.start_music()` from `_ready` so the tune starts as soon as its buffer is ready, and do not call it again from `_begin`, `_drop_to_title`, or any other screen change. Check in `game/presentation/audio.gd` that a repeated `start_music()` leaves a running tune untouched and that the loop points match the end of the buffer. Per `specs/006-game-audio/contracts/sound.md` Music and research Decision 2

**Checkpoint**: Music plays under the whole session at a level below the effects.

---

## Phase 5: User Story 3 - Sound options the player controls (Priority: P2)

**Goal**: 聲音設定 opens from the title and from the panel. It offers 音樂, 音樂音量, 音效, 音效音量, 全部靜音, and 返回, applies each change at once, and remembers them.

**Independent Test**: Open 聲音設定. Turn 音樂 off and on, 音效 off and on, change both levels and hear a sample tick, turn 全部靜音 on and off, then close and reopen the game and find every setting as left. Opening it during a match changes nothing in the match.

### Implementation for User Story 3

- [X] T009 [US3] In `game/presentation/copy.gd`, add six phrases: `sound_options` 聲音設定, `music` 音樂, `music_level` 音樂音量, `effects` 音效, `effects_level` 音效音量, `mute_all` 全部靜音, so the table holds 33 phrases. Add six 16 by 16 masks for those ids so the table holds 32 icons. Each mask is distinct from all 26 existing masks and from each other. Colors are only ink `#3A2E22`, red `#C4232A`, black `#1C1C1C`, and blue-gray `#5E7C8A` from `game/presentation/theme.gd`. Do not create a `Texture2D` or a picture file. `back` 返回 and its icon are reused. Per `specs/006-game-audio/contracts/sound.md` New words and New icons

- [X] T010 [P] [US3] In `game/presentation/options.gd`, build the overlay: a cream backdrop covering the window with the title frame and the same four corner clusters, and six rows in this order: 音樂 (on or off box), 音樂音量 (`-`, `+`, and 10 pixel blocks, 0 to 10), 音效 (box), 音效音量 (level), 全部靜音 (box), and 返回. Each row has its own icon from `game/presentation/copy.gd` beside the words and the red blinking `>` for the selection. Keys: up and down move, left and right change a level or flip a box, Enter or Space change the row, Esc closes. A click changes the row. Each change calls the setters in `game/presentation/audio.gd` and a level change plays `tick` as the sample. Add `open()`, `close()`, `is_open()`, and a `closed` signal. The overlay reads and writes only audio options, never the match. The box marks are drawn like the skip box in `game/presentation/hud.gd`. Per `specs/006-game-audio/contracts/sound.md` Options overlay and research Decision 5

- [X] T011 [P] [US3] In `game/presentation/welcome.gd` (after T006), add the third title row 聲音設定 with its icon, so the title rows are 兩人對弈, 對電腦, and 聲音設定. Add an `options_requested` signal emitted when that row is confirmed. Confirming it deals nothing and does not call `new_match`. Keep the strength list and 返回 as they are. Per `specs/006-game-audio/contracts/sound.md` Order of the title rows

- [X] T012 [P] [US3] In `game/presentation/hud.gd`, add a 聲音設定 button with its icon below 新局 and above the skip row, built like the other buttons, and an `options_pressed` signal. Keep the panel content inside the 288 pixel width at 1280 by 720. Do not change 悔棋, 認輸, 新局, or the skip action. Per `specs/006-game-audio/contracts/sound.md` Events

- [X] T013 [US3] In `game/presentation/main.gd` (after T008, T010, T011, and T012), create the `options.gd` overlay above the board, panel, and title. Open it from `welcome.options_requested` and `hud.options_pressed`, play `click` on open, and on `closed` return to the screen that opened it. While it is open the match dictionary, the board, the fights, and the AI are not paused or changed, and board clicks are blocked by the overlay. Per `specs/006-game-audio/contracts/sound.md` Options overlay

**Checkpoint**: The options work from both screens and survive a restart.

---

## Phase 6: Polish & Cross-Cutting Concerns

**Purpose**: Check the audio state, the suite, the panel fit, and the quickstart

- [X] T014 In `game/tests/flow_test.gd`, update the title checks for three rows (the index checks that stop at 1 now stop at 2, and the row ids are `two_players`, `computer`, `sound_options`), and change the phrase and icon count checks to 33 and 32. Add checks that: the sound table has the ten names and each buffer is not empty; `music()` has loop mode forward and loop points at 0 and the last sample; the defaults are music on at 4, effects on at 7, mute off; a save and load round trip through a temporary `config_path` restores every field; levels outside 0 to 10 and wrong-typed values give clamped or default values; a level change or mute changes the bus volume or mute and keeps the saved levels; and opening the overlay, and picking an illegal square, leave the match dictionary equal to a copy taken before. Keep the wide-board checks. Do not add a rule test and do not edit `game/engine/`. Per research Decision 8

- [X] T015 Run `godot --headless --path game -s res://tests/run.gd` from the repo root and confirm it prints `failed 0` and exits 0. Run `find game -type f \( -name '*.wav' -o -name '*.ogg' -o -name '*.mp3' -o -name '*.png' -o -name '*.svg' \)` and confirm it prints no paths

- [X] T016 Measure the minimum width of the panel column in `game/presentation/hud.gd` with the new 聲音設定 button, in a computer match before the first flip and after a result, and confirm it is at most 288 pixels, the panel content width at 1280 by 720. Open the overlay in the same window and confirm every row, icon, and level block fits without being cut off. Per FR-010 and SC-004

- [ ] T017 Run `./play` from the repo root and complete scenarios A through D in `specs/006-game-audio/quickstart.md`, listening to confirm every effect is clearly louder than the music. Tune the step table in `game/presentation/audio.gd` and the effect peaks in `game/presentation/synth.gd` by ear if not

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: No dependencies
- **Foundational (Phase 2)**: Depends on T001. T002 and T003 can run together. T004 depends on both. Blocks every user story
- **User Story 1 (Phase 3)**: Depends on T004. T006 does not depend on T005. T007 depends on T005 and T006
- **User Story 2 (Phase 4)**: Depends on T004. T008 edits `main.gd`, so it follows T007
- **User Story 3 (Phase 5)**: Depends on T004. T010, T011, and T012 depend on T009. T011 also depends on T006. T013 depends on T008, T010, T011, and T012
- **Polish (Phase 6)**: T014 depends on all stories being present. T015 depends on T014. T016 depends on T012 and T013. T017 depends on T015 and T016

### User Story Dependencies

- **User Story 1 (P1)**: Starts after T004
- **User Story 2 (P1)**: Starts after T004. Music plays on its own with no effects wired
- **User Story 3 (P2)**: Starts after T004 and adds the options on top of the sounds and music already working

### Parallel Opportunities

- T002 and T003 touch different files and can run together after T001
- T005 and T006 touch different files and can run together after T004
- T010, T011, and T012 touch different files and can run together after T009
- Do not run T005, T007, T008, and T013 together. All edit `game/presentation/main.gd`
- Do not run T003 beside T004. Both edit `game/presentation/audio.gd`
- Do not run T006 beside T011. Both edit `game/presentation/welcome.gd`

### Parallel Example: foundational sounds

```text
T002 game/presentation/synth.gd
T003 game/presentation/audio.gd
```

Then T004 on `game/presentation/audio.gd`, then T005 and T006 together, then T007 and T008 in order, then T009, then:

```text
T010 game/presentation/options.gd
T011 game/presentation/welcome.gd
T012 game/presentation/hud.gd
```

Then T013 and T014 through T017.

---

## Implementation Strategy

### MVP First (User Story 1 Only)

1. Complete T001 through T004
2. Complete T005 through T007
3. Stop and listen: flip, slide, fight, refusal, undo, resign, win or draw, and the title tick and click

### Incremental Delivery

1. Sounds and buses (T001 to T004)
2. Sound effects wired in (US1)
3. Background music (US2)
4. Options overlay and saving (US3)
5. Flow checks, headless suite, no audio files, panel fit, then the four quickstart scenarios

---

## Notes

- [P] means a different file and no unfinished dependency
- Do not store a sound name or an option in the match dictionary or the board string
- The headless run uses the dummy audio driver, so it checks state only; listening is T017
- Commit after each task or after the parallel wave

## Phase 7: Convergence

- [X] T018 MEDIUM: In `game/presentation/audio.gd`, emit a `sound_played(name)` signal at the top of `play`. In `game/tests/flow_test.gd`, record it and assert that, in a two-player match, flipping plays `flip` once, picking an illegal destination with a piece selected plays `refuse` once and leaves the match dictionary equal to a copy taken before, `_on_undo` plays `undo` and no other sound, and `_on_resign` plays `resign` per US1/AC1, AC4, AC5, T014 (partial)
- [X] T019 LOW: In `game/presentation/main.gd`, rename the `options` parameter of `_begin` (it hides the `options` overlay member inside that function) and update its two callers' arguments if needed, so the overlay member is not shadowed per plan: source layout (unrequested)
- [X] T020 LOW: In `game/tests/flow_test.gd`, free the `main` node and the extra `Audio` nodes with `free()` before returning, so the headless run no longer prints "2 ObjectDB instances were leaked at exit", and confirm the suite still prints `failed 0` per plan: Testing (partial)

## Phase 8: Convergence

- [X] T021 HIGH: In `game/presentation/hud.gd`, set `focus_mode = Control.FOCUS_NONE` on every button made by `_cream_button` (and on the skip row), and in `game/presentation/options.gd` call `grab_focus` or otherwise make sure keys reach the overlay, so that after 聲音設定 is clicked on the panel, Enter, Space, and the arrow keys act on the overlay and never re-fire a panel button. In `game/tests/flow_test.gd`, open the overlay from `_on_options_pressed` and assert that `on_key(KEY_ENTER)` on the 返回 row closes it and that no panel button holds focus, per FR-006 and contracts/sound.md Options overlay keys (partial)
- [X] T022 MEDIUM: In `game/presentation/main.gd`, stop the delayed `win` sound from `_on_resign` when the resign is undone: bump `match_gen` in `_on_undo` or check `state["status"] == "won"` inside the timer callback. In `game/tests/flow_test.gd`, assert that 認輸 then an immediate 悔棋 plays no `win` once the timer would have fired, per spec Edge Cases (a sound never plays after its action is gone; 悔棋 plays only its own sound) (partial)
- [X] T023 LOW: In `game/presentation/main.gd`, make `_on_resign` stop a running fight sound (call `audio.stop_fight()` and abort the fight picture, or return while `_busy()`), so 認輸 pressed mid-fight does not layer `resign` and `win` over the fight sound, per FR-002 and FR-003 (partial)
- [X] T024 LOW: In `game/presentation/options.gd`, make a click on a level row's caption or icon step that level with `_activate()`, while the `-` and `+` labels keep nudging by one, so every click on a row changes it, per contracts/sound.md Options overlay (partial)
- [X] T025 LOW: In `game/presentation/copy.gd`, give `effects_level` its own 8 by 8 shape instead of the `steps` shape shared with `music_level`, so the two level icons differ in silhouette and not only in tint, and keep all 32 masks distinct, per FR-010 and contracts/sound.md New icons (partial)

## Phase 9: Convergence

- [ ] T026 LOW: In `game/presentation/main.gd`, stop a second `win` sound when 認輸, 悔棋, and 認輸 are pressed again inside 0.45 s (two live timers both pass the `_play_resign_win` check): keep a `resign_token` counter that `_on_resign` and `_on_undo` both increment, bind the current value to the timer, and play `win` only when it still matches and the status is `won`. In `game/tests/flow_test.gd`, call resign, undo, resign, then fire the first timer's callback and assert no `win` plays, per spec Edge Cases (a sound never plays after its action is gone; 悔棋 plays only its own sound) (partial)
