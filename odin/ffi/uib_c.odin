package uibuild_ffi

// C ABI exports for hosts: C, Zig (native modules) and Java (JNI, see
// ../android). Build as a shared library:
//
//	odin build odin/ffi -build-mode:shared -out:libuibuild
//
// The counter view here mirrors examples/counter and examples/scene_dump
// exactly (same layout numbers, parity-tested in uib_test.odin and
// webtest/src/scene.test.ts). One cached app is reused; calls are not
// thread-safe in this v1 demo surface — hosts serialise, as Android's
// main thread and JNI dispatch naturally do.

import "base:runtime"

import "core:fmt"
import "core:strings"

import uib "../uib"

@(export)
uibuild_version :: proc "c" () -> cstring {
	return "0.1.0"
}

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

g_state: State
g_app: ^uib.App

ensure_app :: proc() -> (^uib.App, ^State) {
	if g_app == nil {
		g_state.count = uib.signal_new(int, 0)
		g_app = uib.create_app(
			uib.Window_Options{title = "Counter", width = 360, height = 260},
			view,
			&g_state,
		)
	}
	return g_app, &g_state
}

layout_for_count :: proc(app: ^uib.App, state: ^State, count: int) {
	uib.signal_set(int, state.count, count)
	uib.rebuild(app)
	uib.layout_app(app, uib.Size{w = 360, h = 260})
	uib.build_commands(app)
}

@(export)
uibuild_counter_scene_json :: proc "c" (count: i32, buf: [^]u8, buf_cap: i32) -> i32 {
	context = runtime.default_context()
	app, state := ensure_app()
	layout_for_count(app, state, int(count))

	json := uib.write_scene_json(app)
	defer delete(json)
	if buf == nil || buf_cap <= int(i32(len(json))) {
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

	hit := uib.widget_at_point(app.root, uib.Point{x = x, y = y})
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
