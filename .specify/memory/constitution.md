<!--
Sync Impact Report
- Version change: 1.0.0 → 2.0.0
- Rationale: The accepted game is Chinese Dark Chess (Banqi), not 9×10 Xiangqi. Notation, check, and redo were rewritten to match that scope.
- List of modified principles:
  - I. Authentic Xiangqi Rules & Deterministic Engine → I. Authentic Banqi Rules & Deterministic Engine
  - II. Decoupled Engine & Presentation Architecture (Xiangqi/FEN wording → Banqi board string)
  - III. Test-First Rule & Engine Verification (examples now Banqi ranks, cannon screen, first flip, quiet-ply draw)
  - IV. Responsive & Intuitive Player Experience (game-over notification; check removed)
- Modified sections:
  - Technical & Domain Standards: Banqi board string; undo only, redo not required
  - Development Workflow & Quality Gates: smoke check no longer requires check or checkmate
- Removed sections: None
- Follow-up TODOs: None
- Dependent artifacts aligned: specs/002-gdscript-migration/plan.md Constitution Check and Complexity Tracking
-->
# Chinese Dark Chess (Banqi) Constitution

## Core Principles

### I. Authentic Banqi Rules & Deterministic Engine
- The game core MUST implement Chinese Dark Chess (Banqi) as specified in `specs/001-banqi-combat-game/spec.md`: a 4×8 board, 32 pieces, a face-down opening, color taken from the first flip, orthogonal one-step moves, the rank capture table, Cannon movement and exactly-one-screen capture, and Soldier-takes-General.
- Rule evaluation and state transitions MUST be deterministic and side-effect-free. The same seed and the same moves MUST produce the same board string.
- That string is `<pieces> <hidden-mask> <turn>` from `specs/002-gdscript-migration/research.md` Decision 6. Xiangqi FEN and `h2e2` coordinates do not apply.
- Rationale: Player trust and a fair computer opponent depend on an unambiguous, bug-free rule engine where identical move sequences always yield identical game states.

### II. Decoupled Engine & Presentation Architecture
- The core Banqi rule engine, board representation, move generator, and AI/evaluation logic MUST be isolated from UI rendering, audio, animation, and network transport layers.
- The engine MUST expose a clean, serializable programmatic API (moves, legal move queries, board-string import/export, game status) that can run headless in CLI tools and automated test runners without a browser or graphics context.
- Rationale: Strict separation of concerns allows independent testing of complex board rules, reuse of the engine across local pass-and-play, AI opponents, or online play, and UI changes without risking rule regressions.

### III. Test-First Rule & Engine Verification (NON-NEGOTIABLE)
- Every rule, piece movement constraint, edge case (rank capture, Cannon screen, first flip, and the quiet-ply draw), and state transition MUST be covered by automated unit tests before or alongside implementation.
- Bug fixes in rule resolution MUST begin with a failing reproduction test case (using the board string plus the move) before modifying engine code.
- Rationale: Board game logic has combinatorial edge cases that are slow and error-prone to verify manually through a UI.

### IV. Responsive & Intuitive Player Experience
- The user interface MUST provide clear visual distinction for pieces (traditional/simplified characters or clear iconography, plus Red vs. Black side differentiation), valid move indicators, last-move highlights, and an immediate game-over notification.
- Local player interactions (selecting a piece, highlighting legal moves, executing a move) MUST respond within 16ms (60 FPS target) with zero UI thread blocking; any AI search MUST run asynchronously or within bounded time slices so the UI remains responsive.
- Rationale: Smooth tactile feedback and clear board readability are essential for an enjoyable strategy game experience.

### V. Simplicity & Incremental Delivery
- Features MUST be delivered in vertical, playable increments starting from a rock-solid core (board state + legal moves + local two-player loop) before layering AI difficulty levels, animations, sound effects, or networking.
- Avoid speculative abstractions, over-engineered frameworks, or premature optimization until profiled or required by an active specification (YAGNI).
- Rationale: Keeping the architecture lean ensures the game reaches a playable, verifiable state quickly and remains maintainable.

## Technical & Domain Standards

- **Board & Move Notation**: Board states MUST round-trip through the Banqi string `<pieces> <hidden-mask> <turn>` defined in `specs/002-gdscript-migration/research.md` Decision 6. Xiangqi FEN and `h2e2` coordinates do not apply.
- **State Immutability / Undo Safety**: Game history MUST support undo of the last ply, restoring the saved board string without corrupting the match. Redo is not required.
- **Zero-Crash Guarantee**: Invalid inputs or illegal move attempts from any caller (UI or external) MUST be rejected gracefully with explicit validation results, never causing unhandled exceptions or corrupted board state.

## Development Workflow & Quality Gates

- **Specification-First**: New gameplay features, UI screens, or AI modes MUST be defined via feature specifications and implementation plans prior to coding.
- **Automated Verification Gate**: All unit and integration tests for the rule engine and state management MUST pass with zero errors before any task or pull request is marked complete.
- **Playability Smoke Check**: UI-affecting changes MUST verify that a complete game lifecycle (start game, make legal moves, reject illegal moves, detect victory or draw, reset/restart) functions end-to-end.

## Governance

- This Constitution supersedes ad-hoc implementation choices across all specifications, plans, and tasks in the project.
- Amendments to this Constitution require:
  1. Documented rationale for the change.
  2. Updating `.specify/memory/constitution.md` with an incremented semantic version (`MAJOR.MINOR.PATCH`).
  3. Recording a Sync Impact Report to ensure dependent specifications and plans remain aligned.
- Versioning Policy:
  - **MAJOR**: Backward-incompatible governance changes, removal of core principles, or fundamental redefinition of project scope.
  - **MINOR**: Addition of new principles, new governance sections, or materially expanded technical standards.
  - **PATCH**: Wording clarifications, typo fixes, or non-semantic refinements.
- Compliance Review: Every specification (`/speckit.specify`), implementation plan (`/speckit.plan`), and task list (`/speckit.tasks`) MUST be checked against these Core Principles before implementation begins.

**Version**: 2.0.0 | **Ratified**: 2026-11-05 | **Last Amended**: 2026-11-11
