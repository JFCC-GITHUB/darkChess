import { Application } from "pixi.js";

export async function createApp(host: HTMLElement): Promise<Application> {
  const app = new Application();
  await app.init({
    resizeTo: host,
    background: "#3a2a1a",
    antialias: true,
    preference: "webgl",
  });
  host.appendChild(app.canvas);
  return app;
}
