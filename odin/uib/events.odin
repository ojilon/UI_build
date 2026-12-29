package uib

import "core:strings"

// Input dispatch: hit testing + key/text routing.
//
// Backends translate native messages into three calls:
//   dispatch_pointer_move(app, p)    — hover (WM_MOUSEMOVE, touch-drag later)
//   dispatch_pointer_press(app, p)   — click / tap / slider grab
//   dispatch_key(app, key, ch, mods) — keys + typed runes (WM_KEYDOWN/WM_CHAR)
//
// Each returns true if the event was handled (a handler ran, focus moved,
// or text changed), which tells the backend to rebuild + repaint. Headless
// tests call the same three procs, exactly like MyGo's ui.Tester clicks
// buttons by label.

Interactive :: proc(w: ^Widget) -> bool {
	switch w.kind {
	case .Button, .Checkbox, .Slider, .Text_Input:
		return true
	case .Box, .Column, .Row, .Text, .Spacer, .Divider:
		return false
	}
	return false // unreachable (switch is exhaustive); keeps the checker happy
}

// widget_at_point returns the deepest interactive widget under p, or nil.
// Children are searched last-to-first because later children draw on top.
widget_at_point :: proc(w: ^Widget, p: Point) -> ^Widget {
	if w == nil || !w.visible {
		return nil
	}
	// Sliders accept grabs anywhere in their (taller) frame; containers and
	// text never intercept, so only interactive kinds test containment.
	for i := len(w.children) - 1; i >= 0; i -= 1 {
		if hit := widget_at_point(w.children[i], p); hit != nil {
			return hit
		}
	}
	if Interactive(w) && !w.disabled && rect_contains(w.frame, p) {
		return w
	}
	return nil
}

dispatch_pointer_move :: proc(app: ^App, p: Point) -> bool {
	hit := widget_at_point(app.root, p)
	new_hover: u32 = 0
	if hit != nil {
		new_hover = hit.id
	}
	changed := new_hover != app.hover_id
	app.hover_id = new_hover
	return changed
}

dispatch_pointer_press :: proc(app: ^App, p: Point) -> bool {
	hit := widget_at_point(app.root, p)
	if hit == nil {
		app.focus_id = 0
		return false
	}
	app.focus_id = hit.id
	switch hit.kind {
	case .Slider:
		frac: f32 = 0
		if hit.frame.w > 0 {
			frac = clamp((p.x - hit.frame.x) / hit.frame.w, 0, 1)
		}
		if frac != hit.slider_value {
			hit.slider_value = frac
			if hit.on_change != nil {
				hit.on_change(hit.on_change_data, hit)
			}
		}
		return true
	case .Text_Input:
		hit.cursor = text_input_cursor_at(app, hit, p)
		return true
	case .Checkbox:
		hit.checked = !hit.checked
		if hit.on_change != nil {
			hit.on_change(hit.on_change_data, hit)
		} else if hit.on_click != nil {
			hit.on_click(hit.on_click_data)
		}
		return true
	case .Button:
		if hit.on_click != nil {
			hit.on_click(hit.on_click_data)
		}
		return true
	case .Box, .Column, .Row, .Text, .Spacer, .Divider:
		return false
	}
	return false // unreachable (switch is exhaustive); keeps the checker happy
}

// dispatch_key routes a key. ch is the typed rune for character input
// (0 when the key is a pure control key). Returns true if handled.
dispatch_key :: proc(app: ^App, key: Key, ch: rune = 0, modifiers: u32 = 0) -> bool {
	focused := find_widget(app.root, app.focus_id)

	// Text input gets first claim on editing keys and typed runes.
	if focused != nil && focused.kind == .Text_Input && !focused.disabled {
		handled := false
		switch key {
		case .Backspace:
			handled = text_input_backspace(focused)
		case .Delete:
			handled = text_input_delete(focused)
		case .Left:
			if focused.cursor > 0 {
				focused.cursor -= 1
				handled = true
			}
		case .Right:
			if focused.cursor < rune_count(focused.text) {
				focused.cursor += 1
				handled = true
			}
		case .Home:
			focused.cursor = 0
			handled = true
		case .End:
			focused.cursor = rune_count(focused.text)
			handled = true
		case .Tab, .Enter, .Escape, .Up, .Down, .None:
		}
		if ch != 0 && ch >= 0x20 && ch != 0x7f {
			text_input_insert(focused, ch)
			handled = true
		}
		if handled {
			if focused.on_change != nil {
				focused.on_change(focused.on_change_data, focused)
			}
			return true
		}
	}

	// Enter activates a focused button/checkbox (keyboard parity with click).
	if key == .Enter && focused != nil && !focused.disabled {
		if focused.kind == .Button && focused.on_click != nil {
			focused.on_click(focused.on_click_data)
			return true
		}
		if focused.kind == .Checkbox {
			focused.checked = !focused.checked
			if focused.on_change != nil {
				focused.on_change(focused.on_change_data, focused)
			}
			return true
		}
	}

	for sc in app.shortcuts {
		if sc.key != key {
			continue
		}
		if sc.modifiers != 0 && sc.modifiers != modifiers {
			continue
		}
		if sc.handler != nil {
			sc.handler(sc.data)
		}
		return true
	}
	return false
}

// --- Text input editing (operates on the widget's string) -----------------

text_input_insert :: proc(w: ^Widget, r: rune) {
	bytes := rune_byte_index(w.text, w.cursor)
	b := strings.Builder{}
	strings.builder_init(&b, context.allocator)
	strings.write_string(&b, w.text[:bytes])
	strings.write_rune(&b, r)
	strings.write_string(&b, w.text[bytes:])
	w.text = strings.to_string(b)
	w.cursor += 1
}

text_input_backspace :: proc(w: ^Widget) -> bool {
	if w.cursor <= 0 {
		return false
	}
	end := rune_byte_index(w.text, w.cursor)
	start := rune_byte_index(w.text, w.cursor - 1)
	b := strings.Builder{}
	strings.builder_init(&b, context.allocator)
	strings.write_string(&b, w.text[:start])
	strings.write_string(&b, w.text[end:])
	w.text = strings.to_string(b)
	w.cursor -= 1
	return true
}

text_input_delete :: proc(w: ^Widget) -> bool {
	count := rune_count(w.text)
	if w.cursor >= count {
		return false
	}
	start := rune_byte_index(w.text, w.cursor)
	end := rune_byte_index(w.text, w.cursor + 1)
	b := strings.Builder{}
	strings.builder_init(&b, context.allocator)
	strings.write_string(&b, w.text[:start])
	strings.write_string(&b, w.text[end:])
	w.text = strings.to_string(b)
	return true
}

// rune_byte_index converts a rune index to a byte index (clamped).
rune_byte_index :: proc(s: string, rune_index: int) -> int {
	if rune_index <= 0 {
		return 0
	}
	count := 0
	for i in 0 ..< len(s) {
		if (s[i] & 0xC0) != 0x80 {
			if count == rune_index {
				return i
			}
			count += 1
		}
	}
	return len(s)
}

// text_input_cursor_at maps a click x position to the nearest cursor slot.
text_input_cursor_at :: proc(app: ^App, w: ^Widget, p: Point) -> int {
	x := p.x - w.frame.x - w.padding.left
	if x <= 0 {
		return 0
	}
	count := rune_count(w.text)
	for i in 0 ..= count {
		ts := app.measure_text(take_runes(w.text, i), w.font_size, w.font_weight)
		next := app.measure_text(take_runes(w.text, i + 1), w.font_size, w.font_weight)
		if x >= ts.w && x < next.w {
			return i
		}
		if i == count {
			return count
		}
	}
	return count
}
