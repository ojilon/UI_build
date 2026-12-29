// Scene types + demo scenes for the web test harness.
//
// The Scene shape mirrors `write_scene_json` in odin/uib/render.odin field
// for field — this file is the TypeScript twin of the Odin writer. The
// counter/form scenes below are computed with the same constants the Odin
// layout engine produces (see uib_test.odin expectations), so the harness
// is a faithful replay of the native UI: when you regenerate scene.json
// from Odin (`odin run ../../examples/scene_dump`), swapping it in must
// look identical to the built-in demo scene.

export interface SceneCommand {
  kind: "clear" | "rect" | "roundedRect" | "text" | "line";
  x: number;
  y: number;
  w: number;
  h: number;
  color: string;
  radius: number;
  fontSize: number;
  bold: boolean;
  centered: boolean;
  text?: string;
  id: number;
  widget: string;
}

export interface Scene {
  version: number;
  window: { w: number; h: number };
  commands: SceneCommand[];
}

export interface HitRect {
  id: number;
  label: string;
  x: number;
  y: number;
  w: number;
  h: number;
}

const THEME = {
  windowBg: "#f3f3f3",
  surface: "#ffffff",
  text: "#181818",
  textMuted: "#6e6e6e",
  primary: "#2563eb",
  primaryText: "#ffffff",
  border: "#bebebe",
  disabledBg: "#dcdcdc",
  disabledText: "#969696",
} as const;

function cmd(partial: Partial<SceneCommand>): SceneCommand {
  return {
    kind: "rect",
    x: 0, y: 0, w: 0, h: 0,
    color: "#000000",
    radius: 0,
    fontSize: 14,
    bold: false,
    centered: false,
    id: 0,
    widget: "box",
    ...partial,
  };
}

// counterScene reproduces the Odin counter layout at 360x260:
// big text 33.6x72.8 centred, button row 174.5 wide, caption below.
// Numbers are the ones asserted in odin/uib/uib_test.odin.
export function counterScene(count: number): { scene: Scene; buttons: HitRect[] } {
  const W = 360, H = 260;
  const commands: SceneCommand[] = [
    cmd({ kind: "clear", x: 0, y: 0, w: W, h: H, color: THEME.windowBg }),
  ];
  const buttons: HitRect[] = [];

  commands.push(cmd({
    kind: "text", x: 163.2, y: 47.8, w: 33.6, h: 72.8,
    color: THEME.text, fontSize: 56, bold: true, text: String(count), id: 2, widget: "text",
  }));

  const rowY = 136.6;
  const defs: Array<{ label: string; x: number; w: number; primary: boolean; disabled: boolean; id: number }> = [
    { label: "−", x: 92.75, w: 44, primary: false, disabled: false, id: 4 }, // ids: root=1 text=2 row=3 dec=4 reset=5 inc=6 caption=7 (assign_ids preorder)
    { label: "Reset", x: 144.75, w: 70.5, primary: false, disabled: count === 0, id: 5 },
    { label: "+", x: 223.25, w: 44, primary: true, disabled: false, id: 6 },
  ];
  for (const d of defs) {
    buttons.push({ id: d.id, label: d.label, x: d.x, y: rowY, w: d.w, h: 44 });
    if (!d.primary && !d.disabled) {
      commands.push(cmd({ kind: "roundedRect", x: d.x, y: rowY, w: d.w, h: 44, color: THEME.border, radius: 6, id: d.id, widget: "button" }));
    }
    const inset = !d.primary && !d.disabled ? 1 : 0;
    const bg = d.disabled ? THEME.disabledBg : d.primary ? THEME.primary : THEME.surface;
    commands.push(cmd({
      kind: "roundedRect", x: d.x + inset, y: rowY + inset, w: d.w - inset * 2, h: 44 - inset * 2,
      color: bg, radius: 6, id: d.id, widget: "button",
    }));
    commands.push(cmd({
      kind: "text", x: d.x, y: rowY, w: d.w, h: 44,
      color: d.disabled ? THEME.disabledText : d.primary ? THEME.primaryText : THEME.text,
      fontSize: 14, centered: true, text: d.label, id: d.id, widget: "button",
    }));
  }

  commands.push(cmd({
    kind: "text", x: 123.9, y: 196.6, w: 112.2, h: 15.6,
    color: THEME.textMuted, fontSize: 12, text: "↑ and ↓ count too", id: 7, widget: "text",
  }));

  return { scene: { version: 1, window: { w: W, h: H }, commands }, buttons };
}

export interface FormState {
  agree: boolean;
  volume: number; // 0..1
  name: string;
  cursor: number; // rune index
  focused: boolean;
}

// formScene reproduces the widgets from uib_test's form/name views at
// 320x190: checkbox, slider, text input with caret, and a live caption.
export function formScene(s: FormState): Scene {
  const W = 320, H = 190;
  const commands: SceneCommand[] = [
    cmd({ kind: "clear", x: 0, y: 0, w: W, h: H, color: THEME.windowBg }),
  ];

  // Checkbox at (16,16), 18px box + label.
  commands.push(cmd({ kind: "roundedRect", x: 16, y: 17, w: 18, h: 18, color: THEME.border, radius: 4, id: 2, widget: "checkbox" }));
  commands.push(cmd({ kind: "roundedRect", x: 17, y: 18, w: 16, h: 16, color: s.agree ? THEME.primary : THEME.surface, radius: 3, id: 2, widget: "checkbox" }));
  if (s.agree) {
    commands.push(cmd({ kind: "text", x: 16, y: 17, w: 18, h: 18, color: "#ffffff", fontSize: 13, bold: true, centered: true, text: "✓", id: 2, widget: "checkbox" }));
  }
  commands.push(cmd({ kind: "text", x: 42, y: 16, w: 66.5, h: 20, color: THEME.text, fontSize: 14, text: "Agree", id: 2, widget: "checkbox" }));

  // Slider at (16,48) 200x20.
  commands.push(cmd({ kind: "roundedRect", x: 16, y: 56, w: 200, h: 4, color: THEME.border, radius: 2, id: 3, widget: "slider" }));
  const thumbX = 16 + s.volume * (200 - 16);
  commands.push(cmd({ kind: "roundedRect", x: thumbX, y: 50, w: 16, h: 16, color: THEME.primary, radius: 8, id: 3, widget: "slider" }));

  // Text input at (16,80) 200x34 (measured from "Ada" + min 140 -> use 200 explicit in harness).
  const input = { x: 16, y: 80, w: 200, h: 34 };
  commands.push(cmd({ kind: "roundedRect", x: input.x, y: input.y, w: input.w, h: input.h, color: s.focused ? THEME.primary : THEME.border, radius: 6, id: 4, widget: "textInput" }));
  commands.push(cmd({ kind: "roundedRect", x: input.x + 1, y: input.y + 1, w: input.w - 2, h: input.h - 2, color: THEME.surface, radius: 5, id: 4, widget: "textInput" }));
  const label = s.name.length > 0 ? s.name : "Your name";
  commands.push(cmd({
    kind: "text", x: input.x + 10, y: input.y, w: input.w - 20, h: input.h,
    color: s.name.length > 0 ? THEME.text : THEME.textMuted, fontSize: 14, text: label, id: 4, widget: "textInput",
  }));
  if (s.focused) {
    const runes = Array.from(s.name);
    const before = runes.slice(0, s.cursor).join("");
    const caretX = input.x + 10 + before.length * 14 * 0.55;
    commands.push(cmd({ kind: "line", x: caretX, y: input.y + 5, w: 1, h: input.h - 10, color: THEME.text, id: 4, widget: "textInput" }));
  }

  const caption = `agree=${s.agree} volume=${s.volume.toFixed(2)} name="${s.name}"`;
  commands.push(cmd({ kind: "text", x: 16, y: 130, w: 280, h: 18, color: THEME.textMuted, fontSize: 12, text: caption, id: 5, widget: "text" }));

  return { version: 1, window: { w: W, h: H }, commands };
}

export function hitRect(rects: HitRect[], x: number, y: number): HitRect | null {
  for (let i = rects.length - 1; i >= 0; i--) {
    const r = rects[i]!;
    if (x >= r.x && x < r.x + r.w && y >= r.y && y < r.y + r.h) return r;
  }
  return null;
}
