# Quickstart: Validating the Banqi Game

**Feature**: `specs/001-banqi-combat-game` | **Date**: 2026-11-05

Validation guide for the implementation phase. No implementation code here — see `tasks.md` (from `/speckit.tasks`) for build steps.

## Prerequisites

- Node.js 22+ and npm
- A current Chrome, Firefox, Safari, or Edge

## Setup

```bash
npm install
npm test          # headless engine suite (Vitest) — must pass with 0 failures
npm run dev       # Vite dev server, open the printed URL
```

From the repo root, `./play` or `npm run play` is the standalone command. Typing `play` alone fails because the current directory is not on `PATH`. It runs `npm install` when `node_modules/` is missing, then starts the Vite dev server and prints the URL to open. `npm start` and `npm run dev` only start the server. Keep using `npm test` for the headless suite.

## Scenario 1 — Engine correctness (headless)

Run `npm test`. Expected:

- Every rank-capture pairing in the table from `data-model.md` is asserted (legal and illegal directions), including soldier-captures-general and general-cannot-capture-soldier.
- Cannon capture requires exactly one screen; adjacent cannon captures are rejected.
- A scripted match reaches `win` when all 16 of one color are captured, and `win` for the opponent when a side has no legal moves.
- The quiet-ply counter reaches a draw at 100 plies without a flip or capture.
- `encode(decode(s)) === s` for generated states, and `applyMove` on illegal input returns `{ ok: false }` without changing state.

## Scenario 2 — User vs. User (browser)

1. Open the dev server, choose "Player vs. Player", start a match.
2. Click a face-down piece: it flips, your color is assigned, the turn indicator switches.
3. Select a face-up piece of yours: legal destinations highlight; capture targets look distinct from empty squares.
4. Click an illegal target (diagonal, enemy piece, general onto soldier): nothing changes, turn does not pass.
5. Make a capture: a fight animation plays (~1 s), the captured piece appears in the opponent's tray, then the turn passes.
6. Toggle "Skip animations", capture again: resolution is immediate (<0.2 s perceived).
7. Use Undo: the last ply reverts exactly.
8. Play to a finish: victory or draw overlay appears with a new-game option.

## Scenario 3 — User vs. Computer (browser)

1. Start "Player vs. Computer" at each difficulty (Casual, Standard, Challenging).
2. Take a turn: the computer responds on its own within 1.5 s, its move is visually highlighted, and captures trigger the same fight animations.
3. Undo: both the computer's reply and your move revert.
4. Confirm the board never accepts input while the computer is thinking or an animation plays.

## Expected outcomes

All three scenarios pass with no console errors, no illegal move ever applied, and steady 60 FPS interaction (check the browser performance panel if animation stutters).
