import type { Color, Difficulty, MatchState, PieceType } from "../engine/types";

const RED: Record<PieceType, string> = {
  general: "帥", advisor: "仕", elephant: "相", chariot: "俥", horse: "傌", cannon: "炮", soldier: "兵",
};
const BLACK: Record<PieceType, string> = {
  general: "將", advisor: "士", elephant: "象", chariot: "車", horse: "馬", cannon: "包", soldier: "卒",
};

export interface HudHooks {
  onPvp: () => void;
  onPvc: (difficulty: Difficulty) => void;
  onUndo: () => void;
  onResign: () => void;
  onNew: () => void;
  onSkipToggle: (skip: boolean) => void;
}

export class Hud {
  readonly skip: { current: boolean } = { current: false };
  private status: HTMLElement;
  private redTray: HTMLElement;
  private blackTray: HTMLElement;
  private quiet: HTMLElement;
  private overlay: HTMLElement;
  private overlayText: HTMLElement;

  constructor(host: HTMLElement, hooks: HudHooks) {
    host.innerHTML = `
      <h1>暗棋</h1>
      <div>
        <button type="button" id="pvp">Player vs Player</button>
        <label>Difficulty <select id="diff">
          <option value="casual">Casual</option>
          <option value="standard" selected>Standard</option>
          <option value="challenging">Challenging</option>
        </select></label>
        <button type="button" id="pvc">Player vs Computer</button>
      </div>
      <p id="status">Choose a mode</p>
      <p>Red tray <span class="tray" id="red"></span></p>
      <p>Black tray <span class="tray" id="black"></span></p>
      <p>Quiet plies <span id="quiet">0</span></p>
      <div>
        <button type="button" id="undo">Undo</button>
        <button type="button" id="resign">Resign</button>
        <button type="button" id="new">New Game</button>
      </div>
      <label><input type="checkbox" id="skip" /> Fast/Skip Fight Animations</label>
      <div class="overlay" id="over" hidden><div class="card"><p id="overtext"></p><button type="button" id="overnew">New Game</button></div></div>
    `;
    this.status = host.querySelector("#status")!;
    this.redTray = host.querySelector("#red")!;
    this.blackTray = host.querySelector("#black")!;
    this.quiet = host.querySelector("#quiet")!;
    this.overlay = host.querySelector("#over")!;
    this.overlayText = host.querySelector("#overtext")!;
    host.querySelector("#pvp")!.addEventListener("click", hooks.onPvp);
    host.querySelector("#pvc")!.addEventListener("click", () => {
      const difficulty = (host.querySelector("#diff") as HTMLSelectElement).value as Difficulty;
      hooks.onPvc(difficulty);
    });
    host.querySelector("#undo")!.addEventListener("click", hooks.onUndo);
    host.querySelector("#resign")!.addEventListener("click", hooks.onResign);
    host.querySelector("#new")!.addEventListener("click", hooks.onNew);
    host.querySelector("#overnew")!.addEventListener("click", hooks.onNew);
    host.querySelector("#skip")!.addEventListener("change", (ev) => {
      this.skip.current = (ev.target as HTMLInputElement).checked;
      hooks.onSkipToggle(this.skip.current);
    });
  }

  render(state: MatchState | null, captured: { red: string; black: string }): void {
    if (!state) return;
    const turn = state.turn === null ? "first flip open" : `${state.turn} to move`;
    const you = state.firstPlayerColor ? `you ${state.firstPlayerColor}` : "colors unassigned";
    this.status.textContent = `${state.mode} · ${you} · ${turn}`;
    this.quiet.textContent = String(state.quietPlies);
    this.redTray.textContent = captured.red;
    this.blackTray.textContent = captured.black;
    if (state.status === "inProgress") this.overlay.hidden = true;
    else {
      this.overlay.hidden = false;
      this.overlayText.textContent = state.status === "draw" ? "Draw" : `${state.winner} wins`;
    }
  }
}

export function glyph(color: Color, type: PieceType): string {
  return color === "red" ? RED[type] : BLACK[type];
}
