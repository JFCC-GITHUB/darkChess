# Research: Chinese Dark Chess (暗棋 / Banqi)

**Feature**: `specs/001-banqi-combat-game` | **Date**: 2026-11-05

All technical unknowns are resolved. No NEEDS CLARIFICATION items remain.

## Decision 1: Rendering stack

- **Decision**: TypeScript + PixiJS v8 on Vite, with procedural 2D effects and no external art assets.
- **Rationale**: The user chose "JS/TS + HTML5 2D Canvas / PixiJS" after comparing options. PixiJS v8 gives a WebGL/WebGPU-backed sprite and particle pipeline that stays at 60 FPS while rendering crisp Traditional Chinese characters as text (or pre-rendered text textures), and its particle/filter system covers slash trails, shockwaves, and screen shake without sprite sheets. Vite gives instant hot reload for UI iteration.
- **Alternatives considered**:
  - Three.js — stronger 3D tactility, but Chinese characters on 3D meshes need generated textures and the setup cost is higher for no gameplay benefit.
  - Pixel-art canvas/Phaser — charming, but low-resolution pixel fonts make 帥/將/傌/炮 hard to read.
  - Godot 4 (GDScript) — excellent built-in animation tooling, but requires the Godot editor and breaks the browser-first iteration loop.

## Decision 2: Engine/presentation boundary

- **Decision**: A pure TypeScript engine module (`src/engine/`) with zero imports from PixiJS or the DOM, consumed by the presentation layer through the serializable API in `contracts/engine-api.md`.
- **Rationale**: Satisfies Constitution Principles II and III directly: the full ruleset runs under Vitest in Node with no browser, and UI changes cannot cause rule regressions.
- **Alternatives considered**: Co-locating rules inside PixiJS scene classes — rejected because it makes rules untestable without a graphics context and violates the constitution.

## Decision 3: Board notation

- **Decision**: A custom compact Banqi notation: 32 characters, row-major from top-left, where uppercase = Red face-up, lowercase = Black face-up, the same letter prefixed conceptually by hidden state via a parallel 32-bit mask string. Concrete format: `<pieces> <hidden-mask> <turn>` where pieces use `K` General, `A` Advisor, `E` Elephant, `R` Chariot, `H` Horse, `C` Cannon, `S` Soldier (upper Red, lower Black), `*` empty, and the hidden mask is 32 chars of `1`/`0`.
- **Rationale**: No standard notation exists for Banqi (Xiangqi FEN cannot express face-down pieces or a 4x8 grid). This format is human-readable, diffable in tests, and round-trips losslessly, preserving the constitution's intent behind the FEN requirement.
- **Alternatives considered**: Xiangqi FEN with extensions — rejected as misleading; JSON board dumps — rejected as verbose for test fixtures.

## Decision 4: AI approach

- **Decision**: Bounded-depth minimax with alpha-beta pruning over a hand-tuned evaluation (material by rank, revealed-piece information value, cannon-screen threats), with a hard node/time budget so the search always returns within the pacing window. Difficulty tiers vary search depth and evaluation weights only: Casual (depth 1, opportunistic captures), Standard (depth 2), Challenging (depth 3–4 within budget).
- **Rationale**: The 4x8 board with hidden information has a modest branching factor once pieces are revealed; shallow search with a good evaluation is enough for a convincing opponent and trivially meets the 1.5 s response budget. Deterministic tie-breaking (fixed move ordering) keeps games reproducible in tests.
- **Alternatives considered**: Monte Carlo tree search — stronger on hidden-information games but harder to bound and to test deterministically; random-legal-move AI — too weak to satisfy the "Challenging" tier.

## Decision 5: Fight animations

- **Decision**: Four procedural animation archetypes implemented as PixiJS timelines (~1.2 s each, interruptible): Melee (lunge + slash trail + spark burst), Artillery (arcing projectile + impact ring, used for cannon jumps), Royal (gold shockwave, used when a General captures), GiantSlayer (zoom pulse + critical-hit flash, used when a Soldier captures a General). A skip flag short-circuits any archetype to its end state in under 0.2 s.
- **Rationale**: Procedural effects need no art pipeline, satisfy the "fancy" requirement with distinct choreography per spec, and are trivially skippable since they never own game state — the engine resolves the capture first, then the view animates toward the already-committed state.
- **Alternatives considered**: Pre-rendered sprite-sheet animations — requires an art pipeline the project does not have; CSS animations over DOM pieces — weaker particle effects and harder to keep at 60 FPS with 32 pieces.

## Decision 6: Input model

- **Decision**: Pointer-unified input (mouse and touch via PixiJS pointer events): tap a face-down piece to flip; tap own face-up piece to select and show legal destinations; tap a highlighted square to move/capture; tap elsewhere to deselect.
- **Rationale**: Matches the spec's click/tap interaction model with one code path for desktop and mobile.
- **Alternatives considered**: Drag-and-drop — ambiguous with scrolling on touch devices; rejected for v1.