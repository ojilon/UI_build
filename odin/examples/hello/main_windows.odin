#+build windows
package main

// Hello Window: the smallest native-window app in the Odin port.
// One text, one counter button, one Quit button. Build & run:
//
//	odin run odin/examples/hello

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

	title := ui.text("Hello from Odin native UI")
	ui.set_font_size(title, 20)
	ui.set_font_weight(title, .Bold)
	ui.add_child(root, title)

	sub := ui.text(strings.clone(fmt.tprintf("Clicked %d time(s). No webview involved.", s.clicks)))
	ui.add_child(root, sub)

	row := ui.row()
	ui.set_gap(row, 8)
	click_btn := ui.primary_button("Click me")
	ui.set_on_click(click_btn, bump, s)
	ui.add_child(row, click_btn)
	quit_btn := ui.button("Quit")
	ui.set_on_click(quit_btn, quit, s)
	ui.add_child(row, quit_btn)
	ui.add_child(root, row)

	app.root = root
}

main :: proc() {
	state := new(State)
	app := ui.create_app(
		ui.Window_Options{title = "Hello Window", width = 420, height = 220},
		view,
		state,
	)
	state.app = app

	if err := platform.run_window(app); err != .None {
		fmt.eprintf("uibuild: %s\n", platform.error_string(err))
	}
}
