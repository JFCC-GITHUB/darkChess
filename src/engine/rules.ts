import { RANK, type PieceType, colOf, rowOf } from "./types";

/** Melee capture table from data-model.md. Cannon never captures adjacently. */
export function canMeleeCapture(attacker: PieceType, defender: PieceType): boolean {
  if (attacker === "cannon") return false;
  const defenderRank = RANK[defender];
  if (attacker === "soldier") return defenderRank === 1 || defenderRank === 7;
  if (attacker === "general") return defenderRank !== 1;
  return defenderRank <= RANK[attacker];
}

export function isAdjacent(a: number, b: number): boolean {
  const dr = Math.abs(rowOf(a) - rowOf(b));
  const dc = Math.abs(colOf(a) - colOf(b));
  return (dr === 1 && dc === 0) || (dr === 0 && dc === 1);
}

/** Squares strictly between a and b on a shared row or column, or null if not aligned. */
export function between(a: number, b: number): number[] | null {
  const ra = rowOf(a);
  const rb = rowOf(b);
  const ca = colOf(a);
  const cb = colOf(b);
  if (ra !== rb && ca !== cb) return null;
  if (a === b) return null;
  const squares: number[] = [];
  if (ra === rb) {
    const step = ca < cb ? 1 : -1;
    for (let c = ca + step; c !== cb; c += step) squares.push(ra * 4 + c);
  } else {
    const step = ra < rb ? 1 : -1;
    for (let r = ra + step; r !== rb; r += step) squares.push(r * 4 + ca);
  }
  return squares;
}
