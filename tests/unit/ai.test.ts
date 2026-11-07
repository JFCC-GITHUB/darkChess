import { describe, expect, it } from "vitest";
import { chooseAiMove } from "../../src/engine/ai";
import { applyMove, legalMoves, newMatch } from "../../src/engine/match";

describe("chooseAiMove", () => {
  it("returns a legal deterministic move inside the budget", () => {
    let state = newMatch({ seed: 11, mode: "pvc", aiDifficulty: "standard" });
    const flip = legalMoves(state)[0]!;
    const opened = applyMove(state, flip);
    expect(opened.ok).toBe(true);
    if (!opened.ok) return;
    state = opened.state;
    const start = Date.now();
    const move = chooseAiMove(state, 500);
    expect(Date.now() - start).toBeLessThan(500);
    const keys = legalMoves(state).map((m) => JSON.stringify(m));
    expect(keys).toContain(JSON.stringify(move));
    expect(JSON.stringify(chooseAiMove(state, 500))).toBe(JSON.stringify(move));
  });

  it("still returns a move for casual and challenging", () => {
    for (const aiDifficulty of ["casual", "challenging"] as const) {
      let state = newMatch({ seed: 4, mode: "pvc", aiDifficulty });
      const opened = applyMove(state, legalMoves(state)[0]!);
      if (!opened.ok) throw new Error("flip failed");
      const move = chooseAiMove(opened.state, 200);
      expect(legalMoves(opened.state).map((m) => JSON.stringify(m))).toContain(JSON.stringify(move));
    }
  });
});
