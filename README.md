<p align="center">
  <strong style="font-size: 40px">uibuild</strong><br/>
  Desktop apps in Odin, with a native UI drawn by the framework itself — Windows first.
</p>

---

**This repository is now Odin-primary.** The active implementation is
[`odin/`](odin/README.md): a clean Odin port of the MyGo framework that
used to live here. The original Go implementation is preserved, frozen,
under [`reference/go/`](reference/README.md) — kept for study and for
porting the remaining pieces, but no longer built by CI. Start with the
Odin docs; read the Go tree only when porting something it already does.

## The Odin port

- **`odin/uib/`** — platform-neutral core: signals, widgets, flex layout,
  render commands, events. Same view logic on every backend.
- **`odin/platform_windows/`** — Win32 window backend over
  `core:sys/windows` with a GDI painter (no webview required; GPU next).
- **`odin/examples/counter`** — the counter (signal, buttons, ↑/↓ keys),
  plus `hello_window` and a headless `scene_dump`.
- **`odin/webtest/`** — TypeScript harness replaying the same render
  commands in a browser, so the UI can be tested on any OS.
- **`odin/ffi/` + `odin/native_zig/`** — C ABI and a tiny Zig native
  module (the isolated-Zig slot; Rust is gone).
- **`odin/android/java_xml_odin_jni/`** — Android skeleton in Android
  Scaffold Studio shape (Java + XML + Odin JNI + Gradle).

```powershell
# Windows quick start (Odin dev-2026-12a on PATH)
odin\scripts\build-windows.ps1
.\counter.exe
```

```sh
# Any OS: core tests, and the web harness
odin test odin/uib
cd odin/webtest && npm install && npm start   # http://localhost:5173
```

Docs: [`odin/README.md`](odin/README.md) ·
[`odin/ARCHITECTURE.md`](odin/ARCHITECTURE.md) ·
[`odin/PORTING.md`](odin/PORTING.md) (Go→Odin map) ·
[`odin/STATUS.md`](odin/STATUS.md) (progress) ·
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
