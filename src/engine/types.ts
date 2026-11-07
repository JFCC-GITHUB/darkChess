export type PieceType =
  | "general"
  | "advisor"
  | "elephant"
  | "chariot"
  | "horse"
  | "cannon"
  | "soldier";

export type Color = "red" | "black";

export type Difficulty = "casual" | "standard" | "challenging";

export interface Piece {
  id: string;
  color: Color;
  type: PieceType;
  faceUp: boolean;
  captured: boolean;
}

/** 0–31, row-major, 8 rows × 4 columns. index = row * 4 + col. */
export type Square = number;

export type Board = (Piece | null)[];

export type Move =
  | { kind: "flip"; square: Square }
  | { kind: "slide"; from: Square; to: Square }
  | { kind: "capture"; from: Square; to: Square }
  | { kind: "cannon"; from: Square; to: Square; screen: Square };

export type Archetype = "melee" | "artillery" | "royal" | "giant-slayer";

export interface MoveRecord {
  move: Move;
  captured: Piece | null;
  archetype: Archetype | null;
  /** Notation of the position before this ply. Undo restores it. */
  before: string;
}

export type MatchStatus = "inProgress" | "won" | "draw";

export interface MatchState {
  board: Board;
  turn: Color | null;
  firstPlayerColor: Color | null;
  mode: "pvp" | "pvc";
  aiDifficulty: Difficulty | null;
  aiColor: Color | null;
  history: MoveRecord[];
  quietPlies: number;
  status: MatchStatus;
  winner: Color | null;
  rngSeed: number;
}

export type RejectionReason =
  | "game-over"
  | "empty-square"
  | "already-face-up"
  | "not-your-piece"
  | "not-adjacent"
  | "destination-occupied"
  | "illegal-capture"
  | "cannon-needs-one-screen"
  | "no-target";

export type MoveResult =
  | { ok: true; state: MatchState; record: MoveRecord }
  | { ok: false; reason: RejectionReason };

export const COLS = 4;
export const ROWS = 8;
export const SQUARES = 32;

export const RANK: Record<PieceType, number> = {
  general: 7,
  advisor: 6,
  elephant: 5,
  chariot: 4,
  horse: 3,
  cannon: 2,
  soldier: 1,
};

export const LETTER: Record<PieceType, string> = {
  general: "K",
  advisor: "A",
  elephant: "E",
  chariot: "R",
  horse: "H",
  cannon: "C",
  soldier: "S",
};

export const PER_SIDE: Record<PieceType, number> = {
  general: 1,
  advisor: 2,
  elephant: 2,
  chariot: 2,
  horse: 2,
  cannon: 2,
  soldier: 5,
};

export const PIECE_TYPES = Object.keys(PER_SIDE) as PieceType[];

export function opposite(color: Color): Color {
  return color === "red" ? "black" : "red";
}

export function rowOf(square: Square): number {
  return Math.floor(square / COLS);
}

export function colOf(square: Square): number {
  return square % COLS;
}
