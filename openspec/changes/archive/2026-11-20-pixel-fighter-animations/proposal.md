# Proposal

## Why

Captures in Banqi are the game's signature moment, but today's fights are only
blocks and rings drawn over two Chinese characters (`game/presentation/fights.gd`).
There are no fighters. Pixel-art heroes that lunge, strike, get hurt and fall
would make each capture feel like a duel, and they match the game's blocky
retro look.

## What Changes

- Add a pixel-art fighter for each of the 7 ranks (General, Advisor, Elephant,
  Chariot, Horse, Cannon, Soldier), with red and black sides made by palette
  swap from one shared sprite set.
- Each fighter has idle, attack, hurt and death animations at about 32x32.
- Capture fights play on a short stage overlay: the attacker and defender face
  each other, the attacker strikes, the defender is hurt and falls, then the
  captured glyph goes to the tray as before.
- The four existing archetypes (melee, artillery, royal, giant-slayer) stay as
  the choreography. Each picks its own clips, impact effects and camera shake.
  The Soldier-beats-General fight stresses the size contrast.
- Keep the existing fast and skip behavior: a skipped or fast fight finishes
  quickly and always emits `finished`, so turn flow never stalls.
- Build in stages. First one fighter (the General) with the stage, to judge art
  quality and animation feel. Then the other six ranks.
- The sprites are generated as PNG sheets by extending the existing
  `python/pixel_character.py`, not hand-drawn.

No change to rules, AI or the engine. No breaking changes.

## Capabilities

### New Capabilities
- `pixel-fighter-animations`: pixel-art fighters per rank and side, and the
  stage overlay that plays idle, attack, hurt and death for captures, including
  skip, fast and abort behavior.

### Modified Capabilities

None. `openspec/specs/` is empty, and the earlier fancy-fight requirement lives
in the legacy speckit spec `specs/001-banqi-combat-game`. This change replaces
how that requirement is shown without altering rules or turn flow.

## Impact

- Code: `game/presentation/fights.gd` (stage and clip playback),
  `game/presentation/main.gd` (passes attacker and defender rank and color to
  the fight), possibly `game/presentation/theme.gd` (palette).
- New assets: sprite sheets under `game/` (about 7 characters). The generator
  stays in `python/` (needs Pillow) and is not part of the game runtime.
- Existing audio hooks (`audio.stop_fight`) and the `finished` signal must keep
  working. Fight timing may grow from 1.2s, so the existing skip option matters
  more.
- Tests: `game/tests/flow_test.gd` must still pass. Animation timing and
  skip/abort need new coverage.
- Open risk: generated pixel art may not look "handsome" at first. The staged
  General-first spike exists to find that out early.
