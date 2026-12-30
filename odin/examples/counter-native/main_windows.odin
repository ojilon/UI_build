#+build windows
package main

// Counter: the Odin port of examples/counter-native from the Go tree.
// A native window (no webview) with a signal-driven count, three buttons,
// and ↑/↓ shortcuts. Build & run on Windows:
//
//	odin run odin/examples/counter-native
//	odin build odin/examples/counter-native -out:counter.exe

import "core:fmt"
import "core:strings"

import ui "../../ui"
import platform "../../internal/platform"

// Named update procs (not inline literals): Odin infers Signal($T) from a
// concrete proc type, which keeps signal_update calls simple.
inc_int :: proc(v: int) -> int { return v + 1 }
dec_int :: proc(v: int) -> int { return v - 1 }

State :: struct {
	count: ^ui.Signal(int),
}

inc :: proc(data: rawptr) {
	ui.signal_update(int, (^State)(data).count, inc_int)
}

dec :: proc(data: rawptr) {
	ui.signal_update(int, (^State)(data).count, dec_int)
}

reset :: proc(data: rawptr) {
	ui.signal_set(int, (^State)(data).count, 0)
}

view :: proc(app: ^ui.App) {
	s := (^State)(app.user_data)
	n := ui.signal_get(int, s.count)

	root := ui.column()
	ui.set_align(root, .Center)
	ui.set_justify(root, .Center)
	ui.set_gap(root, 16)

	// Clone the formatted number into the arena allocator: tprintf lives
	// in temp storage, widget text must outlive the rebuild.
	big := ui.text(strings.clone(fmt.tprintf("%d", n)))
	ui.set_font_size(big, 56)
	ui.set_font_weight(big, .Bold)
	ui.add_child(root, big)

	row := ui.row()
	ui.set_gap(row, 8)

	dec_btn := ui.set_size(ui.button("−"), 44, 44)
	ui.set_on_click(dec_btn, dec, s)
	ui.add_child(row, dec_btn)

	reset_btn := ui.button("Reset")
	ui.set_height(reset_btn, 44)
	ui.set_disabled(reset_btn, n == 0)
	ui.set_on_click(reset_btn, reset, s)
	ui.add_child(row, reset_btn)

	inc_btn := ui.set_size(ui.primary_button("+"), 44, 44)
	ui.set_on_click(inc_btn, inc, s)
	ui.add_child(row, inc_btn)

	ui.add_child(root, row)

	caption := ui.text("↑ and ↓ count too")
	ui.set_font_size(caption, 12)
	ui.set_foreground(caption, ui.default_theme().text_muted)
	ui.add_child(root, caption)

	app.root = root
}

main :: proc() {
	state := new(State)
	state.count = ui.signal_new(int, 0)

	app := ui.create_app(
		ui.Window_Options{title = "Counter", width = 360, height = 260},
		view,
		state,
	)
	ui.add_shortcut(app, .Up, inc, state)
	ui.add_shortcut(app, .Down, dec, state)

	if err := platform.run_window(app); err != .None {
		fmt.eprintf("uibuild: %s\n", platform.error_string(err))
	}
}
