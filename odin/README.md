# uibuild (Odin port) — PC-first native UI library experiment

A clean Odin-first port of the MyGo/egoist UI framework in this repo,
prioritising a **mature, buildable PC/desktop UI library in pure Odin**
with a **web test harness** for testing anywhere. The Go original is
preserved as the frozen reference under `../reference/go/`; the Odin tree
in this folder mirrors it folder-for-folder (see [PORTING.md](PORTING.md)).
Languages in the finished port: **Odin + TypeScript + Zig + C + Java** —
no Rust, and the Go runtime leaves once each piece's Odin replacement is
solid.

## The idea in one paragraph

You write a *view* (a procedure that builds a widget tree from signals).
The platform-neutral core lays the tree out (flex row/column) and lowers
it to a flat list of **render commands** (clear / rect / rounded rect /
text / line). Backends paint that list: **Win32 + GDI today** (no webview
required — the window opens at once), Canvas2D in the TypeScript harness,
Android Canvas later. The same view is therefore unit-testable headlessly
(`odin test`), previewable in a browser, and shippable as a native
Windows app.

## How the parallel structure works

`odin/` mirrors `reference/go/` folder-for-folder. The rule is simply:

> Replace the prefix `reference/go/` with `odin/` to go from the Go
> reference to the matching Odin code. If the Odin folder does not exist
> yet, that piece has not been ported.

Examples: Go `ui/` ↔ Odin `ui/`, Go `examples/counter-native/` ↔ Odin
`examples/counter-native/`, Go `internal/mobile/android/` ↔ Odin
`internal/mobile/android/`. A few Odin-only extras have no Go twin
(`webtest/`, `scripts/`, these docs); they stay at the Odin root and are
listed below. No Go code is moved or deleted — `reference/go/` is frozen.
[`RESTRUCTURE.md`](RESTRUCTURE.md) records the before/after move log.

## Layout

| Go reference (`reference/go/…`) | Odin (`odin/…`) | What |
|---|---|---|
| `ui/` | `ui/` | Core library: types, signals, widgets, flex layout, render commands, scene JSON, events (`package ui`) |
| `internal/platform/`, `internal/windows/` | `internal/platform/` | Win32 backend over `core:sys/windows`: window, message loop, double-buffered GDI painter (plus non-Windows stub) |
| `examples/counter-native/` | `examples/counter-native/` | The counter: signal, buttons, ↑/↓ shortcuts |
| `examples/hello/` | `examples/hello/` | Smallest useful native window app (native-window variant of Go's `hello`) |
| — | `examples/scene-dump/` | Odin-only headless tool: prints the counter's scene JSON (regenerates `webtest/scene.json`) |
| `ffi/` | `ffi/` | C ABI (`uib.h` + Odin exports) for C/Zig/Java hosts |
| `native/` (incl. `internal/roundtrip/zig/`) | `native/zig/` | Tiny Zig native module (the allowed-isolated-Zig piece) |
| `internal/mobile/android/` | `internal/mobile/android/` | Android skeleton in Android Scaffold Studio shape (`java_xml_odin_jni`: Java + XML + Odin JNI + Gradle; no Kotlin) |
| — | `webtest/` | Odin-only TypeScript harness: replays/operates the same UI in a browser (Canvas), typed IPC client stub |
| — | `scripts/` | Odin-only local build helper (`build-windows.ps1`) |

Beginner intro + app tutorial: [TUTORIAL.md](TUTORIAL.md) ·
Design notes: [ARCHITECTURE.md](ARCHITECTURE.md) ·
Go↔Odin path + feature map: [PORTING.md](PORTING.md) ·
Restructure note: [RESTRUCTURE.md](RESTRUCTURE.md) ·
Progress: [STATUS.md](STATUS.md)

## Quick start (Windows — the primary target)

Prereq: [Odin](https://odin-lang.org/) `dev-2026-12a` or newer on PATH
(releases: <https://github.com/odin-lang/Odin/releases>).

```sh
# Run the counter
odin run odin/examples/counter-native

# ...or build a standalone .exe
odin build odin/examples/counter-native -out:counter.exe
.\counter.exe

# Run the smallest window app
odin run odin/examples/hello

# Core library tests (headless, no window needed)
odin test odin/ui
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
odin run odin/examples/scene-dump > odin/webtest/scene.json
```

## Writing an app (30 seconds)

Signals hold state; the view rebuilds after each input event; handlers are
`(proc, user_data)` pairs (Odin has no closures — keep state in a struct):

```odin
package main

import "core:fmt"
import "core:strings"

import ui "../../ui"
import platform "../../internal/platform"

State :: struct { count: ^ui.Signal(int) }

inc_count :: proc(v: int) -> int { return v + 1 }

inc :: proc(data: rawptr) {
	ui.signal_update(int, (^State)(data).count, inc_count)
}

view :: proc(app: ^ui.App) {
	s := (^State)(app.user_data)
	root := ui.column()
	ui.set_align(root, .Center)
	ui.set_justify(root, .Center)
	ui.set_gap(root, 16)
	ui.add_child(root, ui.text(strings.clone(fmt.tprintf("%d", ui.signal_get(int, s.count)))))
	btn := ui.primary_button("Increment")
	ui.set_on_click(btn, inc, s)
	ui.add_child(root, btn)
	app.root = root
}

main :: proc() {
	state := new(State)
	state.count = ui.signal_new(int, 0)
	app := ui.create_app(ui.Window_Options{title = "Counter", width = 360, height = 260}, view, state)
	platform.run_window(app) // blocks until the window closes
}
```

Full example: [`examples/counter-native/main_windows.odin`](examples/counter-native/main_windows.odin).
Beginner notes baked into the sources: every file opens with *why*, and
`ui/widget.odin` documents builders/setters. Text built with
`fmt.tprintf` must be `strings.clone`d into the arena (see the counter).

## Status

Milestone 1 (restructured to mirror the Go tree): core library + tests,
Win32 native window, counter/hello examples, web harness with parity
tests, C/Zig FFI and Android skeleton, CI on `windows-latest` +
`ubuntu-latest`. See [STATUS.md](STATUS.md) for the honest checklist,
including what is *not* done yet (GPU backend, Linux/macOS windows, APK
build) and next steps.
