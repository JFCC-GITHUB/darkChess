import { decode, emptyBoard, encode, standardPieces } from "./board";
import { between, canMeleeCapture, isAdjacent } from "./rules";
import {
  opposite,
  type Archetype,
  type Color,
  type Difficulty,
  type MatchState,
  type Move,
  type MoveRecord,
  type MoveResult,
  type Piece,
  type RejectionReason,
} from "./types";

export interface NewMatchOptions {
  seed: number;
  mode: "pvp" | "pvc";
  aiDifficulty?: Difficulty;
}

export function newMatch(options: NewMatchOptions): MatchState {
  if (options.mode === "pvc" && !options.aiDifficulty) {
    throw new Error("aiDifficulty is required when mode is pvc");
  }
  const pieces = standardPieces(options.seed);
  const board = emptyBoard();
  pieces.forEach((piece, i) => {
    board[i] = piece;
  });
  return {
    board,
    turn: null,
    firstPlayerColor: null,
    mode: options.mode,
    aiDifficulty: options.mode === "pvc" ? options.aiDifficulty! : null,
    aiColor: null,
    history: [],
    quietPlies: 0,
    status: "inProgress",
    winner: null,
    rngSeed: options.seed,
  };
}

function clone(state: MatchState): MatchState {
  return structuredClone(state);
}

function pieceAt(state: MatchState, square: number): Piece | null {
  if (square < 0 || square > 31) return null;
  return state.board[square] ?? null;
}

function archetypeFor(attacker: Piece, defender: Piece, cannon: boolean): Archetype {
  if (cannon) return "artillery";
  if (attacker.type === "soldier" && defender.type === "general") return "giant-slayer";
  if (attacker.type === "general") return "royal";
  return "melee";
}

function reject(reason: RejectionReason): MoveResult {
  return { ok: false, reason };
}

function validate(state: MatchState, move: Move): RejectionReason | null {
  if (state.status !== "inProgress") return "game-over";
  if (move.kind === "flip") {
    const target = pieceAt(state, move.square);
    if (!target) return "empty-square";
    if (target.faceUp) return "already-face-up";
    return null;
  }
  const attacker = pieceAt(state, move.from);
  if (!attacker) return "empty-square";
  if (!attacker.faceUp || (state.turn !== null && attacker.color !== state.turn)) {
    return "not-your-piece";
  }
  if (state.turn === null) return "not-your-piece";
  const target = pieceAt(state, move.to);
  if (move.kind === "slide") {
    if (!isAdjacent(move.from, move.to)) return "not-adjacent";
    if (target) return "destination-occupied";
    return null;
  }
  if (move.kind === "capture") {
    if (!isAdjacent(move.from, move.to)) return "not-adjacent";
    if (!target) return "no-target";
    if (!target.faceUp || target.color === attacker.color) return "illegal-capture";
    if (!canMeleeCapture(attacker.type, target.type)) return "illegal-capture";
    return null;
  }
  if (isAdjacent(move.from, move.to)) return "cannon-needs-one-screen";
  if (attacker.type !== "cannon") return "illegal-capture";
  const span = between(move.from, move.to);
  if (!span) return "no-target";
  const screens = span.filter((sq) => state.board[sq]);
  if (screens.length !== 1 || screens[0] !== move.screen) return "cannon-needs-one-screen";
  if (!target || !target.faceUp || target.color === attacker.color) return "no-target";
  return null;
}

function finish(state: MatchState): void {
  const captured = new Map<"red" | "black", number>([
    ["red", 0],
    ["black", 0],
  ]);
  for (const piece of state.board) {
    if (piece?.captured) captured.set(piece.color, (captured.get(piece.color) ?? 0) + 1);
  }
  // Captured pieces are removed from the board; count missing inventory instead.
  const onBoard = { red: 0, black: 0 };
  for (const piece of state.board) {
    if (piece && !piece.captured) onBoard[piece.color] += 1;
  }
  if (onBoard.red === 0) {
    state.status = "won";
    state.winner = "black";
    return;
  }
  if (onBoard.black === 0) {
    state.status = "won";
    state.winner = "red";
    return;
  }
  if (state.quietPlies >= 100) {
    state.status = "draw";
    state.winner = null;
    return;
  }
  if (state.turn !== null && generate(state).length === 0) {
    state.status = "won";
    state.winner = opposite(state.turn);
  }
}

function applyEffects(state: MatchState, move: Move): MoveRecord {
  const before = encode(state);
  let captured: Piece | null = null;
  let archetype: Archetype | null = null;
  if (move.kind === "flip") {
    const piece = state.board[move.square]!;
    piece.faceUp = true;
    if (state.turn === null) {
      state.firstPlayerColor = piece.color;
      state.turn = piece.color;
      if (state.mode === "pvc") state.aiColor = opposite(piece.color);
    }
    state.quietPlies = 0;
  } else {
    const attacker = state.board[move.from]!;
    if (move.kind === "slide") {
      state.board[move.to] = attacker;
      state.board[move.from] = null;
      state.quietPlies += 1;
    } else {
      const defender = state.board[move.to]!;
      defender.captured = true;
      captured = defender;
      archetype = archetypeFor(attacker, defender, move.kind === "cannon");
      state.board[move.to] = attacker;
      state.board[move.from] = null;
      state.quietPlies = 0;
    }
  }
  if (state.turn !== null) state.turn = opposite(state.turn);
  const record: MoveRecord = { move, captured, archetype, before };
  state.history.push(record);
  finish(state);
  return record;
}

export function applyMove(state: MatchState, move: Move): MoveResult {
  const reason = validate(state, move);
  if (reason) return reject(reason);
  const next = clone(state);
  const record = applyEffects(next, move);
  return { ok: true, state: next, record };
}

function generate(state: MatchState): Move[] {
  if (state.status !== "inProgress") return [];
  const moves: Move[] = [];
  for (let i = 0; i < 32; i++) {
    const piece = state.board[i];
    if (piece && !piece.faceUp) moves.push({ kind: "flip", square: i });
  }
  if (state.turn === null) return moves;
  for (let from = 0; from < 32; from++) {
    const piece = state.board[from];
    if (!piece || !piece.faceUp || piece.color !== state.turn) continue;
    for (const to of neighbors(from)) {
      const target = state.board[to];
      if (!target) moves.push({ kind: "slide", from, to });
      else if (
        target.faceUp &&
        target.color !== piece.color &&
        canMeleeCapture(piece.type, target.type)
      ) {
        moves.push({ kind: "capture", from, to });
      }
    }
    if (piece.type === "cannon") {
      for (const to of rayTargets(state, from)) {
        const span = between(from, to)!;
        const screen = span.find((sq) => state.board[sq])!;
        moves.push({ kind: "cannon", from, to, screen });
      }
    }
  }
  return moves;
}

function neighbors(square: number): number[] {
  const out: number[] = [];
  const r = Math.floor(square / 4);
  const c = square % 4;
  if (r > 0) out.push(square - 4);
  if (r < 7) out.push(square + 4);
  if (c > 0) out.push(square - 1);
  if (c < 3) out.push(square + 1);
  return out;
}

function rayTargets(state: MatchState, from: number): number[] {
  const targets: number[] = [];
  const r = Math.floor(from / 4);
  const c = from % 4;
  const dirs: Array<[number, number]> = [
    [1, 0],
    [-1, 0],
    [0, 1],
    [0, -1],
  ];
  for (const [dr, dc] of dirs) {
    let rr = r + dr;
    let cc = c + dc;
    let seen = 0;
    while (rr >= 0 && rr < 8 && cc >= 0 && cc < 4) {
      const sq = rr * 4 + cc;
      const occ = state.board[sq];
      if (seen === 0) {
        if (occ) seen = 1;
      } else {
        if (occ) {
          if (occ.faceUp && occ.color !== state.turn) targets.push(sq);
          break;
        }
      }
      rr += dr;
      cc += dc;
    }
  }
  return targets;
}

export function legalMoves(state: MatchState): Move[] {
  return generate(state);
}

export function isLegal(state: MatchState, move: Move): boolean {
  return validate(state, move) === null;
}

export function sideToMove(state: MatchState): Color | null {
  return state.turn;
}

export function result(
  state: MatchState,
): { kind: "in-progress" } | { kind: "win"; winner: Color } | { kind: "draw"; reason: "quiet-ply-limit" } {
  if (state.status === "won" && state.winner) return { kind: "win", winner: state.winner };
  if (state.status === "draw") return { kind: "draw", reason: "quiet-ply-limit" };
  return { kind: "in-progress" };
}

export function undo(state: MatchState): MatchState | null {
  if (state.history.length === 0) return null;
  const record = state.history[state.history.length - 1]!;
  const restored = decode(record.before);
  restored.mode = state.mode;
  restored.aiDifficulty = state.aiDifficulty;
  restored.aiColor = state.history.length === 1 ? null : state.aiColor;
  restored.firstPlayerColor = state.history.length === 1 ? null : state.firstPlayerColor;
  restored.rngSeed = state.rngSeed;
  restored.history = state.history.slice(0, -1);
  restored.quietPlies = quietFrom(restored.history);
  restored.status = "inProgress";
  restored.winner = null;
  return restored;
}

function quietFrom(history: MoveRecord[]): number {
  let n = 0;
  for (const record of history) {
    if (record.move.kind === "slide") n += 1;
    else n = 0;
  }
  return n;
}

export function resign(state: MatchState, color: Color): MatchState {
  const next = clone(state);
  next.status = "won";
  next.winner = opposite(color);
  return next;
}

export { encode, decode };
