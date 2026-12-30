<p align="center">
  <strong style="font-size: 40px">uibuild</strong><br/>
  Desktop apps in Odin, with a native UI drawn by the framework itself — Windows first.
</p>

---

**This repository is now Odin-primary.** The active implementation is
[`odin/`](odin/README.md): a clean Odin port of the MyGo framework that
used to live here. The original Go implementation is preserved, frozen,
under [`reference/go/`](reference/README.md) — kept for study and for
porting the remaining pieces, but no longer built by CI.

## The parallel layout

`odin/` mirrors `reference/go/` folder-for-folder. To find the Odin code
for a Go package, replace the `reference/go/` prefix with `odin/`; if the
matching Odin folder does not exist yet, that piece has not been ported.
See [`odin/RESTRUCTURE.md`](odin/RESTRUCTURE.md) for the move log and
[`odin/PORTING.md`](odin/PORTING.md) for the feature-level port status.

| Go reference | Odin implementation | What |
|---|---|---|
| `reference/go/ui/` | `odin/ui/` | Platform-neutral core: signals, widgets, flex layout, render commands, events |
| `reference/go/internal/platform/`, `reference/go/internal/windows/` | `odin/internal/platform/` | Win32 window backend over `core:sys/windows` with a GDI painter |
| `reference/go/examples/counter-native/` | `odin/examples/counter-native/` | The counter (signal, buttons, ↑/↓ keys) |
| `reference/go/examples/hello/` | `odin/examples/hello/` | Native hello window (Go's `hello` is a web example; the Odin twin is the native-window variant) |
| — | `odin/examples/scene-dump/` | Odin-only headless tool: prints the counter scene JSON (regenerates `odin/webtest/scene.json`) |
| `reference/go/ffi/` | `odin/ffi/` | C ABI (`uib.h` + Odin exports) for C/Zig/Java hosts |
| `reference/go/native/` | `odin/native/zig/` | Tiny isolated Zig native module (Rust is gone) |
| `reference/go/internal/mobile/android/` | `odin/internal/mobile/android/` | Android skeleton in Android Scaffold Studio shape (`java_xml_odin_jni`: Java + XML + Odin JNI + Gradle) |
| — | `odin/webtest/` | Odin-only TypeScript harness replaying the same render commands in a browser |

Odin is primary; the finished languages are **Odin + TypeScript
(webtest only) + Zig (small native modules) + C (FFI) + Java/XML/Gradle
(Android)**. Go remains only as the frozen reference.

```powershell
# Windows quick start (Odin dev-2026-12a on PATH)
odin\scripts\build-windows.ps1
.\counter.exe
```

```sh
# Any OS: core tests, and the web harness
odin test odin/ui
cd odin/webtest && npm install && npm start   # http://localhost:5173
```

Docs: [`odin/README.md`](odin/README.md) ·
[`odin/ARCHITECTURE.md`](odin/ARCHITECTURE.md) ·
[`odin/PORTING.md`](odin/PORTING.md) (Go→Odin map) ·
[`odin/STATUS.md`](odin/STATUS.md) (progress) ·
[`odin/RESTRUCTURE.md`](odin/RESTRUCTURE.md) (parallel layout) ·
[`odin/TUTORIAL.md`](odin/TUTORIAL.md) (intro + first PC app) ·
[`odin/CLEANUP.md`](odin/CLEANUP.md) (Go phase-out inventory).

## History

This repo began as a fork of [egoist/mygo](https://github.com/egoist/mygo)
("Desktop apps in Go, with native UI or a web frontend") — see the
preserved original at [`reference/go/README.md`](reference/go/README.md).
The Odin port replaces the Go runtime piece by piece; finished languages
are **Odin + TypeScript (webtest only) + Zig (tiny native modules) + C
(FFI) + Java/XML/Gradle (Android)**. Go remains only as the frozen
reference described above.

## License

MIT — see [LICENSE](LICENSE).
