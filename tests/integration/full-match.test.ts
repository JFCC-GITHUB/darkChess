import { describe, expect, it } from "vitest";
import { applyMove, legalMoves, newMatch, result } from "../../src/engine/match";

describe("scripted match", () => {
  it("plays seeded plies without throwing and stays in a known result", () => {
    let state = newMatch({ seed: 99, mode: "pvp" });
    for (let i = 0; i < 40; i++) {
      if (state.status !== "inProgress") break;
      const move = legalMoves(state)[0];
      if (!move) break;
      const applied = applyMove(state, move);
      expect(applied.ok).toBe(true);
      if (!applied.ok) return;
      state = applied.state;
    }
    const end = result(state);
    expect(["in-progress", "win", "draw"]).toContain(end.kind);
  });
});
