import { legalMoves, applyMove } from "./match";
import { RANK, type MatchState, type Move, type PieceType } from "./types";

const MATERIAL: Record<PieceType, number> = {
  general: 30,
  advisor: 10,
  elephant: 8,
  chariot: 12,
  horse: 6,
  cannon: 14,
  soldier: 4,
};

function moveKey(move: Move): string {
  if (move.kind === "flip") return `f${move.square.toString().padStart(2, "0")}`;
  if (move.kind === "slide") return `s${move.from}-${move.to}`;
  if (move.kind === "capture") return `c${move.from}-${move.to}`;
  return `n${move.from}-${move.to}-${move.screen}`;
}

function ordered(state: MatchState): Move[] {
  return legalMoves(state).slice().sort((a, b) => (moveKey(a) < moveKey(b) ? -1 : 1));
}

function evaluate(state: MatchState, perspective: "red" | "black"): number {
  if (state.status === "won") {
    if (state.winner === perspective) return 10_000;
    return -10_000;
  }
  if (state.status === "draw") return 0;
  let score = 0;
  for (const piece of state.board) {
    if (!piece) continue;
    let value = piece.faceUp ? MATERIAL[piece.type] : 2;
    if (piece.faceUp) value += RANK[piece.type] / 10;
    score += piece.color === perspective ? value : -value;
  }
  return score;
}

function depthFor(state: MatchState): number {
  switch (state.aiDifficulty) {
    case "casual":
      return 1;
    case "challenging":
      return 3;
    default:
      return 2;
  }
}

function search(
  state: MatchState,
  depth: number,
  alpha: number,
  beta: number,
  deadline: number,
): number {
  if (state.status !== "inProgress" || depth === 0 || Date.now() > deadline) {
    const side = state.turn ?? state.firstPlayerColor ?? "red";
    return evaluate(state, side);
  }
  const moves = ordered(state);
  if (moves.length === 0) return evaluate(state, state.turn ?? "red");
  let best = -Infinity;
  for (const move of moves) {
    const applied = applyMove(state, move);
    if (!applied.ok) continue;
    const score = -search(applied.state, depth - 1, -beta, -alpha, deadline);
    if (score > best) best = score;
    if (score > alpha) alpha = score;
    if (alpha >= beta) break;
  }
  return best;
}

/** Deterministic for a given state. Always a member of legalMoves. Honors budgetMs (default 500). */
export function chooseAiMove(state: MatchState, budgetMs = 500): Move {
  const moves = ordered(state);
  if (moves.length === 0) throw new Error("no legal moves");
  const deadline = Date.now() + Math.max(1, budgetMs);
  const depth = depthFor(state);
  let best = moves[0]!;
  let bestScore = -Infinity;
  for (const move of moves) {
    if (Date.now() > deadline) break;
    const applied = applyMove(state, move);
    if (!applied.ok) continue;
    const score = -search(applied.state, depth - 1, -Infinity, Infinity, deadline);
    if (score > bestScore) {
      bestScore = score;
      best = move;
    }
  }
  return best;
}
