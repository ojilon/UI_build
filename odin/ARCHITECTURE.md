# Architecture — how a view becomes pixels

```
view proc ──builds──▶ widget tree ──layout──▶ frames ──lower──▶ render commands
                                                                          │
        ┌───────────────────┬───────────────────┬──────────────────────┤
        ▼                   ▼                   ▼                      ▼
  Win32/GDI backend   scene JSON ──▶ TS canvas   Android (JNI)    tests assert
  (Windows, shipped)  (webtest/)     (any OS)     (skeleton)        on commands
```

## Core (`uib/`, platform-neutral, no OS calls)

- **`types.odin`** — `Size/Rect/Color/EdgeInsets/Align/Justify/Weight/Key`.
  f32 logical pixels everywhere; backends convert at the edge.
- **`signal.odin`** — `Signal($T)` cells (`get/set/update`), ported from
  `ui.NewSignal`. V1 render model: the *view rebuilds the whole tree after
  each event* (arena-allocated, reset per rebuild) instead of MyGo's
  fine-grained subscriptions. Simple, predictable, testable; subscription
  granularity can come later without changing app code.
- **`widget.odin`** — one `Widget` struct + `kind` tag + free builders
  (`column/row/box/text/button/primary_button/checkbox/slider/text_input/
  spacer/divider`) and chainable style setters. Handlers are
  `(proc, user_data)` pairs — Odin's replacement for closures.
- **`layout.odin`** — measure (bottom-up; text metrics injected via
  `app.measure_text`, deterministic default) then arrange (top-down flex):
  explicit sizes, `grow`, `align`, `justify`, `gap`, `padding`, `margin`.
  A readable flex subset, not CSS.
- **`render.odin`** — walks laid-out widgets → flat `Render_Command`s using
  theme colours and hover/focus/disabled state. Also `write_scene_json`:
  the wire format (version, window, commands) shared with the web harness.
- **`events.odin`** — hit testing (deepest interactive widget), pointer
  press/move dispatch, keyboard routing (text-input editing first, then
  Enter-activates-button, then app shortcuts), text editing with rune
  cursor. Backends translate native messages into these three calls.
- **`app.odin`** — `App`, `Window_Options` (subset of MyGo's), rebuild with
  arena reset + stable widget ids, shortcuts. Lifecycle mirrors MyGo:
  create → backend runs → window closes.

## Backends

- **`platform_windows/` (shipped)** — pure Odin over `core:sys/windows`:
  `RegisterClassExW`, message loop, `WM_PAINT` with a double-buffered GDI
  memory DC, rounded rects via `RoundRect`+pen/brush, `DrawTextW` in
  Segoe UI, mouse/key translation (`VK_*`, `WM_CHAR`, modifiers).
  Deliberately the *"no webview"* path. Known v1 limits: logical ==
  physical pixels (no DPI scaling yet), system font only, no GPU —
  Direct2D/D3D11 slots in behind the same command list later.
- **Web (`webtest/`, TypeScript)** — Canvas replay of scene JSON plus
  interactive mirrors of the counter/form examples, frame inspector, and
  the typed IPC client (`Counter.get()` style) for the future mixed
  webview mode. Not a shipping backend: a *test surface* so the library
  can be developed on any OS (this sandbox included).
- **Android (`android/java_xml_odin_jni/`, skeleton)** — Scaffold Studio
  shape: Java/XML views, Odin logic via JNI. Long-term pure-Odin path is
  `odin_native_activity` painting the same commands; see its README.

## FFI surfaces

- **`ffi/` (C)** — `uibuild_version`, `uibuild_counter_scene_json`
  (caller buffer), `uibuild_counter_hit`. Building block for JNI/Zig/C
  hosts; grows widget-generally from the same pattern.
- **`native_zig/` (Zig)** — counter arithmetic as a shared library; the
  template for replacing Rust native modules. Odin consumes via
  `foreign` blocks; C hosts verified against the built `.so`.

## Testing strategy (why three surfaces?)

| Surface | Command | Needs |
|---|---|---|
| Odin unit tests (layout numbers, clicks, keys, editing, JSON) | `odin test odin/uib` | Odin only |
| Web harness parity tests (same numbers in TS) | `cd webtest && npm test` | Node ≥ 22 |
| Windows CI (native build + run-path compile) | GitHub `windows-latest` | this repo's CI |
| Zig tests + C harness | `zig build test` | Zig |

The parity tests are the contract: if Odin layout and the TS mirror ever
disagree, a test goes red on one side or the other.

## Deliberate non-goals for milestone 1

No GPU renderer, no Linux/macOS window backends (stub returns a clear
error), no subscriptions-per-widget reactivity, no IME/complex text
shaping, no Android APK build in CI. Each is a documented next step in
[STATUS.md](STATUS.md), none blocks evaluating the PC library shape.
