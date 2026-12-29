#+build windows
package main

// Counter: the Odin port of examples/counter-native from the Go tree.
// A native window (no webview) with a signal-driven count, three buttons,
// and ↑/↓ shortcuts. Build & run on Windows:
//
//	odin run odin/examples/counter
//	odin build odin/examples/counter -out:counter.exe

import "core:fmt"
import "core:strings"

import uib "../../uib"
import platform "../../platform_windows"

// Named update procs (not inline literals): Odin infers Signal($T) from a
// concrete proc type, which keeps signal_update calls simple.
inc_int :: proc(v: int) -> int { return v + 1 }
dec_int :: proc(v: int) -> int { return v - 1 }

State :: struct {
	count: ^uib.Signal(int),
}

inc :: proc(data: rawptr) {
	uib.signal_update(int, (^State)(data).count, inc_int)
}

dec :: proc(data: rawptr) {
	uib.signal_update(int, (^State)(data).count, dec_int)
}

reset :: proc(data: rawptr) {
	uib.signal_set(int, (^State)(data).count, 0)
}

view :: proc(app: ^uib.App) {
	s := (^State)(app.user_data)
	n := uib.signal_get(int, s.count)

	root := uib.column()
	uib.set_align(root, .Center)
	uib.set_justify(root, .Center)
	uib.set_gap(root, 16)

	// Clone the formatted number into the arena allocator: tprintf lives
	// in temp storage, widget text must outlive the rebuild.
	big := uib.text(strings.clone(fmt.tprintf("%d", n)))
	uib.set_font_size(big, 56)
	uib.set_font_weight(big, .Bold)
	uib.add_child(root, big)

	row := uib.row()
	uib.set_gap(row, 8)

	dec_btn := uib.set_size(uib.button("−"), 44, 44)
	uib.set_on_click(dec_btn, dec, s)
	uib.add_child(row, dec_btn)

	reset_btn := uib.button("Reset")
	uib.set_height(reset_btn, 44)
	uib.set_disabled(reset_btn, n == 0)
	uib.set_on_click(reset_btn, reset, s)
	uib.add_child(row, reset_btn)

	inc_btn := uib.set_size(uib.primary_button("+"), 44, 44)
	uib.set_on_click(inc_btn, inc, s)
	uib.add_child(row, inc_btn)

	uib.add_child(root, row)

	caption := uib.text("↑ and ↓ count too")
	uib.set_font_size(caption, 12)
	uib.set_foreground(caption, uib.default_theme().text_muted)
	uib.add_child(root, caption)

	app.root = root
}

main :: proc() {
	state := new(State)
	state.count = uib.signal_new(int, 0)

	app := uib.create_app(
		uib.Window_Options{title = "Counter", width = 360, height = 260},
		view,
		state,
	)
	uib.add_shortcut(app, .Up, inc, state)
	uib.add_shortcut(app, .Down, dec, state)

	if err := platform.run_window(app); err != .None {
		fmt.eprintf("uibuild: %s\n", platform.error_string(err))
	}
}
