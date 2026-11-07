import { Container, Graphics, Rectangle, Text } from "pixi.js";
import type { Application } from "pixi.js";
import type { MatchState, Move, PieceType } from "../engine/types";

const RED: Record<PieceType, string> = {
  general: "帥", advisor: "仕", elephant: "相", chariot: "俥", horse: "傌", cannon: "炮", soldier: "兵",
};
const BLACK: Record<PieceType, string> = {
  general: "將", advisor: "士", elephant: "象", chariot: "車", horse: "馬", cannon: "包", soldier: "卒",
};

export class BoardView {
  readonly root = new Container();
  private cells: Graphics[] = [];
  private labels: Text[] = [];
  private size = 64;

  constructor(private app: Application, private onSquare: (index: number) => void) {
    app.stage.addChild(this.root);
    for (let i = 0; i < 32; i++) {
      const cell = new Graphics();
      cell.eventMode = "static";
      cell.cursor = "pointer";
      cell.on("pointertap", () => this.onSquare(i));
      const label = new Text({ text: "", style: { fill: "#fff", fontSize: 28, fontWeight: "700" } });
      label.anchor.set(0.5);
      label.eventMode = "none";
      this.cells.push(cell);
      this.labels.push(label);
      this.root.addChild(cell, label);
    }
    app.renderer.on("resize", () => this.layout());
    this.layout();
  }

  squareCenter(index: number): { x: number; y: number } {
    const cell = this.cells[index];
    if (!cell) return { x: 0, y: 0 };
    return { x: cell.x + this.size / 2, y: cell.y + this.size / 2 };
  }

  layout(): void {
    const w = this.app.renderer.width;
    const h = this.app.renderer.height;
    this.size = Math.floor(Math.min(w / 4, h / 8));
    const ox = Math.floor((w - this.size * 4) / 2);
    const oy = Math.floor((h - this.size * 8) / 2);
    this.cells.forEach((cell, i) => {
      const c = i % 4;
      const r = Math.floor(i / 4);
      const x = ox + c * this.size;
      const y = oy + r * this.size;
      cell.position.set(x, y);
      cell.hitArea = new Rectangle(0, 0, this.size, this.size);
      const label = this.labels[i]!;
      label.position.set(x + this.size / 2, y + this.size / 2);
    });
  }

  draw(state: MatchState, moves: Move[], selected: number | null, last: number[]): void {
    const targets = new Map<number, "slide" | "capture">();
    for (const move of moves) {
      if (move.kind === "slide") targets.set(move.to, "slide");
      if (move.kind === "capture" || move.kind === "cannon") targets.set(move.to, "capture");
    }
    this.cells.forEach((cell, i) => {
      const piece = state.board[i];
      const dark = (Math.floor(i / 4) + (i % 4)) % 2 === 0;
      let fill = dark ? 0x6b4a2e : 0xc4a574;
      if (last.includes(i)) fill = 0xe0b15a;
      if (selected === i) fill = 0xf0d78c;
      if (targets.get(i) === "slide") fill = 0x8fbf7a;
      if (targets.get(i) === "capture") fill = 0xd26a6a;
      cell.clear().roundRect(2, 2, this.size - 4, this.size - 4, 8).fill(fill);
      const label = this.labels[i]!;
      if (!piece) label.text = "";
      else if (!piece.faceUp) label.text = "暗";
      else label.text = piece.color === "red" ? RED[piece.type] : BLACK[piece.type];
      label.style.fill = !piece ? "#fff" : piece.faceUp && piece.color === "red" ? "#9d1c1c" : "#1a1a1a";
    });
  }
}
