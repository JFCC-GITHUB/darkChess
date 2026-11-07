import { describe, expect, it } from "vitest";
import { decode } from "../../src/engine/board";
import { applyMove, legalMoves, newMatch, result, undo } from "../../src/engine/match";
import type { MatchState } from "../../src/engine/types";

function place(body: string, turn: "R" | "B" | "-" = "R"): MatchState {
  const chars = body.replace(/\s+/g, "");
  if (chars.length !== 32) throw new Error(`need 32 squares, got ${chars.length}`);
  let mask = "";
  for (const ch of chars) mask += ch === "*" ? "0" : "0";
  // Hidden pieces are written in parentheses via lowercase marker prefix 'h' — use 'x' prefix? 
  // Convention in tests: letters are face-up. A digit is not used.
  // Face-down pieces use the same letter wrapped by setting mask via '!' suffix in a parallel string.
  return decode(`${chars} ${mask} ${turn}`);
}

function hidden(chars: string, hiddenIdx: number[], turn: "R" | "B" | "-" = "-"): MatchState {
  const flat = chars.replace(/\s+/g, "");
  const mask = Array.from({ length: 32 }, (_, i) => (hiddenIdx.includes(i) ? "1" : "0")).join("");
  return decode(`${flat} ${mask} ${turn}`);
}

describe("match", () => {
  it("assigns colors on the first flip and passes the turn", () => {
    const state = newMatch({ seed: 1, mode: "pvp" });
    const move = legalMoves(state).find((m) => m.kind === "flip")!;
    const applied = applyMove(state, move);
    expect(applied.ok).toBe(true);
    if (!applied.ok || move.kind !== "flip") return;
    const piece = applied.state.board[move.square]!;
    expect(piece.faceUp).toBe(true);
    expect(applied.state.firstPlayerColor).toBe(piece.color);
    expect(applied.state.turn).toBe(piece.color === "red" ? "black" : "red");
  });

  it("slides any face-up piece including a cannon onto an adjacent empty square", () => {
    const state = place("C*******************************");
    const applied = applyMove(state, { kind: "slide", from: 0, to: 1 });
    expect(applied.ok).toBe(true);
    if (!applied.ok) return;
    expect(applied.state.board[1]?.type).toBe("cannon");
    expect(applied.state.board[0]).toBeNull();
  });

  it("lets an equal-rank attacker survive on the defender square", () => {
    const state = place("Hh******************************");
    const applied = applyMove(state, { kind: "capture", from: 0, to: 1 });
    expect(applied.ok).toBe(true);
    if (!applied.ok) return;
    expect(applied.state.board[1]?.color).toBe("red");
    expect(applied.record.archetype).toBe("melee");
  });

  it("lets a soldier capture a general and forbids the reverse", () => {
    const slayer = place("Sk******************************");
    const ok = applyMove(slayer, { kind: "capture", from: 0, to: 1 });
    expect(ok.ok).toBe(true);
    if (ok.ok) expect(ok.record.archetype).toBe("giant-slayer");
    const royal = place("Ks******************************");
    const bad = applyMove(royal, { kind: "capture", from: 0, to: 1 });
    expect(bad.ok).toBe(false);
    if (!bad.ok) expect(bad.reason).toBe("illegal-capture");
    expect(royal.board[0]?.type).toBe("general");
  });

  it("captures with a cannon over exactly one screen and rejects an adjacent cannon capture", () => {
    const state = place("C*k*****************************", "R");
    const applied = applyMove(state, { kind: "cannon", from: 0, to: 2, screen: 1 });
    expect(applied.ok).toBe(false);
    const screened = place("Cak*****************************", "R");
    const good = applyMove(screened, { kind: "cannon", from: 0, to: 2, screen: 1 });
    expect(good.ok).toBe(true);
    if (good.ok) expect(good.record.archetype).toBe("artillery");
    const hiddenScreen = hidden("Cak*****************************", [1], "R");
    const overHidden = applyMove(hiddenScreen, { kind: "cannon", from: 0, to: 2, screen: 1 });
    expect(overHidden.ok).toBe(true);
    const adjacent = applyMove(place("Ck******************************"), {
      kind: "cannon",
      from: 0,
      to: 1,
      screen: 0,
    });
    expect(adjacent.ok).toBe(false);
    if (!adjacent.ok) expect(adjacent.reason).toBe("cannon-needs-one-screen");
  });

  it("returns ok:false and does not change state for illegal input", () => {
    const state = place("K*******************************");
    const before = JSON.stringify(state.board);
    const diagonal = applyMove(state, { kind: "slide", from: 0, to: 5 });
    expect(diagonal.ok).toBe(false);
    expect(JSON.stringify(state.board)).toBe(before);
    const empty = applyMove(state, { kind: "flip", square: 3 });
    expect(empty.ok).toBe(false);
    if (!empty.ok) expect(empty.reason).toBe("empty-square");
  });

  it("undo restores the previous ply and returns null on an empty history", () => {
    const state = newMatch({ seed: 2, mode: "pvp" });
    expect(undo(state)).toBeNull();
    const flip = legalMoves(state)[0]!;
    const next = applyMove(state, flip);
    expect(next.ok).toBe(true);
    if (!next.ok) return;
    const back = undo(next.state);
    expect(back?.turn).toBeNull();
    expect(back?.history).toHaveLength(0);
  });
});

describe("end conditions", () => {
  it("wins when all 16 of one color are gone", () => {
    const state = place("Ss******************************");
    const applied = applyMove(state, { kind: "capture", from: 0, to: 1 });
    expect(applied.ok).toBe(true);
    if (!applied.ok) return;
    expect(result(applied.state)).toEqual({ kind: "win", winner: "red" });
  });

  it("wins for the opponent when the side to move has no legal move", () => {
    // Red soldier boxed by a black horse, a black horse, and its own general. Black general steps aside.
    const boxed = place("Shhhhk" + "*".repeat(26), "B");
    const slid = applyMove(boxed, { kind: "slide", from: 5, to: 6 });
    expect(slid.ok).toBe(true);
    if (!slid.ok) return;
    expect(result(slid.state)).toEqual({ kind: "win", winner: "black" });
  });

  it("draws when quietPlies reaches 100", () => {
    let state = place("K******************************k", "R");
    for (let i = 0; i < 100; i++) {
      const from = i % 2 === 0 ? 0 : 31;
      const to = i % 2 === 0 ? 1 : 30;
      const backFrom = i % 2 === 0 ? 1 : 30;
      const applied = applyMove(state, { kind: "slide", from: state.board[from] ? from : backFrom, to: state.board[from] ? to : from });
      expect(applied.ok).toBe(true);
      if (!applied.ok) return;
      state = applied.state;
    }
    expect(result(state)).toEqual({ kind: "draw", reason: "quiet-ply-limit" });
  });
});
