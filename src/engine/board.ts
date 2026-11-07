import {
  LETTER,
  PER_SIDE,
  PIECE_TYPES,
  SQUARES,
  type Board,
  type Color,
  type MatchState,
  type Piece,
  type PieceType,
} from "./types";

const LETTER_TO_TYPE: Record<string, PieceType> = {
  K: "general",
  A: "advisor",
  E: "elephant",
  R: "chariot",
  H: "horse",
  C: "cannon",
  S: "soldier",
};

function mulberry32(seed: number): () => number {
  let a = seed >>> 0;
  return () => {
    a = (a + 0x6d2b79f5) | 0;
    let t = Math.imul(a ^ (a >>> 15), 1 | a);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

export function standardPieces(seed: number): Piece[] {
  const pieces: Piece[] = [];
  for (const color of ["red", "black"] as const) {
    const prefix = color === "red" ? "R" : "B";
    for (const type of PIECE_TYPES) {
      const n = PER_SIDE[type];
      for (let i = 0; i < n; i++) {
        const suffix = n === 1 ? "" : String(i + 1);
        pieces.push({
          id: `${prefix}-${LETTER[type]}${suffix}`,
          color,
          type,
          faceUp: false,
          captured: false,
        });
      }
    }
  }
  const rand = mulberry32(seed);
  for (let i = pieces.length - 1; i > 0; i--) {
    const j = Math.floor(rand() * (i + 1));
    const tmp = pieces[i]!;
    pieces[i] = pieces[j]!;
    pieces[j] = tmp;
  }
  return pieces;
}

export function emptyBoard(): Board {
  return Array.from({ length: SQUARES }, () => null);
}

/** `<pieces> <hidden-mask> <turn>` — uppercase Red, lowercase Black, `*` empty, mask `1` hidden. */
export function encode(state: MatchState): string {
  let pieces = "";
  let mask = "";
  for (let i = 0; i < SQUARES; i++) {
    const piece = state.board[i];
    if (!piece) {
      pieces += "*";
      mask += "0";
      continue;
    }
    const letter = LETTER[piece.type];
    pieces += piece.color === "red" ? letter : letter.toLowerCase();
    mask += piece.faceUp ? "0" : "1";
  }
  const turn = state.turn === null ? "-" : state.turn === "red" ? "R" : "B";
  return `${pieces} ${mask} ${turn}`;
}

export function decode(notation: string): MatchState {
  const parts = notation.trim().split(/\s+/);
  if (parts.length !== 3) throw new Error("malformed notation");
  const [pieces, mask, turnTok] = parts as [string, string, string];
  if (pieces.length !== SQUARES || mask.length !== SQUARES) throw new Error("malformed notation");
  if (!/^[-RB]$/.test(turnTok)) throw new Error("malformed notation");
  const counts: Record<string, number> = {};
  const board = emptyBoard();
  for (let i = 0; i < SQUARES; i++) {
    const ch = pieces[i]!;
    const hidden = mask[i]!;
    if (hidden !== "0" && hidden !== "1") throw new Error("malformed notation");
    if (ch === "*") {
      if (hidden !== "0") throw new Error("malformed notation");
      continue;
    }
    const type = LETTER_TO_TYPE[ch.toUpperCase()];
    if (!type) throw new Error("malformed notation");
    const color: Color = ch === ch.toUpperCase() ? "red" : "black";
    const key = `${color}:${type}`;
    counts[key] = (counts[key] ?? 0) + 1;
    const n = counts[key]!;
    const prefix = color === "red" ? "R" : "B";
    const suffix = PER_SIDE[type] === 1 ? "" : String(n);
    board[i] = {
      id: `${prefix}-${LETTER[type]}${suffix}`,
      color,
      type,
      faceUp: hidden === "0",
      captured: false,
    };
  }
  const turn = turnTok === "-" ? null : turnTok === "R" ? "red" : "black";
  return {
    board,
    turn,
    firstPlayerColor: null,
    mode: "pvp",
    aiDifficulty: null,
    aiColor: null,
    history: [],
    quietPlies: 0,
    status: "inProgress",
    winner: null,
    rngSeed: 0,
  };
}
