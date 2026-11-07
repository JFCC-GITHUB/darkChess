# Implementation Plan: Chinese Dark Chess (暗棋 / Banqi) with Fancy Fight Animations

**Branch**: `001-banqi-combat-game` | **Date**: 2026-11-05 | **Spec**: [spec.md](./spec.md)

**Input**: Feature specification from `specs/001-banqi-combat-game/spec.md`

## Summary

Build a browser-playable Chinese Dark Chess (暗棋 / Banqi) game supporting local two-player pass-and-play and single-player vs. computer, with stylized fight animations on every capture. The technical approach (chosen by the user) is **TypeScript + HTML5 Canvas / PixiJS**: a pure, headless TypeScript rules engine tested with Vitest, rendered by a PixiJS v8 presentation layer that drives procedural 2D combat effects (slash trails, shockwaves, screen shake, cannon arcs) with no external art assets.

## Technical Context

**Language/Version**: TypeScript 5.x (strict mode) on Node.js 22+

**Primary Dependencies**: PixiJS v8 (2D WebGL/WebGPU renderer), Vite 6 (dev server + bundler), Vitest (unit/integration tests)

**Storage**: None — in-memory match state only; no persistence in v1

**Testing**: Vitest (headless engine unit tests + DOM-free integration tests)

**Target Platform**: Modern desktop/mobile browsers (Chrome, Firefox, Safari, Edge); responsive layout for mouse and touch

**Project Type**: Single-page browser game (client-side only)

**Performance Goals**: 60 FPS board interaction (<16 ms input response); AI reply within 1.5 s including pacing delay; fight animation ≤1.5 s (≤0.2 s in skip mode)

**Constraints**: Fully offline-capable (no network calls); engine must run headless without a browser or graphics context; zero external art/sprite dependencies

**Scale/Scope**: Single local session, 1 match at a time, 32 pieces, ~6 screens (menu, difficulty select, board, game-over, settings overlay)

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principle | Status | Notes |
|-----------|--------|-------|
| I. Deterministic, authentic rules engine | PASS (scoped) | Banqi ruleset is deterministic and fully specified in `spec.md`; see Complexity Tracking for the Xiangqi-vs-Banqi scope note |
| II. Decoupled engine & presentation | PASS | `src/engine/` is pure TS with zero PixiJS imports; presentation consumes a serializable API |
| III. Test-first engine verification | PASS | Vitest suite covers every rank interaction, cannon screen rule, stalemate, and draw before UI work |
| IV. Responsive, readable experience | PASS | 60 FPS target, async AI (bounded search), skip-animation control, distinct Red/Black rendering |
| V. Simplicity & incremental delivery | PASS | Vertical slices: engine → PvP loop → AI → animations |
| Board notation & undo safety | PASS | Custom Banqi notation (see research.md); undo stack is part of match state |
| Zero-crash guarantee | PASS | Engine returns validation results; never throws on illegal input |

## Project Structure

### Documentation (this feature)

```text
specs/001-banqi-combat-game/
├── plan.md              # This file
├── research.md          # Phase 0 output
├── data-model.md        # Phase 1 output
├── quickstart.md        # Phase 1 output
├── contracts/           # Phase 1 output
│   └── engine-api.md
└── tasks.md             # Phase 2 output (/speckit.tasks — not created here)
```

### Source Code (repository root)

```text
src/
├── engine/              # Pure TS, no rendering imports (headless-testable)
│   ├── types.ts         # Piece, Square, Move, MatchState
│   ├── rules.ts         # Rank hierarchy, capture legality, cannon screen rule
│   ├── board.ts         # 4x8 grid, shuffling, notation import/export
│   ├── match.ts         # Turn flow, flip/move application, undo, end conditions
│   └── ai.ts            # Computer opponent (Casual / Standard / Challenging)
├── presentation/        # PixiJS rendering & animation (depends on engine API only)
│   ├── app.ts           # PixiJS application bootstrap, resize handling
│   ├── board-view.ts    # Board, pieces, highlights, captured trays
│   ├── animations.ts    # Flip, move, and fight-animation archetypes
│   └── hud.ts           # Turn indicator, counters, menus, game-over overlay
├── main.ts              # Wiring: input → engine → presentation
└── style.css

tests/
├── unit/                # rules.test.ts, board.test.ts, match.test.ts, ai.test.ts
└── integration/         # full-match.test.ts (scripted games to victory/draw)

index.html
package.json
tsconfig.json
vite.config.ts
```

**Structure Decision**: Single project with a strict `src/engine` / `src/presentation` split. The engine is a plain TypeScript module with no DOM or PixiJS dependency so the entire ruleset is verified by Vitest in Node. The presentation layer is the only code that imports PixiJS and is exercised via the quickstart playability checks.

## Complexity Tracking

> Constitution Check deviations that require justification

| Violation | Why Needed | Simpler Alternative Rejected Because |
|-----------|------------|-------------------------------------|
| Constitution Principle I specifies standard Xiangqi (9x10, palace, river, check/checkmate); this feature implements Banqi (暗棋, 4x8 hidden pieces) instead | The approved feature spec `specs/001-banqi-combat-game/spec.md` explicitly scopes v1 to Banqi per user direction ("暗棋 1st"); the constitution was ratified before the game variant was chosen | Implementing full Xiangqi first would contradict the approved spec and delay the requested deliverable. A constitution amendment to generalize Principle I ("the chosen Chinese chess variant's rules, faithfully and deterministically") is recommended before `/speckit.tasks`, but the spirit of the principle — authentic, deterministic, tested rules — is fully honored here |
| Custom Banqi board notation instead of standard Xiangqi FEN (Technical & Domain Standards) | Xiangqi FEN describes a 9x10 face-up board and cannot encode face-down pieces or a 4x8 layout | No standard notation exists for Banqi; the custom notation defined in `research.md` preserves the constitution's intent (reproducible, debuggable serialization) |