package ui

import "core:fmt"
import "core:strings"
import "core:testing"

// These tests are the headless equivalent of MyGo's ui.Tester: they build
// the same counter view as examples/counter-native, lay it out at a fixed window
// size, then click buttons and press keys exactly where a user would.
// Run with: odin test odin/ui

// Named update procs (not inline literals): Odin infers Signal($T) from a
// concrete proc type, which keeps signal_update calls simple.
inc_int :: proc(v: int) -> int { return v + 1 }
dec_int :: proc(v: int) -> int { return v - 1 }

Counter_State :: struct {
	count: ^Signal(int),
}

counter_inc :: proc(data: rawptr) {
	s := (^Counter_State)(data)
	signal_update(int, s.count, inc_int)
}

counter_dec :: proc(data: rawptr) {
	s := (^Counter_State)(data)
	signal_update(int, s.count, dec_int)
}

counter_reset :: proc(data: rawptr) {
	s := (^Counter_State)(data)
	signal_set(int, s.count, 0)
}

// counter_view ports examples/counter-native from the Go tree.
counter_view :: proc(app: ^App) {
	s := (^Counter_State)(app.user_data)
	n := signal_get(int, s.count)

	root := column()
	set_align(root, .Center)
	set_justify(root, .Center)
	set_gap(root, 16)

	big := text(strings.clone(fmt.tprintf("%d", n)))
	set_font_size(big, 56)
	set_font_weight(big, .Bold)
	add_child(root, big)

	row := row()
	set_gap(row, 8)

	dec_btn := set_size(button("−"), 44, 44)
	set_on_click(dec_btn, counter_dec, s)
	add_child(row, dec_btn)

	reset_btn := button("Reset")
	set_height(reset_btn, 44)
	set_disabled(reset_btn, n == 0)
	set_on_click(reset_btn, counter_reset, s)
	add_child(row, reset_btn)

	inc_btn := set_size(primary_button("+"), 44, 44)
	set_on_click(inc_btn, counter_inc, s)
	add_child(row, inc_btn)

	add_child(root, row)

	caption := text("↑ and ↓ count too")
	set_font_size(caption, 12)
	set_foreground(caption, default_theme().text_muted)
	add_child(root, caption)

	app.root = root
}

make_counter_app :: proc() -> (^App, ^Counter_State) {
	state := new(Counter_State)
	state.count = signal_new(int, 0)
	app := create_app(Window_Options{title = "Counter", width = 360, height = 260}, counter_view, state)
	add_shortcut(app, .Up, counter_inc, state)
	add_shortcut(app, .Down, counter_dec, state)
	rebuild(app)
	layout_app(app, Size{w = 360, h = 260})
	build_commands(app)
	return app, state
}

// press simulates one full platform turn: dispatch, then rebuild+layout.
press :: proc(app: ^App, p: Point) -> bool {
	handled := dispatch_pointer_press(app, p)
	if handled {
		rebuild(app)
		layout_app(app, app.window_size)
		build_commands(app)
	}
	return handled
}

key_turn :: proc(app: ^App, key: Key, ch: rune = 0) -> bool {
	handled := dispatch_key(app, key, ch)
	if handled {
		rebuild(app)
		layout_app(app, app.window_size)
		build_commands(app)
	}
	return handled
}

find_button_by_text :: proc(w: ^Widget, label: string) -> ^Widget {
	if w == nil {
		return nil
	}
	if w.kind == .Button && w.text == label {
		return w
	}
	for child in w.children {
		if found := find_button_by_text(child, label); found != nil {
			return found
		}
	}
	return nil
}

center_of :: proc(r: Rect) -> Point {
	return Point{x = r.x + r.w / 2, y = r.y + r.h / 2}
}

count_text_shown :: proc(app: ^App) -> string {
	for cmd in app.commands {
		if cmd.kind == .Text && cmd.font_size == 56 {
			return cmd.text
		}
	}
	return ""
}

expect_near :: proc(t: ^testing.T, got, want: f32, what: string) {
	d := got - want
	if d < 0 {
		d = -d
	}
	testing.expect(t, d < 0.6, fmt.tprintf("%s: got %v want %v", what, got, want))
}

@(test)
test_signal_get_set_update :: proc(t: ^testing.T) {
	n := signal_new(int, 0)
	defer free(n)
	testing.expect(t, signal_get(int, n) == 0)
	signal_update(int, n, inc_int)
	signal_update(int, n, inc_int)
	testing.expect(t, signal_get(int, n) == 2)
	signal_set(int, n, 7)
	testing.expect(t, signal_get(int, n) == 7)
}

@(test)
test_counter_layout :: proc(t: ^testing.T) {
	app, state := make_counter_app()
	defer destroy_app(app)
	defer free(state)
	defer free(state.count)

	// Column is centred: total content height is
	// 72.8 (big text) + 16 + 44 (row) + 16 + 15.6 (caption) = 164.4.
	inc := find_button_by_text(app.root, "+")
	testing.expect(t, inc != nil)
	expect_near(t, inc.frame.y, 136.6, "increment button y")
	expect_near(t, inc.frame.x, 223.3, "increment button x")
	expect_near(t, inc.frame.w, 44, "increment button w")

	big := app.root.children[0]
	expect_near(t, big.frame.x, 163.2, "big text x (centred)")
	expect_near(t, big.frame.y, 47.8, "big text y (justify centre)")
	testing.expect(t, count_text_shown(app) == "0")
}

@(test)
test_counter_clicks_and_keys :: proc(t: ^testing.T) {
	app, state := make_counter_app()
	defer destroy_app(app)
	defer free(state)
	defer free(state.count)

	// Reset starts disabled (count == 0): clicking it does nothing.
	reset := find_button_by_text(app.root, "Reset")
	testing.expect(t, reset.disabled)
	testing.expect(t, !press(app, center_of(reset.frame)))
	testing.expect(t, signal_get(int, state.count) == 0)

	// Increment, Increment, Decrement -> 1 (same script as the Go example).
	labels := [?]string{"+", "+", "−"}
	for label in labels {
		btn := find_button_by_text(app.root, label)
		testing.expect(t, press(app, center_of(btn.frame)), fmt.tprintf("click %s", label))
	}
	testing.expect(t, signal_get(int, state.count) == 1)
	testing.expect(t, count_text_shown(app) == "1")

	// Arrow keys via shortcuts, then Reset.
	key_turn(app, .Up)
	key_turn(app, .Up)
	key_turn(app, .Down)
	testing.expect(t, signal_get(int, state.count) == 2)
	testing.expect(t, count_text_shown(app) == "2")

	reset = find_button_by_text(app.root, "Reset")
	testing.expect(t, !reset.disabled)
	press(app, center_of(reset.frame))
	testing.expect(t, signal_get(int, state.count) == 0)
	testing.expect(t, count_text_shown(app) == "0")
}

@(test)
test_pointer_miss :: proc(t: ^testing.T) {
	app, _ := make_counter_app()
	defer destroy_app(app)
	testing.expect(t, !dispatch_pointer_press(app, Point{x = 2, y = 2}))
}

@(test)
test_scene_json :: proc(t: ^testing.T) {
	app, state := make_counter_app()
	defer destroy_app(app)
	defer free(state)
	defer free(state.count)

	json := write_scene_json(app)
	defer delete(json)
	testing.expect(t, strings.contains(json, "\"version\":1"))
	testing.expect(t, strings.contains(json, "\"kind\":\"text\""))
	testing.expect(t, strings.contains(json, "\"text\":\"0\""))
	testing.expect(t, strings.contains(json, "\"widget\":\"button\""))
}

Name_State :: struct {
	buf: [dynamic]u8,
	changes: int,
	cursor: int,
}

name_changed :: proc(data: rawptr, w: ^Widget) {
	s := (^Name_State)(data)
	s.changes += 1
	clear(&s.buf)
	append_string(&s.buf, w.text)
	s.cursor = w.cursor
}

append_string :: proc(buf: ^[dynamic]u8, s: string) {
	for i in 0 ..< len(s) {
		append(buf, s[i])
	}
}

name_view :: proc(app: ^App) {
	s := (^Name_State)(app.user_data)
	root := column()
	set_padding_all(root, 16)
	set_gap(root, 8)
	input := text_input(string(s.buf[:]))
	input.cursor = clamp(s.cursor, 0, rune_count(string(s.buf[:])))
	set_on_change(input, name_changed, s)
	add_child(root, input)
	add_child(root, text(fmt.tprintf("len=%d", rune_count(string(s.buf[:])))))
	app.root = root
}

@(test)
test_text_input_editing :: proc(t: ^testing.T) {
	state := new(Name_State)
	state.buf = make([dynamic]u8, 0, 16)
	defer free(state)
	defer delete(state.buf)

	app := create_app(Window_Options{title = "Name", width = 360, height = 120}, name_view, state)
	defer destroy_app(app)
	rebuild(app)
	layout_app(app, app.window_size)
	build_commands(app)

	input := app.root.children[0]

	// Click to focus, then type "Ada", backspace once, type "a": "Ada".
	testing.expect(t, press(app, center_of(input.frame)))
	for r in ([?]rune{'A', 'd', 'a'}) {
		key_turn(app, .None, r)
	}
	key_turn(app, .Backspace)
	key_turn(app, .None, 'a')
	testing.expect(t, string(state.buf[:]) == "Ada", fmt.tprintf("buf=%s", string(state.buf[:])))
	testing.expect(t, state.changes == 5)

	// Caret movement + insert in the middle.
	key_turn(app, .Left)
	key_turn(app, .None, 'x')
	testing.expect(t, string(state.buf[:]) == "Adxa")
}

Form_State :: struct {
	agree: bool,
	volume: f32,
}

form_changed :: proc(data: rawptr, w: ^Widget) {
	s := (^Form_State)(data)
	if w.kind == .Checkbox {
		s.agree = w.checked
	}
	if w.kind == .Slider {
		s.volume = w.slider_value
	}
}

form_view :: proc(app: ^App) {
	s := (^Form_State)(app.user_data)
	root := column()
	set_padding_all(root, 16)
	set_gap(root, 12)
	cb := checkbox("Agree", s.agree)
	set_on_change(cb, form_changed, s)
	add_child(root, cb)
	sl := slider(s.volume)
	set_width(sl, 200)
	set_on_change(sl, form_changed, s)
	add_child(root, sl)
	app.root = root
}

@(test)
test_checkbox_and_slider :: proc(t: ^testing.T) {
	state := new(Form_State)
	state.volume = 0.5
	defer free(state)

	app := create_app(Window_Options{title = "Form", width = 300, height = 120}, form_view, state)
	defer destroy_app(app)
	rebuild(app)
	layout_app(app, app.window_size)
	build_commands(app)

	// Widget frames are read before each press; press() rebuilds the tree
	// (arena reset), so pointers into the old tree must not be kept.
	cb := app.root.children[0]
	press(app, center_of(cb.frame))
	testing.expect(t, state.agree)

	sl := app.root.children[1]
	// Clicking the right edge of the slider sets it near 1.
	press(app, Point{x = sl.frame.x + sl.frame.w - 2, y = center_of(sl.frame).y})
	testing.expect(t, state.volume > 0.9, fmt.tprintf("volume=%v", state.volume))
}
