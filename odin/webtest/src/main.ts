// Web test harness: replays platform-neutral scenes (the same JSON the
// Odin core writes) onto a Canvas, with live interaction mirrored from the
// Odin examples/tests. Purpose: evaluate and iterate on the PC UI library
// on any OS — including this sandbox — without a Windows machine. The
// native path (odin/platform_windows) paints the identical command list
// with GDI; parity is kept by the shared numbers in scene.ts and the Odin
// layout tests.

import {
  counterScene,
  formScene,
  hitRect,
  type FormState,
  type HitRect,
  type Scene,
  type SceneCommand,
} from "./scene.js";
import { UibClient, browserTransport } from "./client.js";

const canvas = document.getElementById("view") as HTMLCanvasElement;
const ctx = canvas.getContext("2d")!;
const statusEl = document.getElementById("status")!;
const treeEl = document.getElementById("tree")!;
const inspectEl = document.getElementById("inspect") as HTMLInputElement;
const tabCounter = document.getElementById("tab-counter")!;
const tabForm = document.getElementById("tab-form")!;

let mode: "counter" | "form" = "counter";
let count = 0;
let buttons: HitRect[] = [];
const form: FormState = { agree: false, volume: 0.5, name: "Ada", cursor: 3, focused: false };

function currentScene(): Scene {
  if (mode === "counter") {
    const built = counterScene(count);
    buttons = built.buttons;
    return built.scene;
  }
  return formScene(form);
}

function roundRectPath(c: CanvasRenderingContext2D, x: number, y: number, w: number, h: number, r: number): void {
  const rr = Math.max(0, Math.min(r, w / 2, h / 2));
  c.beginPath();
  c.roundRect(x, y, w, h, rr);
}

function drawCommand(c: CanvasRenderingContext2D, cmd: SceneCommand): void {
  c.fillStyle = cmd.color;
  switch (cmd.kind) {
    case "clear":
    case "rect":
    case "line":
      c.fillRect(cmd.x, cmd.y, cmd.w, cmd.h);
      break;
    case "roundedRect":
      roundRectPath(c, cmd.x, cmd.y, cmd.w, cmd.h, cmd.radius);
      c.fill();
      break;
    case "text": {
      c.font = `${cmd.bold ? "700" : "400"} ${cmd.fontSize}px "Segoe UI", system-ui, sans-serif`;
      c.textBaseline = "middle";
      if (cmd.centered) {
        c.textAlign = "center";
        c.fillText(cmd.text ?? "", cmd.x + cmd.w / 2, cmd.y + cmd.h / 2 + 1);
      } else {
        c.textAlign = "left";
        c.fillText(cmd.text ?? "", cmd.x, cmd.y + cmd.h / 2 + 1);
      }
      break;
    }
  }
}

function render(): void {
  const scene = currentScene();
  const scale = Math.min(2, Math.max(0.5, (canvas.clientWidth || scene.window.w) / scene.window.w));
  const dpr = window.devicePixelRatio || 1;
  canvas.width = Math.round(scene.window.w * scale * dpr);
  canvas.height = Math.round(scene.window.h * scale * dpr);
  canvas.style.width = `${Math.round(scene.window.w * scale)}px`;
  canvas.style.height = `${Math.round(scene.window.h * scale)}px`;
  ctx.setTransform(dpr * scale, 0, 0, dpr * scale, 0, 0);

  for (const cmd of scene.commands) drawCommand(ctx, cmd);

  if (inspectEl.checked) {
    ctx.strokeStyle = "rgba(220, 38, 38, 0.85)";
    ctx.lineWidth = 1 / scale;
    ctx.font = `10px ui-monospace, monospace`;
    ctx.textAlign = "left";
    ctx.textBaseline = "top";
    for (const cmd of scene.commands) {
      if (cmd.kind === "clear") continue;
      ctx.strokeRect(cmd.x, cmd.y, cmd.w, cmd.h);
      ctx.fillStyle = "rgba(220, 38, 38, 0.9)";
      ctx.fillText(
        `${cmd.widget}#${cmd.id} ${Math.round(cmd.x)},${Math.round(cmd.y)} ${Math.round(cmd.w)}x${Math.round(cmd.h)}`,
        cmd.x + 2,
        cmd.y + 1,
      );
      ctx.fillStyle = cmd.color;
    }
  }

  treeEl.textContent = scene.commands
    .map((c) => `${c.kind.padEnd(12)} ${c.widget}#${c.id} (${Math.round(c.x)},${Math.round(c.y)} ${Math.round(c.w)}x${Math.round(c.h)})${c.text ? ` "${c.text}"` : ""}`)
    .join("\n");
  statusEl.textContent =
    mode === "counter"
      ? `Counter (Odin port): count = ${count}. Click the buttons, or use ↑ / ↓. Reset enables above 0 — same rule as odin/uib.`
      : `Form: click the checkbox, drag the slider, click the input and type. State mirrors odin/uib tests.`;
}

function canvasPoint(ev: MouseEvent): { x: number; y: number } {
  const rect = canvas.getBoundingClientRect();
  const scene = currentScene();
  return {
    x: ((ev.clientX - rect.left) / rect.width) * scene.window.w,
    y: ((ev.clientY - rect.top) / rect.height) * scene.window.h,
  };
}

canvas.addEventListener("pointerdown", (ev) => {
  canvas.focus();
  const p = canvasPoint(ev);
  if (mode === "counter") {
    const hit = hitRect(buttons, p.x, p.y);
    if (!hit) return;
    if (hit.label === "+") count += 1;
    else if (hit.label === "−") count -= 1;
    else if (hit.label === "Reset" && count !== 0) count = 0;
    render();
    return;
  }
  // Form interactions (same frames as formScene).
  if (p.x >= 16 && p.x < 16 + 90 && p.y >= 16 && p.y < 36) {
    form.agree = !form.agree;
  } else if (p.x >= 16 && p.x <= 216 && p.y >= 48 && p.y < 68) {
    form.volume = Math.max(0, Math.min(1, (p.x - 16) / 200));
  } else if (p.x >= 16 && p.x < 216 && p.y >= 80 && p.y < 114) {
    form.focused = true;
    const runes = Array.from(form.name);
    form.cursor = Math.max(0, Math.min(runes.length, Math.round((p.x - 26) / (14 * 0.55))));
  } else {
    form.focused = false;
  }
  render();
});

window.addEventListener("keydown", (ev) => {
  if (mode === "counter") {
    if (ev.key === "ArrowUp") { count += 1; ev.preventDefault(); }
    else if (ev.key === "ArrowDown") { count -= 1; ev.preventDefault(); }
    else return;
    render();
    return;
  }
  if (!form.focused) return;
  const runes = Array.from(form.name);
  if (ev.key === "Backspace") {
    if (form.cursor > 0) { runes.splice(form.cursor - 1, 1); form.cursor -= 1; }
  } else if (ev.key === "Delete") {
    if (form.cursor < runes.length) runes.splice(form.cursor, 1);
  } else if (ev.key === "ArrowLeft") {
    form.cursor = Math.max(0, form.cursor - 1);
  } else if (ev.key === "ArrowRight") {
    form.cursor = Math.min(runes.length, form.cursor + 1);
  } else if (ev.key === "Home") {
    form.cursor = 0;
  } else if (ev.key === "End") {
    form.cursor = runes.length;
  } else if (ev.key.length === 1) {
    runes.splice(form.cursor, 0, ev.key);
    form.cursor += 1;
  } else {
    return;
  }
  form.name = runes.join("");
  ev.preventDefault();
  render();
});

function setMode(next: "counter" | "form"): void {
  mode = next;
  tabCounter.classList.toggle("active", mode === "counter");
  tabForm.classList.toggle("active", mode === "form");
  render();
}
tabCounter.addEventListener("click", () => setMode("counter"));
tabForm.addEventListener("click", () => setMode("form"));
inspectEl.addEventListener("change", render);
window.addEventListener("resize", render);

// Show that the typed client compiles and is wired for a future host;
// failures (no host in the harness) are expected and reported, not fatal.
const client = new UibClient(browserTransport());
client
  .call("Counter.get")
  .then((v) => console.info(`[uibuild client] Counter.get -> ${String(v)}`))
  .catch((err: unknown) => console.info(`[uibuild client] no native host attached (expected in web harness): ${String(err)}`));

render();
