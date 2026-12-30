# STATUS — Odin port of UI_build

Branch: `port/gpu-painter` (intro tutorial first, then the GPU painter
port; previous `restructure/odin-go-parallel`, milestone
`arena/66cc9e9b-ui-build`) · Odin target: `dev-2026-12a` (latest release at
port start, 2026-12-24) · Languages (final): Odin + TypeScript + Zig + C
+ Java. No Rust in the new tree.

This branch opens with [`TUTORIAL.md`](TUTORIAL.md): a short walkthrough of
the initial AI port, the Odin code, and how to write a PC app. The port
exercise that follows is the **GPU painter** (next step #2 below; #1 is a
human visual check of the existing Windows binaries).

## Phase 3 — Go-parallel restructure (done)

The flat `odin/` tree was re-organised so it mirrors `reference/go/`
folder-for-folder. **Mapping rule:** replace the `reference/go/` prefix
with `odin/`; if the Odin folder does not exist, that piece is not ported
yet. Full move log: [RESTRUCTURE.md](RESTRUCTURE.md); path + feature map:
[PORTING.md](PORTING.md).

- [x] `odin/uib/` → `odin/ui/` (Odin package is now `ui`, mapping Go `ui/`).
- [x] `odin/platform_windows/` → `odin/internal/platform/` (package
      `platform`; maps Go `internal/platform` + `internal/windows`).
- [x] `odin/examples/counter/` → `odin/examples/counter-native/`.
- [x] `odin/examples/hello_window/` → `odin/examples/hello/`.
- [x] `odin/examples/scene_dump/` → `odin/examples/scene-dump/`.
- [x] `odin/native_zig/` → `odin/native/zig/` (visible under the Go
      `native/` path mapping).
- [x] `odin/android/java_xml_odin_jni/` → `odin/internal/mobile/android/`
      (still Android Scaffold Studio shape `java_xml_odin_jni`: Java + XML
      + Odin JNI + Gradle; no Kotlin).
- [x] `odin/ffi/`, `odin/webtest/`, `odin/scripts/`, port docs stay at the
      Odin root (ffi matches Go `ffi/`; the rest are Odin-only extras).
- [x] Imports, package declarations, build script, CI workflow, PR
      template, docs, `AGENTS.md` and example comments updated.
- [x] Windows counter, hello window, scene_dump, C ABI, webtest, Zig
      module and Android XML re-verified after the moves (log below).
- [x] No Go reference files touched/deleted; no new features ported.

## Phase 2 — Go cleanup (done, prior branch)

Inventory in [CLEANUP.md](CLEANUP.md). Rust, Bun/TS Go-app scaffolding,
benchmarks and Go-only CI are **deleted**; the Go implementation is
quarantined under `reference/go/` (pure `git mv`, frozen, not built by
CI, history preserved). Root contains only `odin/`, `reference/`,
`.github/` (the Odin workflow), `LICENSE`, `README.md`, `AGENTS.md`.
Odin CI stayed green through every step — no Go toolchain is needed for
any active path.

## Milestone 1 — PC library skeleton (restructured, still green)

- [x] Platform-neutral core `odin/ui/`: types, signals, widgets, flex
      layout, render commands, scene JSON, events — with unit tests
      (`odin test odin/ui`: layout numbers, clicks, keys, text editing,
      checkbox/slider, JSON).
- [x] Windows native backend `odin/internal/platform/` (package
      `platform`): real Win32 window via `core:sys/windows`, message loop,
      double-buffered GDI painting, mouse/keyboard. Non-Windows stub for
      `odin check` elsewhere.
- [x] Examples: `odin/examples/counter-native` (port of MyGo
      `counter-native`), `odin/examples/hello`, and
      `odin/examples/scene-dump` (headless JSON regeneration).
- [x] Web test harness `odin/webtest/` (TypeScript): Canvas replay of the
      same commands, interactive counter + form, frame inspector, typed
      IPC client stub, parity tests (`npm test` green).
- [x] C ABI `odin/ffi/` (`uib.h` + exports) and Zig native module
      `odin/native/zig/` (`zig build test` + C harness verified locally).
- [x] Android skeleton `odin/internal/mobile/android/` in Scaffold Studio
      shape (Java + XML + Odin JNI + Gradle); XML validated.
- [x] CI `.github/workflows/odin.yml`: Windows (check/test/build counter,
      hello, FFI; scene.json regeneration compare), Linux (check/test +
      scene compare), webtest, zig.

### Honest caveats for milestone 1

- The original sandbox was Linux without working egress to GitHub release
  assets, so the Odin compiler could not be installed there. CI on
  `windows-latest` + `ubuntu-latest` was the compiler of record for
  milestone 1: all four jobs went green (check/test `odin/ui`, counter/
  hello/FFI builds, scene compare, webtest, zig).
- Still awaiting a human: running `counter.exe` on a real Windows desktop
  to eyeball the GUI (paint/input feel/DPI). The binary builds and starts
  locally; the last mile is a double-click and visual check.
- Android: sources complete, no APK built yet (no SDK/NDK in sandbox).

## Next steps (priority order)

1. **Run the counter and hello window on a real Windows box** and eyeball
   them; then iterate on feel (fonts/DPI).
2. **GPU painter** behind the command list (Direct2D, then D3D11) —
   replaces GDI without touching app code.
3. **DPI awareness** + real font metrics (`GetTextExtentPoint32W` behind
   `ui.measure_text`) so layout matches on-screen text.
4. **Linux backend** (X11/Wayland via `core:sys` + libX11/cairo-free GDI
   analogue drawing into the command list) — same pattern as Windows,
   under `odin/internal/platform/`.
5. **Widget growth**: scroll container, image, menu button, text wrapping;
   richer text input (selection/IME hooks).
6. **WebView host** (WebView2) for the mixed web path + Odin↔TS bindings
   generator replacing the hand-written client twin.
7. **Desktop APIs**: dialogs, clipboard, menus, notifications, tray.
8. **Android**: build the `.so` + APK with the Scaffold toolchain; then
   the `odin_native_activity` pure-Odin path painting render commands
   (Java-first, no Kotlin).
9. Retire Go pieces file-by-file as their Odin twins land (PORTING.md);
   add Odin code at the matching Go path under `odin/`.

## Verification log

### Restructure branch (2026-12-30, local Windows machine)

Tooling available locally: Odin `dev-2026-12:0cb00f889`, Node `v26.14.0`,
Zig `0.17.0`, Python `3.15.2`.

- `odin check odin/ui -no-entry-point` — clean.
- `odin test odin/ui` — 7/7 tests pass (same allocator-leak warnings as
  before; test runner reports success).
- `odin check odin/internal/platform -no-entry-point` and
  `odin check odin/ffi -no-entry-point` — clean.
- `odin build odin/examples/counter-native -out:counter.exe` — ok; started
  `counter.exe` and confirmed it stayed alive (window created), then
  stopped it.
- `odin build odin/examples/hello -out:hello_window.exe` — ok; started
  `hello_window.exe` and confirmed it stayed alive, then stopped it.
- `odin build odin/ffi -build-mode:shared -out:libuibuild` — ok.
- `odin run odin/examples/scene-dump` compared with committed
  `odin/webtest/scene.json` using the CI tolerance — matches.
- `cd odin/webtest && npm ci && npm test` — 4/4 parity tests pass,
  `tsc --strict` build clean.
- `cd odin/native/zig && zig build test && zig build` — pass; produced
  `zig-out/lib/uibuild_zig.lib` (first compile on local Zig 0.17.0 was
  slow, but the build and tests completed successfully).
- Android XML — 3 files parse as well-formed XML under
  `odin/internal/mobile/android/`.
- `odin\scripts\build-windows.ps1` — runs check/test/builds end-to-end.

### Milestone 1 / cleanup (prior branch)

Sandbox (2026-12-29):

- `cd odin/webtest && npm test` — 4/4 parity tests pass; `tsc --strict` clean.
- `zig build test` (ziglang 0.17.1 via PyPI) — pass; C harness links and runs.
- Android XML — all files parse as well-formed XML.
- Web harness served locally (port 5173) and smoke-tested with curl.

GitHub Actions (`odin-port` workflow, milestone 1 latest run): all four
jobs green — `windows (check/test/build)`, `linux (check/test/scene)`,
`webtest (typescript)`, `native/zig`; re-verified after the Go quarantine
with no Go toolchain involved anywhere. Restructure-branch CI results are
recorded on the PR.
