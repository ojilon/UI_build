#+build windows
package platform_windows

import "base:runtime"

import win "core:sys/windows"

import uib "../uib"

// The Win32 backend: one native window, a message loop, and a GDI painter
// for the core library's render commands. This is the "no webview required"
// path from the port plan — the window opens at once and draws with the
// OS's own 2D API. GPU rendering (Direct2D/D3D11, as MyGo does) is the
// documented next step behind the same command list; nothing above this
// file needs to change when it lands.

WINDOW_CLASS := "UIBuildWindow"

Window_State :: struct {
	app: ^uib.App,
	hwnd: win.HWND,
	size: uib.Size,
}

// The window class is registered once per process, however many windows
// an app opens (RegisterClassExW would fail the second time).
g_class_registered := false

// run_window blocks until the window is closed (the × button, Alt+F4, or
// uib.quit_app from a handler). Returns when the message loop ends.
run_window :: proc(app: ^uib.App) -> Error {
	if app == nil {
		return .Invalid_App
	}
	context = runtime.default_context()

	state := Window_State{app = app, size = app.window_size}
	instance := win.GetModuleHandleW(nil)

	if !g_class_registered {
		class_name := wide(WINDOW_CLASS, context.temp_allocator)
		wc := win.WNDCLASSEXW {
			cbSize = size_of(win.WNDCLASSEXW),
			style = win.CS_HREDRAW | win.CS_VREDRAW,
			lpfnWndProc = window_proc,
			hInstance = transmute(win.HINSTANCE)instance,
			hCursor = win.LoadCursorW(nil, transmute(win.LPCWSTR)win.IDC_ARROW),
			lpszClassName = class_name,
		}
		if win.RegisterClassExW(&wc) == 0 {
			return .Window_Class_Failed
		}
		g_class_registered = true
	}

	// Size the outer window so the *client* area is the requested size.
	outer := win.RECT{right = win.LONG(app.options.width), bottom = win.LONG(app.options.height)}
	win.AdjustWindowRect(&outer, win.WS_OVERLAPPEDWINDOW, false)
	outer_w := int(outer.right - outer.left)
	outer_h := int(outer.bottom - outer.top)

	hwnd := win.CreateWindowExW(
		0,
		wide(WINDOW_CLASS, context.temp_allocator),
		wide(app.options.title, context.temp_allocator),
		win.WS_OVERLAPPEDWINDOW,
		win.CW_USEDEFAULT,
		win.CW_USEDEFAULT,
		win.INT(outer_w),
		win.INT(outer_h),
		nil,
		nil,
		transmute(win.HINSTANCE)instance,
		&state,
	)
	if hwnd == nil {
		return .Window_Create_Failed
	}
	state.hwnd = hwnd
	win.SetWindowLongPtrW(hwnd, win.GWLP_USERDATA, win.LONG_PTR(uintptr(rawptr(&state))))

	win.ShowWindow(hwnd, win.SW_SHOW)
	win.UpdateWindow(hwnd)

	msg: win.MSG
	for {
		ret := win.GetMessageW(&msg, nil, 0, 0)
		if ret <= 0 {
			break
		}
		win.TranslateMessage(&msg)
		win.DispatchMessageW(&msg)
		if app.quit && hwnd != nil {
			win.DestroyWindow(hwnd)
			hwnd = nil
		}
	}
	return .None
}

// refresh rebuilds + lays out + rebuilds commands when dirty or resized.
// Called from WM_PAINT so every paint sees the current tree.
refresh :: proc(state: ^Window_State, size: uib.Size) {
	app := state.app
	if app.dirty || size.w != app.window_size.w || size.h != app.window_size.h {
		uib.rebuild(app)
		uib.layout_app(app, size)
		uib.build_commands(app)
		state.size = size
	}
}

window_proc :: proc "system" (hwnd: win.HWND, msg: win.UINT, w_param: win.WPARAM, l_param: win.LPARAM) -> win.LRESULT {
	// "system" procs receive no Odin context; install the default one so
	// library calls (allocations, fmt) work. Same pattern as the JNI
	// entry points in Android Scaffold Studio.
	context = runtime.default_context()

	if msg == win.WM_NCCREATE {
		cs := transmute(^win.CREATESTRUCTW)l_param
		if cs != nil && cs.lpCreateParams != nil {
			win.SetWindowLongPtrW(hwnd, win.GWLP_USERDATA, win.LONG_PTR(uintptr(cs.lpCreateParams)))
		}
	}
	state := transmute(^Window_State)rawptr(uintptr(win.GetWindowLongPtrW(hwnd, win.GWLP_USERDATA)))
	if state == nil {
		return win.DefWindowProcW(hwnd, msg, w_param, l_param)
	}
	app := state.app

	switch msg {
	case win.WM_PAINT:
		paint_window(state)
		return 0
	case win.WM_ERASEBKGND:
		// We paint the background ourselves (Clear command); stop the
		// default erase to avoid flicker.
		return 1
	case win.WM_SIZE:
		state.size = uib.Size{w = f32(win.LOWORD(int(l_param))), h = f32(win.HIWORD(int(l_param)))}
		uib.request_redraw(app)
		win.InvalidateRect(hwnd, nil, false)
		return 0
	case win.WM_MOUSEMOVE:
		p := Point_from_lparam(l_param)
		if uib.dispatch_pointer_move(app, p) {
			win.InvalidateRect(hwnd, nil, false)
		}
		return 0
	case win.WM_LBUTTONDOWN:
		win.SetFocus(hwnd)
		p := Point_from_lparam(l_param)
		handled := uib.dispatch_pointer_press(app, p)
		if handled {
			uib.request_redraw(app)
		}
		win.InvalidateRect(hwnd, nil, false)
		return 0
	case win.WM_KEYDOWN:
		if app.root == nil || app.dirty {
			refresh(state, state.size)
		}
		key := key_from_vk(int(w_param))
		mods := current_modifiers()
		handled := uib.dispatch_key(app, key, 0, mods)
		if handled {
			uib.request_redraw(app)
			win.InvalidateRect(hwnd, nil, false)
		}
		return 0
	case win.WM_CHAR:
		ch := rune(int(w_param))
		if uib.dispatch_key(app, .None, ch, 0) {
			uib.request_redraw(app)
			win.InvalidateRect(hwnd, nil, false)
		}
		return 0
	case win.WM_CLOSE:
		win.DestroyWindow(hwnd)
		return 0
	case win.WM_DESTROY:
		win.PostQuitMessage(0)
		return 0
	}
	return win.DefWindowProcW(hwnd, msg, w_param, l_param)
}

Point_from_lparam :: proc "contextless" (l_param: win.LPARAM) -> uib.Point {
	v := int(l_param)
	x := int(i16(win.LOWORD(v)))
	y := int(i16(win.HIWORD(v)))
	return uib.Point{x = f32(x), y = f32(y)}
}

key_from_vk :: proc(vk: int) -> uib.Key {
	switch vk {
	case win.VK_BACK:
		return .Backspace
	case win.VK_TAB:
		return .Tab
	case win.VK_RETURN:
		return .Enter
	case win.VK_ESCAPE:
		return .Escape
	case win.VK_LEFT:
		return .Left
	case win.VK_RIGHT:
		return .Right
	case win.VK_UP:
		return .Up
	case win.VK_DOWN:
		return .Down
	case win.VK_DELETE:
		return .Delete
	case win.VK_HOME:
		return .Home
	case win.VK_END:
		return .End
	case:
		return .None
	}
}

current_modifiers :: proc() -> u32 {
	mods: u32 = 0
	if win.GetKeyState(win.VK_SHIFT) < 0 {
		mods |= uib.MOD_SHIFT
	}
	if win.GetKeyState(win.VK_CONTROL) < 0 {
		mods |= uib.MOD_CTRL
	}
	if win.GetKeyState(win.VK_MENU) < 0 {
		mods |= uib.MOD_ALT
	}
	return mods
}

// --- Painting ---------------------------------------------------------------

paint_window :: proc(state: ^Window_State) {
	hwnd := state.hwnd
	app := state.app

	client: win.RECT
	win.GetClientRect(hwnd, &client)
	state.size = uib.Size{w = f32(client.right), h = f32(client.bottom)}
	refresh(state, state.size)

	ps: win.PAINTSTRUCT
	hdc := win.BeginPaint(hwnd, &ps)
	defer win.EndPaint(hwnd, &ps)
	if hdc == nil || client.right <= 0 || client.bottom <= 0 {
		return
	}

	// Double-buffer: draw everything to a memory DC, blit once. No flicker,
	// and no per-frame allocation beyond the bitmap.
	mem_dc := win.CreateCompatibleDC(hdc)
	if mem_dc == nil {
		draw_commands(hdc, app)
		return
	}
	defer win.DeleteDC(mem_dc)
	bitmap := win.CreateCompatibleBitmap(hdc, win.INT(client.right), win.INT(client.bottom))
	if bitmap == nil {
		draw_commands(hdc, app)
		return
	}
	old_bitmap := win.SelectObject(mem_dc, transmute(win.HGDIOBJ)(bitmap))
	defer {
		win.SelectObject(mem_dc, old_bitmap)
		win.DeleteObject(transmute(win.HGDIOBJ)(bitmap))
	}

	draw_commands(mem_dc, app)
	win.BitBlt(hdc, 0, 0, win.INT(client.right), win.INT(client.bottom), mem_dc, 0, 0, win.SRCCOPY)
}

draw_commands :: proc(hdc: win.HDC, app: ^uib.App) {
	for cmd in app.commands {
		switch cmd.kind {
		case .Clear, .Rect, .Line:
			fill_rect(hdc, cmd.frame, cmd.color)
		case .Rounded_Rect:
			fill_rounded_rect(hdc, cmd.frame, cmd.color, cmd.radius)
		case .Text:
			draw_text(hdc, cmd)
		}
	}
}

colorref :: proc "contextless" (c: uib.Color) -> win.COLORREF {
	v := win.COLORREF(c.r) | (win.COLORREF(c.g) << 8) | (win.COLORREF(c.b) << 16)
	return v
}

fill_rect :: proc(hdc: win.HDC, frame: uib.Rect, color: uib.Color) {
	if frame.w <= 0 || frame.h <= 0 {
		return
	}
	brush := win.CreateSolidBrush(colorref(color))
	if brush == nil {
		return
	}
	defer win.DeleteObject(transmute(win.HGDIOBJ)(brush))
	rc := win.RECT {
		left = win.LONG(frame.x),
		top = win.LONG(frame.y),
		right = win.LONG(frame.x + frame.w),
		bottom = win.LONG(frame.y + frame.h),
	}
	win.FillRect(hdc, &rc, brush)
}

fill_rounded_rect :: proc(hdc: win.HDC, frame: uib.Rect, color: uib.Color, radius: f32) {
	if frame.w <= 0 || frame.h <= 0 {
		return
	}
	if radius <= 0 {
		fill_rect(hdc, frame, color)
		return
	}
	brush := win.CreateSolidBrush(colorref(color))
	pen := win.CreatePen(win.PS_SOLID, 1, colorref(color))
	if brush == nil || pen == nil {
		if brush != nil {
			win.DeleteObject(transmute(win.HGDIOBJ)(brush))
		}
		if pen != nil {
			win.DeleteObject(transmute(win.HGDIOBJ)(pen))
		}
		return
	}
	defer win.DeleteObject(transmute(win.HGDIOBJ)(brush))
	defer win.DeleteObject(transmute(win.HGDIOBJ)(pen))
	old_brush := win.SelectObject(hdc, transmute(win.HGDIOBJ)(brush))
	old_pen := win.SelectObject(hdc, transmute(win.HGDIOBJ)(pen))
	defer {
		win.SelectObject(hdc, old_pen)
		win.SelectObject(hdc, old_brush)
	}
	ellipse_w := win.INT(radius * 2)
	win.RoundRect(
		hdc,
		win.INT(frame.x),
		win.INT(frame.y),
		win.INT(frame.x + frame.w),
		win.INT(frame.y + frame.h),
		ellipse_w,
		ellipse_w,
	)
}

draw_text :: proc(hdc: win.HDC, cmd: uib.Render_Command) {
	if len(cmd.text) == 0 {
		return
	}
	weight: win.INT = win.FW_NORMAL
	if cmd.font_weight == .Bold {
		weight = win.FW_BOLD
	} else if cmd.font_weight == .Medium {
		weight = 600 // FW_SEMIBOLD
	}
	font_size := int(cmd.font_size)
	if font_size < 1 {
		font_size = 14
	}
	// Negative height = character height in pixels (not EM-square units).
	font := win.CreateFontW(
		win.INT(-font_size),
		0,
		0,
		0,
		weight,
		0,
		0,
		0,
		win.DEFAULT_CHARSET,
		win.OUT_DEFAULT_PRECIS,
		win.CLIP_DEFAULT_PRECIS,
		win.DEFAULT_QUALITY,
		win.DEFAULT_PITCH,
		wide("Segoe UI", context.temp_allocator),
	)
	if font == nil {
		return
	}
	defer win.DeleteObject(transmute(win.HGDIOBJ)(font))
	old_font := win.SelectObject(hdc, transmute(win.HGDIOBJ)(font))
	defer win.SelectObject(hdc, old_font)

	win.SetBkMode(hdc, win.BKMODE.TRANSPARENT)
	win.SetTextColor(hdc, colorref(cmd.color))

	rc := win.RECT {
		left = win.LONG(cmd.frame.x),
		top = win.LONG(cmd.frame.y),
		right = win.LONG(cmd.frame.x + cmd.frame.w),
		bottom = win.LONG(cmd.frame.y + cmd.frame.h),
	}
	text_wide := wide(cmd.text, context.temp_allocator)
	// DT_SINGLELINE=0x20, DT_VCENTER=0x04, DT_CENTER=0x01, DT_LEFT=0x00.
	format_raw: win.UINT = 0x0020 | 0x0004
	if cmd.centered {
		format_raw |= 0x0001
	}
	format := transmute(win.DrawTextFormat)format_raw
	win.DrawTextW(hdc, text_wide, -1, &rc, format)
}

// wide converts UTF-8 to a NUL-terminated UTF-16 string for Win32 W-APIs.
// The result lives in the given allocator (usually temp). utf8_to_utf16
// guarantees NUL termination (see core:sys/windows util.odin).
wide :: proc(s: string, allocator := context.allocator) -> win.LPCWSTR {
	ws := win.utf8_to_utf16(s, allocator)
	return transmute(win.LPCWSTR)raw_data(ws)
}
