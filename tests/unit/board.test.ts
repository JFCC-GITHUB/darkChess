import { describe, expect, it } from "vitest";
import { decode, encode } from "../../src/engine/board";
import { newMatch } from "../../src/engine/match";
import { PER_SIDE, PIECE_TYPES } from "../../src/engine/types";

describe("board", () => {
  it("deals the standard 32-piece inventory from a seed", () => {
    const state = newMatch({ seed: 7, mode: "pvp" });
    expect(state.board).toHaveLength(32);
    const counts: Record<string, number> = {};
    for (const piece of state.board) {
      expect(piece).not.toBeNull();
      expect(piece!.faceUp).toBe(false);
      counts[`${piece!.color}:${piece!.type}`] = (counts[`${piece!.color}:${piece!.type}`] ?? 0) + 1;
    }
    for (const color of ["red", "black"]) {
      for (const type of PIECE_TYPES) {
        expect(counts[`${color}:${type}`]).toBe(PER_SIDE[type]);
      }
    }
    const again = newMatch({ seed: 7, mode: "pvp" });
    expect(again.board.map((p) => p!.id)).toEqual(state.board.map((p) => p!.id));
  });

  it("round-trips notation `<pieces> <hidden-mask> <turn>`", () => {
    const state = newMatch({ seed: 3, mode: "pvp" });
    const text = encode(state);
    expect(text.split(" ")).toHaveLength(3);
    expect(text.endsWith(" -")).toBe(true);
    expect(encode(decode(text))).toBe(text);
    const flipped = decode(text);
    flipped.board[0]!.faceUp = true;
    flipped.turn = "red";
    expect(encode(decode(encode(flipped)))).toBe(encode(flipped));
  });

  it("rejects malformed notation", () => {
    expect(() => decode("nope")).toThrow(/malformed/);
  });
});
