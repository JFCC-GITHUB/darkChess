import { describe, expect, it } from "vitest";
import { canMeleeCapture } from "../../src/engine/rules";
import { RANK, PIECE_TYPES, type PieceType } from "../../src/engine/types";

const EXPECTED: Record<PieceType, number[]> = {
  general: [7, 6, 5, 4, 3, 2],
  advisor: [6, 5, 4, 3, 2, 1],
  elephant: [5, 4, 3, 2, 1],
  chariot: [4, 3, 2, 1],
  horse: [3, 2, 1],
  cannon: [],
  soldier: [1, 7],
};

describe("melee rank table", () => {
  it("matches data-model.md capture ranks, including soldier-general and general-not-soldier", () => {
    for (const attacker of PIECE_TYPES) {
      for (const defender of PIECE_TYPES) {
        const legal = EXPECTED[attacker].includes(RANK[defender]);
        expect(canMeleeCapture(attacker, defender), `${attacker} vs ${defender}`).toBe(legal);
      }
    }
  });
});
