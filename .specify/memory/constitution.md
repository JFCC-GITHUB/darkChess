<!--
Sync Impact Report
- Version change: [CONSTITUTION_VERSION] (uninitialized template) → 1.0.0
- List of modified principles:
  - [PRINCIPLE_1_NAME] → I. Authentic Xiangqi Rules & Deterministic Engine
  - [PRINCIPLE_2_NAME] → II. Decoupled Engine & Presentation Architecture
  - [PRINCIPLE_3_NAME] → III. Test-First Rule & Engine Verification (NON-NEGOTIABLE)
  - [PRINCIPLE_4_NAME] → IV. Responsive & Intuitive Player Experience
  - [PRINCIPLE_5_NAME] → V. Simplicity & Incremental Delivery
- Added sections:
  - Technical & Domain Standards (replaced [SECTION_2_NAME])
  - Development Workflow & Quality Gates (replaced [SECTION_3_NAME])
- Removed sections: None
- Follow-up TODOs: None
-->
# Chinese Chess (Xiangqi) Constitution

## Core Principles

### I. Authentic Xiangqi Rules & Deterministic Engine
- The game core MUST faithfully implement standard Chinese Chess (Xiangqi) rules: a 9x10 grid with palace and river boundaries, exact piece movement and capture semantics (General, Advisor, Elephant, Horse with leg-blocking, Chariot, Cannon with screen-jumping, Soldier river-crossing), flying-general prohibition, check, checkmate, and stalemate (which is a loss for the stalemated player in Xiangqi).
- All rule evaluation and state transitions MUST be 100% deterministic, side-effect-free, and reproducible from a standard board notation (Xiangqi FEN) and move history.
- Rationale: Player trust and AI/multiplayer fairness depend on an unambiguous, bug-free rule engine where identical move sequences always yield identical game states.

### II. Decoupled Engine & Presentation Architecture
- The core Xiangqi rule engine, board representation, move generator, and AI/evaluation logic MUST be isolated from UI rendering, audio, animation, and network transport layers.
- The engine MUST expose a clean, serializable programmatic API (moves, legal move queries, FEN import/export, game status) that can run headless in CLI tools and automated test runners without a browser or graphics context.
- Rationale: Strict separation of concerns allows independent testing of complex board rules, reuse of the engine across local pass-and-play, AI opponents, or online play, and UI changes without risking rule regressions.

### III. Test-First Rule & Engine Verification (NON-NEGOTIABLE)
- Every rule, piece movement constraint, edge case (e.g., blocking the Horse's leg or Elephant's eye, Cannon screen capture, flying general, perpetual check/chase rules where applicable), and state transition MUST be covered by automated unit tests before or alongside implementation.
- Bug fixes in rule resolution MUST begin with a failing reproduction test case (using FEN + move coordinates) before modifying engine code.
- Rationale: Board game logic has combinatorial edge cases that are slow and error-prone to verify manually through a UI.

### IV. Responsive & Intuitive Player Experience
- The user interface MUST provide clear visual distinction for pieces (traditional/simplified characters or clear iconography, plus Red vs. Black side differentiation), valid move indicators, last-move highlights, and immediate check/game-over notifications.
- Local player interactions (selecting a piece, highlighting legal moves, executing a move) MUST respond within 16ms (60 FPS target) with zero UI thread blocking; any AI search MUST run asynchronously or within bounded time slices so the UI remains responsive.
- Rationale: Smooth tactile feedback and clear board readability are essential for an enjoyable strategy game experience.

### V. Simplicity & Incremental Delivery
- Features MUST be delivered in vertical, playable increments starting from a rock-solid core (board state + legal moves + local two-player loop) before layering AI difficulty levels, animations, sound effects, or networking.
- Avoid speculative abstractions, over-engineered frameworks, or premature optimization until profiled or required by an active specification (YAGNI).
- Rationale: Keeping the architecture lean ensures the game reaches a playable, verifiable state quickly and remains maintainable.

## Technical & Domain Standards

- **Board & Move Notation**: Board states MUST support serialization to and from standard Xiangqi FEN format, and moves MUST be representable in standard coordinate notation (e.g., `h2e2` or algebraic ICCS coordinates) for reproducibility and debugging.
- **State Immutability / Undo Safety**: Game history MUST support clean move undo/redo and game replay without corrupting board state.
- **Zero-Crash Guarantee**: Invalid inputs or illegal move attempts from any caller (UI or external) MUST be rejected gracefully with explicit validation results, never causing unhandled exceptions or corrupted board state.

## Development Workflow & Quality Gates

- **Specification-First**: New gameplay features, UI screens, or AI modes MUST be defined via feature specifications and implementation plans prior to coding.
- **Automated Verification Gate**: All unit and integration tests for the rule engine and state management MUST pass with zero errors before any task or pull request is marked complete.
- **Playability Smoke Check**: UI-affecting changes MUST verify that a complete game lifecycle (start game, make legal moves, reject illegal moves, detect check/checkmate, reset/restart) functions end-to-end.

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

**Version**: 1.0.0 | **Ratified**: 2026-11-05 | **Last Amended**: 2026-11-05
