import { Container, Graphics, Text } from "pixi.js";
import type { Application } from "pixi.js";
import type { Archetype, Piece } from "../engine/types";
import { glyph } from "./hud";

export interface FightPlay {
  archetype: Archetype;
  from: { x: number; y: number };
  to: { x: number; y: number };
  tray: { x: number; y: number };
  defeated: Piece;
  skip: boolean;
  signal: AbortSignal;
}

/** Plays a fight anchored on the capture squares. Resolves when it finishes or when signal aborts. Skip ends in under 0.2s. */
export function playFight(app: Application, play: FightPlay): Promise<void> {
  const layer = new Container();
  app.stage.addChild(layer);
  const fx = new Graphics();
  const chip = new Text({
    text: glyph(play.defeated.color, play.defeated.type),
    style: { fill: play.defeated.color === "red" ? "#9d1c1c" : "#111", fontSize: 28, fontWeight: "700" },
  });
  chip.anchor.set(0.5);
  chip.position.set(play.to.x, play.to.y);
  layer.addChild(fx, chip);

  const finish = () => {
    layer.destroy();
  };

  if (play.skip || play.signal.aborted) {
    return new Promise((resolve) => {
      chip.position.set(play.tray.x, play.tray.y);
      setTimeout(() => {
        finish();
        resolve();
      }, 120);
    });
  }

  const duration = 1.2;
  let t = 0;
  return new Promise((resolve) => {
    const tick = () => {
      if (play.signal.aborted) {
        app.ticker.remove(tick);
        finish();
        resolve();
        return;
      }
      t += app.ticker.deltaMS / 1000;
      const p = Math.min(1, t / duration);
      fx.clear();
      const midX = play.from.x + (play.to.x - play.from.x) * p;
      const midY = play.from.y + (play.to.y - play.from.y) * p;
      if (play.archetype === "artillery") {
        const arcY = midY - Math.sin(p * Math.PI) * 70;
        fx.circle(midX, arcY, 8).fill(0xfff1a8);
        fx.circle(play.to.x, play.to.y, 12 + p * 28).stroke({ width: 4, color: 0xff8844, alpha: 1 - p });
      } else if (play.archetype === "royal") {
        fx.circle(play.to.x, play.to.y, 16 + p * 48).stroke({ width: 5, color: 0xf0d060, alpha: 1 - p });
      } else if (play.archetype === "giant-slayer") {
        fx.circle(play.to.x, play.to.y, 20 + p * 36).fill({ color: 0xffffff, alpha: p < 0.25 ? 0.55 : 0.15 * (1 - p) });
      } else {
        fx.moveTo(play.from.x, play.from.y).lineTo(midX, midY).stroke({ width: 6, color: 0xffe0b0 });
        fx.circle(play.to.x, play.to.y, 6 + p * 14).fill({ color: 0xfff6d0, alpha: 1 - p });
      }
      chip.position.set(
        play.to.x + (play.tray.x - play.to.x) * p,
        play.to.y + (play.tray.y - play.to.y) * p,
      );
      chip.alpha = 1 - p * 0.3;
      if (p >= 1) {
        app.ticker.remove(tick);
        finish();
        resolve();
      }
    };
    app.ticker.add(tick);
  });
}
