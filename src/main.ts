import { chooseAiMove } from "./engine/ai";
import { applyMove, legalMoves, newMatch, resign, undo } from "./engine/match";
import type { Difficulty, MatchState, Move, Piece } from "./engine/types";
import { playFight } from "./presentation/animations";
import type { MoveResult } from "./engine/types";
import { createApp } from "./presentation/app";
import { BoardView } from "./presentation/board-view";
import { glyph, Hud } from "./presentation/hud";

async function boot(): Promise<void> {
const appRoot = document.querySelector("#app")!;
const boardHost = document.createElement("div");
boardHost.id = "board";
const hudHost = document.createElement("div");
hudHost.id = "hud";
appRoot.append(boardHost, hudHost);

let state: MatchState | null = null;
let selected: number | null = null;
let last: number[] = [];
let locked = false;
let fightAbort: AbortController | null = null;
const captured: Piece[] = [];

const pixi = await createApp(boardHost);
const board = new BoardView(pixi, (index) => {
  void onSquare(index);
});

function syncCaptured(next: MatchState): void {
  captured.length = 0;
  for (const record of next.history) {
    if (record.captured) captured.push(record.captured);
  }
}

async function animate(applied: Extract<MoveResult, { ok: true }>): Promise<void> {
  const record = applied.record;
  if (!record.archetype || !record.captured || record.move.kind === "flip") return;
  fightAbort = new AbortController();
  const trayY = record.captured.color === "red" ? 28 : 72;
  await playFight(pixi, {
    archetype: record.archetype,
    from: board.squareCenter(record.move.from),
    to: board.squareCenter(record.move.to),
    tray: { x: 36, y: trayY },
    defeated: record.captured,
    skip: hud.skip.current,
    signal: fightAbort.signal,
  });
  fightAbort = null;
}

function trays(): { red: string; black: string } {
  return {
    red: captured.filter((p) => p.color === "red").map((p) => glyph(p.color, p.type)).join(""),
    black: captured.filter((p) => p.color === "black").map((p) => glyph(p.color, p.type)).join(""),
  };
}

function paint(): void {
  if (!state) return;
  const moves = selected === null ? [] : legalMoves(state).filter((m) => m.kind !== "flip" && m.from === selected);
  board.draw(state, moves, selected, last);
  hud.render(state, trays());
}

async function commit(move: Move): Promise<void> {
  if (!state || locked) return;
  const applied = applyMove(state, move);
  if (!applied.ok) return;
  locked = true;
  await animate(applied);
  state = applied.state;
  syncCaptured(state);
  last = move.kind === "flip" ? [move.square] : [move.from, move.to];
  selected = null;
  locked = false;
  paint();
  if (state.mode === "pvc" && state.status === "inProgress" && state.turn && state.turn === state.aiColor) {
    await cpu();
  }
}

async function cpu(): Promise<void> {
  if (!state || state.turn !== state.aiColor || state.status !== "inProgress") return;
  locked = true;
  paint();
  const wait = 400 + Math.floor(Math.random() * 600);
  await new Promise((r) => setTimeout(r, wait));
  if (!state || state.status !== "inProgress") {
    locked = false;
    return;
  }
  const move = chooseAiMove(state, 500);
  const applied = applyMove(state, move);
  if (!applied.ok) {
    locked = false;
    return;
  }
  await animate(applied);
  state = applied.state;
  syncCaptured(state);
  last = move.kind === "flip" ? [move.square] : [move.from, move.to];
  locked = false;
  paint();
}

function onSquare(index: number): void {
  if (fightAbort) {
    fightAbort.abort();
    return;
  }
  if (!state || locked || state.status !== "inProgress") return;
  if (state.mode === "pvc" && state.aiColor !== null && state.turn === state.aiColor) return;
  const piece = state.board[index];
  if (piece && !piece.faceUp) {
    void commit({ kind: "flip", square: index });
    return;
  }
  if (selected === null) {
    if (piece && piece.faceUp && piece.color === state.turn) {
      selected = index;
      paint();
    }
    return;
  }
  const moves = legalMoves(state).filter((m) => m.kind !== "flip" && m.from === selected && m.to === index);
  if (moves[0]) void commit(moves[0]);
  else {
    selected = null;
    paint();
  }
}

function start(mode: "pvp" | "pvc", aiDifficulty?: Difficulty): void {
  captured.length = 0;
  selected = null;
  last = [];
  state = newMatch({ seed: Date.now() % 1_000_000, mode, aiDifficulty });
  paint();
}

const hud = new Hud(hudHost, {
  onPvp: () => start("pvp"),
  onPvc: (difficulty) => start("pvc", difficulty),
  onUndo: () => {
    if (!state || locked) return;
    const twice = state.mode === "pvc" && state.aiColor !== null && state.turn !== state.aiColor && state.history.length >= 2;
    let next = undo(state);
    if (!next) return;
    if (twice) next = undo(next) ?? next;
    state = next;
    syncCaptured(state);
    selected = null;
    paint();
  },
  onResign: () => {
    if (!state || !state.turn) return;
    const color = state.mode === "pvc" ? state.firstPlayerColor ?? state.turn : state.turn;
    state = resign(state, color);
    paint();
  },
  onNew: () => start(state?.mode ?? "pvp", state?.aiDifficulty ?? "standard"),
  onSkipToggle: () => fightAbort?.abort(),
});

paint();
}

void boot();
