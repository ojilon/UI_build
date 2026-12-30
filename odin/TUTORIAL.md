# Tutorial — the initial port, the Odin code, and your first PC app

A short orientation for someone new to this repo. This branch
(`port/gpu-painter`) starts with this intro; the actual next port exercise
(the GPU painter behind the render-command list) follows.

## 1. How the initial port happened (the 30-second history)

This repo started as a Go desktop-UI framework (MyGo, forked from
`egoist/mygo`). The AI port kept the Go tree as **frozen history** under
`reference/go/` and built the active implementation in `odin/` from scratch
in small steps:

| Step (git history) | What was ported |
|---|---|
| `a613634b` | Platform-neutral core (`uib/` then): types, signals, widgets, flex layout, render commands, events |
| `e4cdfd8e` | Win32 window + GDI painter (`core:sys/windows`), counter and hello examples |
| `13791b47` | TypeScript web test harness + `scene_dump` example (scene JSON parity) |
| `96e27d81` | C ABI (`ffi/`), Zig native module, Android skeleton |
| `6ded2687` → `b8f909cb` | Docs, build script, CI, plus Odin compiler fixes (explicit generic types, named update procs, system-proc contexts) |
| `83f792f0` → `9e452a23` | Cleanup: Rust/Bun/Go CI deleted, Go quarantined under `reference/go/` |
| `e5e97b23` → `585711aa` | Restructure: `odin/` now mirrors `reference/go/` folder-for-folder |

So the porting rule today is simple: **replace `reference/go/` with `odin/`**
to find the matching Odin code; if the Odin folder is missing, that piece is
not ported yet. `odin/PORTING.md` has the feature-level checklist and
`odin/RESTRUCTURE.md` the move log.

## 2. Read the Odin code in this order

| File | What to look for |
|---|---|
| `odin/examples/counter-native/main_windows.odin` | A complete app: `State` struct, `view` proc, handlers, `main` |
| `odin/ui/signal.odin` | `Signal($T)` — typed state cells (`signal_new/get/set/update`) |
| `odin/ui/widget.odin` | One `Widget` struct + builders (`column/row/text/button/...`) + style setters |
| `odin/ui/app.odin` | `App`, `Window_Options`, `rebuild` (per-frame arena, stable widget ids) |
| `odin/ui/layout.odin` | `layout_app`: measure bottom-up, arrange top-down (flex) |
| `odin/ui/render.odin` | `build_commands`: widget tree → flat `Render_Command` list + `write_scene_json` |
| `odin/ui/events.odin` | `dispatch_pointer_move/press` and `dispatch_key`: hit testing and input |
| `odin/internal/platform/window_windows.odin` | Win32 window, message loop, `WM_PAINT` → GDI painting of the command list |
| `odin/ui/ui_test.odin` | Headless tests that assert the exact layout numbers and commands |

The key architectural idea: **views build widget trees; backends only see
flat render commands**. That is why the same view can be unit-tested
headlessly, replayed in `odin/webtest/`, and painted in a native Windows
window.

Every click follows the same loop:

```
native message (WM_LBUTTONDOWN)
  → platform translates to ui.dispatch_pointer_press(app, point)
  → hit test finds widget → calls your (handler, user_data)
  → handler changes state (a Signal or a field in your State struct)
  → refresh: ui.rebuild(app) → ui.layout_app(app, size) → ui.build_commands(app)
  → backend paints app.commands
```

## 3. Make your first PC app (5 minutes)

Create `odin/examples/my-first-app/main_windows.odin`:

```odin
#+build windows
package main

import "core:fmt"
import "core:strings"

import ui "../../ui"
import platform "../../internal/platform"

State :: struct {
	app: ^ui.App,
	clicks: int,
}

bump :: proc(data: rawptr) {
	s := (^State)(data)
	s.clicks += 1
}

quit :: proc(data: rawptr) {
	ui.quit_app((^State)(data).app)
}

view :: proc(app: ^ui.App) {
	s := (^State)(app.user_data)

	root := ui.column()
	ui.set_align(root, .Center)
	ui.set_justify(root, .Center)
	ui.set_gap(root, 12)
	ui.set_padding_all(root, 20)

	title := ui.text("My first Odin app")
	ui.set_font_size(title, 20)
	ui.set_font_weight(title, .Bold)
	ui.add_child(root, title)

	// fmt.tprintf uses temp storage; clone into the arena so the
	// widget text survives this rebuild.
	sub := ui.text(strings.clone(fmt.tprintf("Clicked %d time(s).", s.clicks)))
	ui.add_child(root, sub)

	row := ui.row()
	ui.set_gap(row, 8)
	ui.set_on_click(ui.primary_button("Click me"), bump, s)
	ui.set_on_click(ui.button("Quit"), quit, s)
	ui.add_child(root, row)

	app.root = root
}

main :: proc() {
	state := new(State)
	app := ui.create_app(
		ui.Window_Options{title = "My First App", width = 420, height = 220},
		view,
		state,
	)
	state.app = app

	if err := platform.run_window(app); err != .None {
		fmt.eprintf("uibuild: %s\n", platform.error_string(err))
	}
}
```

Also add `odin/examples/my-first-app/main_other.odin` so `odin check` on
Linux/macOS sees a clean stub instead of an empty package:

```odin
#+build !windows
package main
main :: proc() {}
```

Build and run it on Windows:

```sh
odin run odin/examples/my-first-app
# or:
odin build odin/examples/my-first-app -out:my-first-app.exe
.\my-first-app.exe
```

To use a signal instead of a plain `int` field (as the counter does), store
`count: ^ui.Signal(int)` in `State`, write a named `inc_int :: proc(v: int) -> int { return v + 1 }`,
and in the handler call `ui.signal_update(int, (^State)(data).count, inc_int)`.

## 4. Four Odin rules that trip people up here

1. **No closures.** Handlers are `(proc(data: rawptr), user_data)` pairs. Keep
   app state in a struct and pass its pointer as `user_data`.
2. **Signals need explicit type arguments** at call sites:
   `ui.signal_get(int, s.count)`, `ui.signal_set(int, s.count, 0)`.
3. **`signal_update` needs a named proc** (`inc_int`), not an inline literal —
   Odin cannot infer the generic type through an inline lambda here.
4. **Arena allocator for widget text.** `rebuild` resets a per-frame arena and
   installs it as `context.allocator`, so `ui.text(...)` allocations are
   automatic — but `fmt.tprintf` returns temp storage, so wrap it in
   `strings.clone(...)`.

## 5. Test without a window (any OS)

```sh
odin check odin/ui -no-entry-point
odin test odin/ui
odin run odin/examples/scene-dump > scene-generated.json
cd odin/webtest && npm test
```

`odin test odin/ui` checks layout numbers, clicks, keys, text editing and
scene JSON headlessly; `odin/webtest` mirrors those same numbers in
TypeScript. Both are contracts: if you change layout, both sides must agree.

## 6. What we do next on this branch

Go reference `reference/go/internal/gpu/` has the GPU/surface renderer;
`odin/internal/platform/window_windows.odin` currently paints the flat
command list with GDI. The next port exercise adds a GPU painter behind
that **same command list** (Direct2D first) so app code does not change.
See `odin/STATUS.md` "Next steps" and `odin/PORTING.md` for the full map.
