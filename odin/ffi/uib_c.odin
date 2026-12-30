package uibuild_ffi

// C ABI exports for hosts: C, Zig (native modules) and Java (JNI, see
// ../android). Build as a shared library:
//
//	odin build odin/ffi -build-mode:shared -out:libuibuild
//
// The counter view here mirrors examples/counter-native and examples/scene-dump
// exactly (same layout numbers, parity-tested in ui_test.odin and
// webtest/src/scene.test.ts). One cached app is reused; calls are not
// thread-safe in this v1 demo surface — hosts serialise, as Android's
// main thread and JNI dispatch naturally do.

import "base:runtime"

import "core:fmt"
import "core:strings"

import ui "../ui"

@(export)
uibuild_version :: proc "c" () -> cstring {
	return "0.1.0"
}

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

g_state: State
g_app: ^ui.App

ensure_app :: proc() -> (^ui.App, ^State) {
	if g_app == nil {
		g_state.count = ui.signal_new(int, 0)
		g_app = ui.create_app(
			ui.Window_Options{title = "Counter", width = 360, height = 260},
			view,
			&g_state,
		)
	}
	return g_app, &g_state
}

layout_for_count :: proc(app: ^ui.App, state: ^State, count: int) {
	ui.signal_set(int, state.count, count)
	ui.rebuild(app)
	ui.layout_app(app, ui.Size{w = 360, h = 260})
	ui.build_commands(app)
}

@(export)
uibuild_counter_scene_json :: proc "c" (count: i32, buf: [^]u8, buf_cap: i32) -> i32 {
	context = runtime.default_context()
	app, state := ensure_app()
	layout_for_count(app, state, int(count))

	json := ui.write_scene_json(app)
	defer delete(json)
	if buf == nil || buf_cap <= i32(len(json)) {
		return -1
	}
	for i in 0 ..< len(json) {
		buf[i] = json[i]
	}
	buf[len(json)] = 0
	return i32(len(json))
}

// Action codes shared with uib.h and the Android NativeBridge.
ACTION_NONE :: 0
ACTION_DEC :: 1
ACTION_RESET :: 2
ACTION_INC :: 3

@(export)
uibuild_counter_hit :: proc "c" (count: i32, x: f32, y: f32) -> i32 {
	context = runtime.default_context()
	app, state := ensure_app()
	layout_for_count(app, state, int(count))

	hit := ui.widget_at_point(app.root, ui.Point{x = x, y = y})
	if hit == nil || hit.kind != .Button {
		return ACTION_NONE
	}
	switch hit.text {
	case "−":
		return ACTION_DEC
	case "Reset":
		return ACTION_RESET
	case "+":
		return ACTION_INC
	}
	return ACTION_NONE
}
