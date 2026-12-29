package uib

// Core value types shared by every platform backend.
//
// These are deliberately plain data: the layout engine, the render-command
// builder, the Windows backend, the web test harness and the Android JNI
// bridge all speak in Size / Rect / Color, so a view written once can be
// laid out and drawn anywhere. Units are logical pixels (f32) everywhere;
// each backend converts to its own device units (Win32 client pixels, CSS
// pixels on the web, Android dp/px on-device) at the edge.

Size :: struct {
	w, h: f32,
}

Point :: struct {
	x, y: f32,
}

Rect :: struct {
	x, y: f32,
	w, h: f32,
}

rect_right :: proc(r: Rect) -> f32 {
	return r.x + r.w
}

rect_bottom :: proc(r: Rect) -> f32 {
	return r.y + r.h
}

rect_contains :: proc(r: Rect, p: Point) -> bool {
	return p.x >= r.x && p.x < r.x + r.w && p.y >= r.y && p.y < r.y + r.h
}

rect_inset :: proc(r: Rect, e: EdgeInsets) -> Rect {
	return Rect {
		x = r.x + e.left,
		y = r.y + e.top,
		w = max(0, r.w - e.left - e.right),
		h = max(0, r.h - e.top - e.bottom),
	}
}

EdgeInsets :: struct {
	left, top, right, bottom: f32,
}

insets_all :: proc(v: f32) -> EdgeInsets {
	return EdgeInsets{left = v, top = v, right = v, bottom = v}
}

insets_sym :: proc(horizontal, vertical: f32) -> EdgeInsets {
	return EdgeInsets{left = horizontal, top = vertical, right = horizontal, bottom = vertical}
}

// Cross-axis alignment of children inside a Row/Column.
Align :: enum {
	Start,
	Center,
	End,
	Stretch,
}

// Main-axis distribution of children inside a Row/Column.
Justify :: enum {
	Start,
	Center,
	End,
	Space_Between,
	Space_Around,
}

Weight :: enum {
	Normal,
	Medium,
	Bold,
}

// Platform-neutral keys. Backends (Win32 VK_*, browser KeyboardEvent.code,
// Android KeyEvent) translate into this enum before calling dispatch_key.
Key :: enum {
	None,
	Backspace,
	Tab,
	Enter,
	Escape,
	Left,
	Right,
	Up,
	Down,
	Delete,
	Home,
	End,
}

MOD_SHIFT :: 0x01
MOD_CTRL :: 0x02
MOD_ALT :: 0x04

Color :: struct {
	r, g, b, a: u8,
}

color_rgb :: proc(r, g, b: u8) -> Color {
	return Color{r = r, g = g, b = b, a = 255}
}

hex_color :: proc(c: Color) -> (r, g, b: u8) {
	return c.r, c.g, c.b
}

COLOR_BLACK :: Color{0, 0, 0, 255}
COLOR_WHITE :: Color{255, 255, 255, 255}
COLOR_TRANSPARENT :: Color{0, 0, 0, 0}
