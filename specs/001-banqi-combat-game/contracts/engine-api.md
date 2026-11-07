# Engine API Contract

**Feature**: `specs/001-banqi-combat-game` | **Date**: 2026-11-05

The public surface of `src/engine/`. All functions are pure: they take state (or plain data) in and return data out, perform no I/O, and throw only on programmer errors (e.g., corrupted state), never on user input.

## Match lifecycle

```typescript
function newMatch(options: {
  seed: number;                              // required, makes shuffle reproducible
  mode: "pvp" | "pvc";
  aiDifficulty?: "casual" | "standard" | "challenging"; // required for pvc
}): MatchState;

function applyMove(state: MatchState, move: Move): MoveResult;
// MoveResult = { ok: true, state: MatchState, record: MoveRecord }
//            | { ok: false, reason: RejectionReason }

function undo(state: MatchState): MatchState | null;   // null when history empty

function resign(state: MatchState, color: Color): MatchState;
```

`RejectionReason`: `"game-over" | "empty-square" | "already-face-up" | "not-your-piece" | "not-adjacent" | "destination-occupied" | "illegal-capture" | "cannon-needs-one-screen" | "no-target"`.

## Queries

```typescript
function legalMoves(state: MatchState): Move[];          // empty when game over
function isLegal(state: MatchState, move: Move): boolean;
function sideToMove(state: MatchState): Color | null;    // null before first flip
function result(state: MatchState):
  | { kind: "in-progress" }
  | { kind: "win", winner: Color }
  | { kind: "draw", reason: "quiet-ply-limit" };
```

## Computer opponent

```typescript
function chooseAiMove(state: MatchState, budgetMs?: number): Move;
// Deterministic for a given state (fixed move ordering, seeded tie-breaks).
// Always returns a member of legalMoves(state). Must return well within
// budgetMs (default 500) even if search is cut short.
```

## Notation

```typescript
function encode(state: MatchState): string;   // see research.md Decision 3
function decode(notation: string): MatchState; // throws on malformed input
```

Round-trip invariant: `encode(decode(s)) === s` for every `s` produced by `encode`.

## Presentation-facing events

The presentation layer derives animation cues from `MoveRecord` — the engine emits no callbacks:

| Record effect | Presentation reaction |
|---------------|----------------------|
| piece flipped | flip animation on that square |
| piece slid | slide tween |
| piece captured (non-cannon) | fight archetype: GiantSlayer if soldier takes general, Royal if general captures, else Melee |
| cannon capture | Artillery archetype along the from→to line |
| status changed | game-over overlay after the animation resolves |

The presentation must apply the record's resulting state only after the animation completes or is skipped, and must ignore pointer input while an animation is in flight.
