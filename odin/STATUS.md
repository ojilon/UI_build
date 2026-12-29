# STATUS — Odin port of UI_build

Branch: `arena/66cc9e9b-ui-build` · Odin target: `dev-2026-12a` (latest
release at port start, 2026-12-24) · Languages (final): Odin + TypeScript
+ Zig + C + Java. No Rust in the new tree.

## Phase 2 — Go cleanup (done)

Inventory in [CLEANUP.md](CLEANUP.md). Rust, Bun/TS Go-app scaffolding,
benchmarks and Go-only CI are **deleted**; the Go implementation is
quarantined under `reference/go/` (pure `git mv`, frozen, not built by
CI, history preserved). Root contains only `odin/`, `reference/`,
`.github/` (the Odin workflow), `LICENSE`, `README.md`, `AGENTS.md`.
Root README/AGENTS.md describe the Odin-primary repo. Odin CI stayed
green through every step — no Go toolchain is needed for any active path.

## Milestone 1 — PC library skeleton (this branch)

- [x] Platform-neutral core `odin/uib`: types, signals, widgets, flex
      layout, render commands, scene JSON, events — with unit tests
      (`odin test odin/uib`: layout numbers, clicks, keys, text editing,
      checkbox/slider, JSON).
- [x] Windows native backend `odin/platform_windows`: real Win32 window
      via `core:sys/windows`, message loop, double-buffered GDI painting,
      mouse/keyboard. Non-Windows stub for `odin check` elsewhere.
- [x] Examples: `counter` (port of MyGo `counter-native`), `hello_window`,
      `scene_dump` (headless JSON regeneration).
- [x] Web test harness `odin/webtest` (TypeScript): Canvas replay of the
      same commands, interactive counter + form, frame inspector, typed
      IPC client stub, parity tests (`npm test` green).
- [x] C ABI `odin/ffi` (`uib.h` + exports) and Zig native module
      `odin/native_zig` (`zig build test` + C harness verified locally).
- [x] Android skeleton `odin/android/java_xml_odin_jni` in Scaffold
      Studio shape (Java + XML + Odin JNI + Gradle); XML validated.
- [x] CI `.github/workflows/odin.yml`: Windows (check/test/build counter,
      hello, FFI; scene.json regeneration compare), Linux (check/test +
      scene compare), webtest, zig.

### Honest caveats for milestone 1

- This sandbox is Linux without working egress to GitHub release assets,
  so the Odin compiler itself could not be installed/built here (release
  download blocked; building Odin needs LLVM ≥ 17 + clang, unavailable).
  Instead, CI on `windows-latest` + `ubuntu-latest` is the compiler of
  record: as of the latest run **all four jobs are green** — `odin check`
  and `odin test odin/uib` pass on both OSes, the counter/hello examples
  and the FFI shared library build natively on Windows, and Odin-regenerated
  `scene.json` matches the committed copy. Several compile fixes were
  found and fixed through that loop (generic `typeid` forms, exhaustive
  switches, explicit signal type arguments, library checks needing
  `-no-entry-point`).
- Still awaiting a human: running `counter.exe` on a real Windows desktop
  to eyeball the GUI (paint/input feel/DPI). The binary builds in CI; the
  last mile is a double-click.
- Android: sources complete, no APK built yet (no SDK/NDK in sandbox).

## Next steps (priority order)

1. ~~Get CI green~~ — done (all jobs pass). Next: run the counter on a
   real Windows box and eyeball it; then iterate on feel (fonts/DPI).
2. **GPU painter** behind the command list (Direct2D, then D3D11) —
   replaces GDI without touching app code.
3. **DPI awareness** + real font metrics (`GetTextExtentPoint32W` behind
   `app.measure_text`) so layout matches on-screen text.
4. **Linux backend** (X11/Wayland via `core:sys` + libX11/cairo-free GDI
   analogue drawing into the command list) — same pattern as Windows.
5. **Widget growth**: scroll container, image, menu button, text wrapping;
   richer text input (selection/IME hooks).
6. **WebView host** (WebView2) for the mixed web path + Odin→TS bindings
   generator replacing the hand-written client twin.
7. **Desktop APIs**: dialogs, clipboard, menus, notifications, tray.
8. **Android**: build the `.so` + APK with the Scaffold toolchain; then
   the `odin_native_activity` pure-Odin path painting render commands.
9. Retire Go pieces file-by-file as their Odin twins land (PORTING.md);
   delete `examples/rust-native` from the legacy tree when the Zig
   template has a real module to its name.

## Verification log

Sandbox (2026-12-29):

- `cd odin/webtest && npm test` — 4/4 parity tests pass; `tsc --strict` clean.
- `zig build test` (ziglang 0.17.1 via PyPI) — pass; C harness links and runs.
- Android XML — all files parse as well-formed XML.
- Web harness served locally (port 5173) and smoke-tested with curl.

GitHub Actions (`odin-port` workflow, latest run):

- `windows (check/test/build)` — **success**: Odin `dev-2026-12a`,
  `odin check -no-entry-point odin/uib`, `odin test odin/uib` (all unit
  tests pass), builds of `counter.exe`, `hello_window.exe` and the FFI
  shared library, scene.json regeneration matches.
- `linux (check/test/scene)` — **success**: same checks + tests + scene.
- `webtest (typescript)` — **success**.
- `native_zig` — **success**.
- Re-verified **after the Go quarantine** (reference/go/ move): all four
  jobs again green, with no Go toolchain involved anywhere.
