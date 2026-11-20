# Tasks

## 1. Sprite pipeline and General spike

- [x] 1.1 Add `python/fighters.py` (reusing the ideas of `python/pixel_character.py`) with fixed per-rank recipes, repeatable output and a facing direction (keeping its shading, outline and scaling); verify two runs for the General give identical PNGs
- [x] 1.2 Add pose offsets and strip export, then generate the General with idle (4), attack (5-6), hurt (2) and death (4) strips; view the PNGs and verify each clip reads clearly and the silhouette is distinct
- [x] 1.3 Add a clip data file (frame counts and timings per rank and animation) and a loader; verify a test loads it and reports the General's clips
- [x] 1.4 Implement red and black palette swap with nearest-neighbor scaling; verify a screenshot shows crisp pixels and both sides distinguishable
- [x] 1.5 Review the General with the user and get approval of the art direction before drawing the other ranks

## 2. Fighter stage in the fight layer

- [x] 2.1 Extend `FightLayer.play` to take attacker and defender rank and color, and update `main.gd` `_play_fight` to pass them; verify `flow_test.gd` still passes
- [x] 2.2 Draw the two fighters facing each other with idle, attack, hurt and death driven by the single fight time value; verify a General-vs-General fight shows the full sequence
- [x] 2.3 Keep the glyph-to-tray slide after the death clip; verify the captured glyph still reaches its tray and the board result is unchanged
- [x] 2.4 Fall back to the old block effect for ranks without a sheet; verify a capture involving an undrawn rank still plays and finishes
- [x] 2.5 Add tests for skip, fast and abort: each ends in a bounded time, leaves nothing drawn, and emits `finished` exactly once

## 3. Archetype choreography

- [x] 3.1 Add a choreography table mapping melee, artillery, royal and giant-slayer to timing windows, shake and flash; verify a unit test reads each kind's table
- [x] 3.2 Implement melee and royal strikes (lunge, heavy blow, larger flash); verify by playing each kind in the running game
- [x] 3.3 Implement artillery: attacker stays in place and fires a projectile that reaches the defender; verify by playing a cannon capture
- [x] 3.4 Implement giant-slayer so the small Soldier visibly overcomes the General; verify by playing Soldier captures General

## 4. Remaining ranks

- [x] 4.1 Add recipes and strips for Advisor and Elephant; verify distinct silhouettes in a side-by-side contact sheet
- [x] 4.2 Add recipes and strips for Chariot and Horse; verify the same contact sheet check
- [x] 4.3 Add recipes and strips for Cannon and Soldier, with the Soldier visibly smaller; verify the same contact sheet check
- [x] 4.4 Remove the block-effect fallback and unused effect code; verify the full test suite passes and a capture of every rank pair plays

## 5. Integration

- [x] 5.1 Play a full match against the computer at normal and fast speeds; verify no stalled turn, stuck sprite or double completion

## 6. Fight sounds

- [x] 6.1 Add synthesized `swing`, `hit` and `fall` effects and per-moment sound cues from the fighter stage (swing at the strike, hit at impact, fall as the defender drops, slide as the glyph leaves); verify the suite passes with a new test that checks the cue order, and that fast and skipped fights emit none
