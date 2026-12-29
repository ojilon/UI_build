package uib

import "core:mem"

// The App: ported from MyGo's `App` + `WindowOptions` (app.go, window.go),
// narrowed to the native-UI path for this first milestone.
//
// Lifecycle mirrors MyGo: create the app with a view proc, hand it to a
// platform backend (platform_windows.run_window today), and the backend
// calls rebuild + layout_app + build_commands whenever something changes.
// The view proc receives the app and builds a fresh tree into app.root:
//
//	view :: proc(app: ^uib.App) {
//		state := (^State)(app.user_data)
//		root := uib.column()
//		uib.set_padding_all(root, 16)
//		uib.add_child(root, uib.text(fmt.tprintf("%d", state.count)))
//		app.root = root
//	}
//
// One deliberate simplification vs MyGo: instead of signal subscriptions
// re-running only the bound element, the whole view rebuilds after each
// event. Rebuilds allocate from a per-frame arena that resets completely,
// so this is cheap and completely predictable; subscription granularity is
// a later optimisation that does not change app code.

Window_Options :: struct {
	title: string,
	width: f32,
	height: f32,
	min_width: f32,
	min_height: f32,
}

Measure_Proc :: proc(text: string, font_size: f32, weight: Weight) -> Size
View_Proc :: proc(app: ^App)

Shortcut :: struct {
	key: Key,
	modifiers: u32, // MOD_SHIFT | MOD_CTRL | MOD_ALT bits; 0 = any
	handler: Handler,
	data: rawptr,
}

App :: struct {
	allocator: mem.Allocator, // long-lived allocations (signals, state strings)
	arena: mem.Dynamic_Arena, // per-rebuild widget tree
	frame_allocator: mem.Allocator,

	options: Window_Options,
	theme: Theme,
	view: View_Proc,
	user_data: rawptr,
	measure_text: Measure_Proc,

	root: ^Widget,
	window_size: Size,
	commands: [dynamic]Render_Command,
	shortcuts: [dynamic]Shortcut,

	hover_id: u32,
	focus_id: u32,
	next_id: u32,
	dirty: bool,
	quit: bool,
}

create_app :: proc(
	options: Window_Options,
	view: View_Proc,
	user_data: rawptr = nil,
	allocator := context.allocator,
) -> ^App {
	app := new(App, allocator)
	app.allocator = allocator
	app.options = options
	app.view = view
	app.user_data = user_data
	app.theme = default_theme()
	app.measure_text = default_measure_text
	app.window_size = Size{w = options.width, h = options.height}
	app.commands = make([dynamic]Render_Command, 0, 64, allocator)
	app.shortcuts = make([dynamic]Shortcut, 0, 8, allocator)
	mem.dynamic_arena_init(&app.arena, allocator, allocator)
	app.frame_allocator = mem.dynamic_arena_allocator(&app.arena)
	app.dirty = true
	return app
}

destroy_app :: proc(app: ^App) {
	mem.dynamic_arena_destroy(&app.arena)
	delete(app.commands)
	delete(app.shortcuts)
	free(app)
}

// request_redraw marks the tree stale. Backends simply rebuild+layout+paint
// after every event in v1, so this mostly documents intent and drives the
// headless/WebView paths.
request_redraw :: proc(app: ^App) {
	app.dirty = true
}

quit_app :: proc(app: ^App) {
	app.quit = true
}

add_shortcut :: proc(app: ^App, key: Key, handler: Handler, data: rawptr = nil, modifiers: u32 = 0) {
	append(&app.shortcuts, Shortcut{key = key, modifiers = modifiers, handler = handler, data = data})
}

// rebuild runs the view proc into a fresh arena and assigns widget ids in
// tree order (stable while the tree shape is stable, which is what hover
// and focus tracking rely on).
rebuild :: proc(app: ^App) {
	free_all(app.frame_allocator)
	app.next_id = 1
	saved := context.allocator
	context.allocator = app.frame_allocator
	if app.view != nil {
		app.view(app)
	}
	context.allocator = saved
	if app.root != nil {
		assign_ids(app, app.root)
	}
	app.dirty = false
}

assign_ids :: proc(app: ^App, w: ^Widget) {
	w.id = app.next_id
	app.next_id += 1
	for child in w.children {
		assign_ids(app, child)
	}
}

find_widget :: proc(w: ^Widget, id: u32) -> ^Widget {
	if w == nil || id == 0 {
		return nil
	}
	if w.id == id {
		return w
	}
	for child in w.children {
		if found := find_widget(child, id); found != nil {
			return found
		}
	}
	return nil
}
