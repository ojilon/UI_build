// Parity checks between the harness scenes and the Odin layout tests
// (odin/uib/uib_test.odin). If you change one side's numbers, change both.
import { test } from "node:test";
import assert from "node:assert/strict";
import { counterScene, formScene, hitRect } from "./scene.js";

test("counter scene at 0: big text centred, Reset disabled", () => {
  const { scene, buttons } = counterScene(0);
  assert.equal(scene.version, 1);
  assert.deepEqual(scene.window, { w: 360, h: 260 });

  const big = scene.commands.find((c) => c.kind === "text" && c.fontSize === 56);
  assert.equal(big?.text, "0");
  assert.ok(Math.abs((big?.x ?? 0) - 163.2) < 0.6);
  assert.ok(Math.abs((big?.y ?? 0) - 47.8) < 0.6);

  const reset = buttons.find((b) => b.label === "Reset");
  assert.ok(reset);
  assert.ok(Math.abs(reset.x - 144.75) < 0.6);
  // Disabled reset fills with disabledBg and has no border command.
  const resetFill = scene.commands.filter((c) => c.id === reset.id && c.kind === "roundedRect");
  assert.equal(resetFill.length, 1);
  assert.equal(resetFill[0]?.color, "#dcdcdc");
});

test("counter scene at 2: count text and enabled Reset", () => {
  const { scene, buttons } = counterScene(2);
  const big = scene.commands.find((c) => c.kind === "text" && c.fontSize === 56);
  assert.equal(big?.text, "2");

  const reset = buttons.find((b) => b.label === "Reset")!;
  const parts = scene.commands.filter((c) => c.id === reset.id && c.kind === "roundedRect");
  assert.equal(parts.length, 2); // border + fill
  assert.equal(parts[1]?.color, "#ffffff");
});

test("hit testing finds the + button centre and misses corners", () => {
  const { buttons } = counterScene(0);
  const inc = buttons.find((b) => b.label === "+")!;
  const hit = hitRect(buttons, inc.x + inc.w / 2, inc.y + inc.h / 2);
  assert.equal(hit?.label, "+");
  assert.equal(hitRect(buttons, 2, 2), null);
});

test("form scene reflects state and caret", () => {
  const scene = formScene({ agree: true, volume: 1, name: "Ada", cursor: 3, focused: true });
  const texts = scene.commands.filter((c) => c.kind === "text").map((c) => c.text);
  assert.ok(texts.includes("✓"));
  assert.ok(texts.some((t) => t?.includes("volume=1.00")));
  assert.ok(scene.commands.some((c) => c.kind === "line")); // caret
});
