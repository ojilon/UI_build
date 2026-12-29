# uibuild (Odin port) — PC-first native UI library experiment

A clean Odin-first port of the MyGo/egoist UI framework in this repo,
prioritising a **mature, buildable PC/desktop UI library in pure Odin**
with a **web test harness** for testing anywhere. The Go tree at the repo
root stays untouched as the reference implementation (see
[PORTING.md](PORTING.md)); everything new lives here. Languages in the
finished port: **Odin + TypeScript + Zig + C + Java** — no Rust, and the
Go runtime leaves once each piece's Odin replacement is solid.

## The idea in one paragraph

You write a *view* (a procedure that builds a widget tree from signals).
The platform-neutral core lays the tree out (flex row/column) and lowers
it to a flat list of **render commands** (clear / rect / rounded rect /
text / line). Backends paint that list: **Win32 + GDI today** (no webview
required — the window opens at once), Canvas2D in the TypeScript harness,
Android Canvas later. The same view is therefore unit-testable headlessly
(`odin test`), previewable in a browser, and shippable as a native
Windows app.

## Layout

| Path | What |
|---|---|
| `uib/` | Core library: types, signals, widgets, flex layout, render commands, scene JSON, events (`package uib`) |
| `platform_windows/` | Win32 backend over `core:sys/windows`: window, message loop, double-buffered GDI painter |
| `examples/counter/` | The counter (port of MyGo's `counter-native`): signal, buttons, ↑/↓ shortcuts |
| `examples/hello_window/` | Smallest useful native window app |
| `examples/scene_dump/` | Headless: prints the counter's scene JSON (regenerates `webtest/scene.json`) |
| `webtest/` | TypeScript harness: replays/operates the same UI in a browser (Canvas), typed IPC client stub |
| `ffi/` | C ABI (`uib.h` + Odin exports) for C/Zig/Java hosts |
| `native_zig/` | Tiny Zig native module (the allowed-isolated-Zig piece) |
| `android/java_xml_odin_jni/` | Android skeleton in Android Scaffold Studio shape (Java + XML + Odin JNI + Gradle) |

Design notes: [ARCHITECTURE.md](ARCHITECTURE.md) ·
Port map from the Go tree: [PORTING.md](PORTING.md) ·
Progress: [STATUS.md](STATUS.md)

## Quick start (Windows — the primary target)

Prereq: [Odin](https://odin-lang.org/) `dev-2026-12a` or newer on PATH
(releases: <https://github.com/odin-lang/Odin/releases>).

```sh
# Run the counter
odin run odin/examples/counter

# ...or build a standalone .exe
odin build odin/examples/counter -out:counter.exe
.\counter.exe

# Run the smallest window app
odin run odin/examples/hello_window

# Core library tests (headless, no window needed)
odin test odin/uib
```

Or use the convenience script (checks, tests, builds both examples):

```powershell
odin\scripts\build-windows.ps1
```

## Quick start (any OS — web test harness)

You don't need Windows to evaluate the UI: the harness replays the exact
render commands Odin produces, with working buttons/keys/text editing.

```sh
cd odin/webtest
npm install
npm test        # typecheck + build + parity tests
npm start       # dev server on http://localhost:5173
```

To regenerate `scene.json` from the real Odin layout engine (any OS):

```sh
odin run odin/examples/scene_dump > odin/webtest/scene.json
```

## Writing an app (30 seconds)

Signals hold state; the view rebuilds after each input event; handlers are
`(proc, user_data)` pairs (Odin has no closures — keep state in a struct):

```odin
package main

import uib "../../uib"
import platform "../../platform_windows"

State :: struct { count: ^uib.Signal(int) }

inc :: proc(data: rawptr) {
	uib.signal_update((^State)(data).count, proc(v: int) -> int { return v + 1 })
}

view :: proc(app: ^uib.App) {
	s := (^State)(app.user_data)
	root := uib.column()
	uib.set_align(root, .Center)
	uib.set_justify(root, .Center)
	uib.set_gap(root, 16)
	uib.add_child(root, uib.text(strings.clone(fmt.tprintf("%d", uib.signal_get(s.count)))))
	btn := uib.primary_button("Increment")
	uib.set_on_click(btn, inc, s)
	uib.add_child(root, btn)
	app.root = root
}

main :: proc() {
	state := new(State)
	state.count = uib.signal_new(int, 0)
	app := uib.create_app(uib.Window_Options{title = "Counter", width = 360, height = 260}, view, state)
	platform.run_window(app) // blocks until the window closes
}
```

Full example: [`examples/counter/main_windows.odin`](examples/counter/main_windows.odin).
Beginner notes baked into the sources: every file opens with *why*, and
`uib/widget.odin` documents builders/setters. Text built with
`fmt.tprintf` must be `strings.clone`d into the arena (see the counter).

## Status

Milestone 1 (this tree): core library + tests, Win32 native window,
counter/hello examples, web harness with parity tests, C/Zig FFI and
Android skeleton, CI on `windows-latest` + `ubuntu-latest`. See
[STATUS.md](STATUS.md) for the honest checklist, including what is *not*
done yet (GPU backend, Linux/macOS windows, APK build) and next steps.
