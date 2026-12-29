#+build windows
package main

// Hello Window: the smallest native-window app in the Odin port.
// One text, one counter button, one Quit button. Build & run:
//
//	odin run odin/examples/hello_window

import "core:fmt"
import "core:strings"

import uib "../../uib"
import platform "../../platform_windows"

State :: struct {
	app: ^uib.App,
	clicks: int,
}

bump :: proc(data: rawptr) {
	s := (^State)(data)
	s.clicks += 1
}

quit :: proc(data: rawptr) {
	uib.quit_app((^State)(data).app)
}

view :: proc(app: ^uib.App) {
	s := (^State)(app.user_data)

	root := uib.column()
	uib.set_align(root, .Center)
	uib.set_justify(root, .Center)
	uib.set_gap(root, 12)
	uib.set_padding_all(root, 20)

	title := uib.text("Hello from Odin native UI")
	uib.set_font_size(title, 20)
	uib.set_font_weight(title, .Bold)
	uib.add_child(root, title)

	sub := uib.text(strings.clone(fmt.tprintf("Clicked %d time(s). No webview involved.", s.clicks)))
	uib.add_child(root, sub)

	row := uib.row()
	uib.set_gap(row, 8)
	click_btn := uib.primary_button("Click me")
	uib.set_on_click(click_btn, bump, s)
	uib.add_child(row, click_btn)
	quit_btn := uib.button("Quit")
	uib.set_on_click(quit_btn, quit, s)
	uib.add_child(row, quit_btn)
	uib.add_child(root, row)

	app.root = root
}

main :: proc() {
	state := new(State)
	app := uib.create_app(
		uib.Window_Options{title = "Hello Window", width = 420, height = 220},
		view,
		state,
	)
	state.app = app

	if err := platform.run_window(app); err != .None {
		fmt.eprintf("uibuild: %s\n", platform.error_string(err))
	}
}
