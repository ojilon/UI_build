package uib

// Widgets: a retained tree of plain-data nodes, ported from the shape of
// MyGo's `ui` package (Column / Row / Text / Button / PrimaryButton /
// Checkbox / Slider / TextInput ...) but flattened for Odin: one struct,
// a kind tag, style fields, and free builder procs. No methods, no hidden
// state — behaviour is procedures operating on data, the Odin way.
//
// Builders allocate from context.allocator. The app arena is installed as
// the context allocator while a view runs (see rebuild in app.odin), so
// normal app code just calls:
//
//	root := uib.column()
//	uib.add_child(root, uib.text("Hello"))
//	btn := uib.primary_button("Increment")
//	uib.set_on_click(btn, inc_click, &state)
//	uib.add_child(root, btn)
//
// Event handlers are (proc, user_data) pairs because Odin has no closures:
// keep your state in a struct and pass its pointer as user_data.

Widget_Kind :: enum {
	Box,
	Column,
	Row,
	Text,
	Button,
	Checkbox,
	Slider,
	Text_Input,
	Spacer,
	Divider,
}

Handler :: proc(data: rawptr)

// Change_Handler additionally receives the widget that changed, so a text
// input's new string (or a slider's new value) can be copied into app
// state before the next rebuild replaces the tree.
Change_Handler :: proc(data: rawptr, w: ^Widget)

Widget :: struct {
	kind: Widget_Kind,
	id: u32,
	text: string,

	// Layout style. width/height of -1 means "size to content";
	// grow > 0 takes a share of leftover main-axis space.
	width: f32,
	height: f32,
	grow: f32,
	padding: EdgeInsets,
	margin: EdgeInsets,
	gap: f32,
	align: Align,
	justify: Justify,

	// Look. has_background is separate from background so "no fill" is
	// distinguishable from "fill black".
	background: Color,
	has_background: bool,
	foreground: Color,
	font_size: f32,
	font_weight: Weight,
	corner_radius: f32,

	// State.
	disabled: bool,
	visible: bool,
	primary: bool,
	checked: bool,
	slider_value: f32, // 0..1
	placeholder: string,
	cursor: int,        // rune index into text (Text_Input only)

	on_click: Handler,
	on_click_data: rawptr,
	on_change: Change_Handler,
	on_change_data: rawptr,

	children: [dynamic]^Widget,

	// Filled in by layout: the final frame and the measured content size.
	frame: Rect,
	measured: Size,
}

// Default theme (light). A dark theme is just another Theme value; the
// render-command builder only ever reads colours from here.
Theme :: struct {
	window_bg: Color,
	surface: Color,
	surface_hover: Color,
	text: Color,
	text_muted: Color,
	primary: Color,
	primary_hover: Color,
	primary_text: Color,
	border: Color,
	disabled_bg: Color,
	disabled_text: Color,
}

default_theme :: proc() -> Theme {
	return Theme {
		window_bg = color_rgb(243, 243, 243),
		surface = color_rgb(255, 255, 255),
		surface_hover = color_rgb(232, 232, 232),
		text = color_rgb(24, 24, 24),
		text_muted = color_rgb(110, 110, 110),
		primary = color_rgb(37, 99, 235),
		primary_hover = color_rgb(29, 78, 216),
		primary_text = COLOR_WHITE,
		border = color_rgb(190, 190, 190),
		disabled_bg = color_rgb(220, 220, 220),
		disabled_text = color_rgb(150, 150, 150),
	}
}

new_widget :: proc(kind: Widget_Kind) -> ^Widget {
	w := new(Widget)
	w.kind = kind
	w.width = -1
	w.height = -1
	w.visible = true
	w.font_size = 14
	w.foreground = default_theme().text
	w.corner_radius = 6
	w.children = make([dynamic]^Widget, 0, 4)
	return w
}

add_child :: proc(parent: ^Widget, child: ^Widget) -> ^Widget {
	append(&parent.children, child)
	return child
}

// --- Containers -----------------------------------------------------------

box :: proc() -> ^Widget {
	return new_widget(.Box)
}

column :: proc() -> ^Widget {
	return new_widget(.Column)
}

row :: proc() -> ^Widget {
	return new_widget(.Row)
}

spacer :: proc(width, height: f32) -> ^Widget {
	w := new_widget(.Spacer)
	w.width = width
	w.height = height
	return w
}

divider :: proc() -> ^Widget {
	w := new_widget(.Divider)
	w.height = 1
	w.background = default_theme().border
	w.has_background = true
	return w
}

// --- Leaf widgets ---------------------------------------------------------

text :: proc(s: string) -> ^Widget {
	w := new_widget(.Text)
	w.text = s
	return w
}

button :: proc(label: string) -> ^Widget {
	w := new_widget(.Button)
	w.text = label
	w.padding = insets_sym(16, 7)
	w.background = default_theme().surface
	w.has_background = true
	return w
}

primary_button :: proc(label: string) -> ^Widget {
	w := button(label)
	w.primary = true
	w.background = default_theme().primary
	w.foreground = default_theme().primary_text
	return w
}

checkbox :: proc(label: string, checked: bool) -> ^Widget {
	w := new_widget(.Checkbox)
	w.text = label
	w.checked = checked
	return w
}

slider :: proc(value: f32) -> ^Widget {
	w := new_widget(.Slider)
	w.slider_value = clamp(value, 0, 1)
	w.height = 20
	return w
}

text_input :: proc(value: string) -> ^Widget {
	w := new_widget(.Text_Input)
	w.text = value
	w.cursor = rune_count(value)
	w.placeholder = ""
	w.padding = insets_sym(10, 6)
	w.corner_radius = 6
	return w
}

// --- Style setters (chainable by returning the widget) --------------------

set_size :: proc(w: ^Widget, width, height: f32) -> ^Widget {
	w.width = width
	w.height = height
	return w
}

set_width :: proc(w: ^Widget, width: f32) -> ^Widget {
	w.width = width
	return w
}

set_height :: proc(w: ^Widget, height: f32) -> ^Widget {
	w.height = height
	return w
}

set_grow :: proc(w: ^Widget, grow: f32) -> ^Widget {
	w.grow = grow
	return w
}

set_padding :: proc(w: ^Widget, p: EdgeInsets) -> ^Widget {
	w.padding = p
	return w
}

set_padding_all :: proc(w: ^Widget, v: f32) -> ^Widget {
	w.padding = insets_all(v)
	return w
}

set_margin :: proc(w: ^Widget, m: EdgeInsets) -> ^Widget {
	w.margin = m
	return w
}

set_gap :: proc(w: ^Widget, gap: f32) -> ^Widget {
	w.gap = gap
	return w
}

set_align :: proc(w: ^Widget, align: Align) -> ^Widget {
	w.align = align
	return w
}

set_justify :: proc(w: ^Widget, justify: Justify) -> ^Widget {
	w.justify = justify
	return w
}

set_background :: proc(w: ^Widget, c: Color) -> ^Widget {
	w.background = c
	w.has_background = true
	return w
}

set_foreground :: proc(w: ^Widget, c: Color) -> ^Widget {
	w.foreground = c
	return w
}

set_font_size :: proc(w: ^Widget, size: f32) -> ^Widget {
	w.font_size = size
	return w
}

set_font_weight :: proc(w: ^Widget, weight: Weight) -> ^Widget {
	w.font_weight = weight
	return w
}

set_disabled :: proc(w: ^Widget, disabled: bool) -> ^Widget {
	w.disabled = disabled
	return w
}

set_on_click :: proc(w: ^Widget, handler: Handler, data: rawptr = nil) -> ^Widget {
	w.on_click = handler
	w.on_click_data = data
	return w
}

set_on_change :: proc(w: ^Widget, handler: Change_Handler, data: rawptr = nil) -> ^Widget {
	w.on_change = handler
	w.on_change_data = data
	return w
}

// rune_count counts Unicode code points, not bytes: "↑↓" is 2.
rune_count :: proc(s: string) -> int {
	n := 0
	for _ in s {
		n += 1
	}
	return n
}
