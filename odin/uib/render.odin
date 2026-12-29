package uib

import "core:fmt"
import "core:strings"

// Render commands: the platform-neutral output of a laid-out tree.
//
// Backends never see widgets. They see this flat list — clear, rect,
// rounded rect, text, line — and draw exactly that: GDI calls on Windows,
// Canvas2D in the web test harness, and (later) Android Canvas through the
// JNI bridge. Keeping the list flat and plain-data is what lets one view be
// tested three ways: Odin unit tests assert on commands, the Windows
// backend paints them, and the TypeScript harness replays the same list
// from JSON.

Command_Kind :: enum {
	Clear,
	Rect,
	Rounded_Rect,
	Text,
	Line,
}

Render_Command :: struct {
	kind: Command_Kind,
	frame: Rect,
	color: Color,
	radius: f32,
	text: string,
	font_size: f32,
	font_weight: Weight,
	centered: bool,
	// Provenance, for the web inspector and tests.
	id: u32,
	widget_kind: Widget_Kind,
}

build_commands :: proc(app: ^App) {
	clear(&app.commands)
	append(&app.commands, Render_Command {
		kind = .Clear,
		frame = Rect{x = 0, y = 0, w = app.window_size.w, h = app.window_size.h},
		color = app.theme.window_bg,
	})
	if app.root != nil {
		build_widget_commands(app, app.root)
	}
}

build_widget_commands :: proc(app: ^App, w: ^Widget) {
	if !w.visible {
		return
	}
	theme := app.theme
	hovered := app.hover_id == w.id && w.id != 0
	focused := app.focus_id == w.id && w.id != 0

	switch w.kind {
	case .Box, .Column, .Row:
		if w.has_background {
			append(&app.commands, Render_Command {
				kind = (w.corner_radius > 0 ? Command_Kind.Rounded_Rect : Command_Kind.Rect),
				frame = w.frame,
				color = w.background,
				radius = w.corner_radius,
				id = w.id,
				widget_kind = w.kind,
			})
		}
	case .Text:
		append(&app.commands, Render_Command {
			kind = .Text,
			frame = w.frame,
			color = w.disabled ? theme.disabled_text : w.foreground,
			text = w.text,
			font_size = w.font_size,
			font_weight = w.font_weight,
			id = w.id,
			widget_kind = w.kind,
		})
	case .Button:
		bg := w.background
		if w.disabled {
			bg = theme.disabled_bg
		} else if hovered {
			bg = w.primary ? theme.primary_hover : theme.surface_hover
		}
		if !w.primary && !w.disabled {
			// Outline first: paint the border colour slightly larger.
			append(&app.commands, Render_Command {
				kind = .Rounded_Rect,
				frame = w.frame,
				color = theme.border,
				radius = w.corner_radius,
				id = w.id,
				widget_kind = w.kind,
			})
		}
		append(&app.commands, Render_Command {
			kind = .Rounded_Rect,
			frame = inset_by(w.frame, (!w.primary && !w.disabled) ? 1 : 0),
			color = bg,
			radius = w.corner_radius,
			id = w.id,
			widget_kind = w.kind,
		})
		append(&app.commands, Render_Command {
			kind = .Text,
			frame = w.frame,
			color = w.disabled ? theme.disabled_text : w.foreground,
			text = w.text,
			font_size = w.font_size,
			font_weight = w.font_weight,
			centered = true,
			id = w.id,
			widget_kind = w.kind,
		})
	case .Checkbox:
		box_frame := Rect{x = w.frame.x, y = w.frame.y + max(0, (w.frame.h - 18) / 2), w = 18, h = 18}
		border_col := focused ? theme.primary : theme.border
		append(&app.commands, Render_Command {
			kind = .Rounded_Rect,
			frame = box_frame,
			color = border_col,
			radius = 4,
			id = w.id,
			widget_kind = w.kind,
		})
		append(&app.commands, Render_Command {
			kind = .Rounded_Rect,
			frame = inset_by(box_frame, 1),
			color = w.checked ? theme.primary : theme.surface,
			radius = 3,
			id = w.id,
			widget_kind = w.kind,
		})
		if w.checked {
			append(&app.commands, Render_Command {
				kind = .Text,
				frame = box_frame,
				color = COLOR_WHITE,
				text = "✓",
				font_size = 13,
				font_weight = .Bold,
				centered = true,
				id = w.id,
				widget_kind = w.kind,
			})
		}
		append(&app.commands, Render_Command {
			kind = .Text,
			frame = Rect{x = w.frame.x + 26, y = w.frame.y, w = w.frame.w - 26, h = w.frame.h},
			color = w.disabled ? theme.disabled_text : w.foreground,
			text = w.text,
			font_size = w.font_size,
			id = w.id,
			widget_kind = w.kind,
		})
	case .Slider:
		track_y := w.frame.y + w.frame.h / 2 - 2
		append(&app.commands, Render_Command {
			kind = .Rounded_Rect,
			frame = Rect{x = w.frame.x, y = track_y, w = w.frame.w, h = 4},
			color = theme.border,
			radius = 2,
			id = w.id,
			widget_kind = w.kind,
		})
		thumb_x := w.frame.x + clamp(w.slider_value, 0, 1) * max(0, w.frame.w - 16)
		append(&app.commands, Render_Command {
			kind = .Rounded_Rect,
			frame = Rect{x = thumb_x, y = w.frame.y + w.frame.h / 2 - 8, w = 16, h = 16},
			color = theme.primary,
			radius = 8,
			id = w.id,
			widget_kind = w.kind,
		})
	case .Text_Input:
		append(&app.commands, Render_Command {
			kind = .Rounded_Rect,
			frame = w.frame,
			color = focused ? theme.primary : theme.border,
			radius = w.corner_radius,
			id = w.id,
			widget_kind = w.kind,
		})
		append(&app.commands, Render_Command {
			kind = .Rounded_Rect,
			frame = inset_by(w.frame, 1),
			color = theme.surface,
			radius = max(0, w.corner_radius - 1),
			id = w.id,
			widget_kind = w.kind,
		})
		label := w.text
		col := w.foreground
		if len(label) == 0 {
			label = w.placeholder
			col = theme.text_muted
		}
		append(&app.commands, Render_Command {
			kind = .Text,
			frame = Rect {
				x = w.frame.x + w.padding.left,
				y = w.frame.y,
				w = w.frame.w - w.padding.left - w.padding.right,
				h = w.frame.h,
			},
			color = w.disabled ? theme.disabled_text : col,
			text = label,
			font_size = w.font_size,
			id = w.id,
			widget_kind = w.kind,
		})
		if focused && !w.disabled {
			// Caret: x after the runes before the cursor.
			before := take_runes(label, w.cursor)
			ts := app.measure_text(before, w.font_size, w.font_weight)
			append(&app.commands, Render_Command {
				kind = .Line,
				frame = Rect {
					x = w.frame.x + w.padding.left + ts.w,
					y = w.frame.y + 5,
					w = 1,
					h = w.frame.h - 10,
				},
				color = theme.text,
				id = w.id,
				widget_kind = w.kind,
			})
		}
	case .Spacer:
	case .Divider:
		append(&app.commands, Render_Command {
			kind = .Line,
			frame = w.frame,
			color = w.background,
			id = w.id,
			widget_kind = w.kind,
		})
	}

	for child in w.children {
		build_widget_commands(app, child)
	}
}

inset_by :: proc(r: Rect, by: f32) -> Rect {
	return Rect{x = r.x + by, y = r.y + by, w = max(0, r.w - 2 * by), h = max(0, r.h - 2 * by)}
}

// take_runes returns the first n runes of s as a (borrowed) subslice.
take_runes :: proc(s: string, n: int) -> string {
	if n <= 0 {
		return ""
	}
	count := 0
	for i in 0 ..< len(s) {
		if (s[i] & 0xC0) != 0x80 { // not a UTF-8 continuation byte
			if count == n {
				return s[:i]
			}
			count += 1
		}
	}
	return s
}

// --- Scene JSON -----------------------------------------------------------
//
// The wire format between the Odin core and the web test harness. It is
// deliberately boring: a version field, the window, and the flat command
// list. write_scene_json regenerates webtest/scene.json byte-for-byte from
// a laid-out app, which is how the harness stays a faithful preview of the
// native UI instead of a second, drifting implementation.

SCENE_JSON_VERSION :: 1

write_scene_json :: proc(app: ^App, allocator := context.allocator) -> string {
	b := strings.Builder{}
	strings.builder_init(&b, allocator)
	fmt.sbprintf(&b, "{{\"version\":%d,\"window\":{{\"w\":", SCENE_JSON_VERSION)
	write_num(&b, app.window_size.w)
	fmt.sbprintf(&b, ",\"h\":")
	write_num(&b, app.window_size.h)
	fmt.sbprintf(&b, "}},\"commands\":[")

	for cmd, i in app.commands {
		if i > 0 {
			strings.write_byte(&b, ',')
		}
		fmt.sbprintf(&b, "{{\"kind\":\"%s\",\"x\":", command_kind_name(cmd.kind))
		write_num(&b, cmd.frame.x)
		fmt.sbprintf(&b, ",\"y\":")
		write_num(&b, cmd.frame.y)
		fmt.sbprintf(&b, ",\"w\":")
		write_num(&b, cmd.frame.w)
		fmt.sbprintf(&b, ",\"h\":")
		write_num(&b, cmd.frame.h)
		fmt.sbprintf(
			&b,
			",\"color\":\"#%02x%02x%02x\",\"radius\":",
			cmd.color.r,
			cmd.color.g,
			cmd.color.b,
		)
		write_num(&b, cmd.radius)
		fmt.sbprintf(&b, ",\"fontSize\":")
		write_num(&b, cmd.font_size)
		fmt.sbprintf(&b, ",\"bold\":%s,\"centered\":%s", cmd.font_weight == .Bold ? "true" : "false", cmd.centered ? "true" : "false")
		if cmd.kind == .Text {
			fmt.sbprintf(&b, ",\"text\":\"")
			write_json_escaped(&b, cmd.text)
			fmt.sbprintf(&b, "\"")
		}
		fmt.sbprintf(&b, ",\"id\":%d,\"widget\":\"%s\"}}", cmd.id, widget_kind_name(cmd.widget_kind))
	}

	fmt.sbprintf(&b, "]}}")
	return strings.to_string(b)
}

command_kind_name :: proc(kind: Command_Kind) -> string {
	switch kind {
	case .Clear:
		return "clear"
	case .Rect:
		return "rect"
	case .Rounded_Rect:
		return "roundedRect"
	case .Text:
		return "text"
	case .Line:
		return "line"
	}
	return "rect"
}

widget_kind_name :: proc(kind: Widget_Kind) -> string {
	switch kind {
	case .Box:
		return "box"
	case .Column:
		return "column"
	case .Row:
		return "row"
	case .Text:
		return "text"
	case .Button:
		return "button"
	case .Checkbox:
		return "checkbox"
	case .Slider:
		return "slider"
	case .Text_Input:
		return "textInput"
	case .Spacer:
		return "spacer"
	case .Divider:
		return "divider"
	}
	return "box"
}

// write_num writes a float rounded to two decimals, trimmed ("360",
// "49.5", "92.75"). Done by hand so the JSON never depends on fmt float
// verb quirks, and so webtest/scene.json compares cleanly.
write_num :: proc(b: ^strings.Builder, v: f32) {
	if v == 0 {
		strings.write_byte(b, '0')
		return
	}
	neg := v < 0
	av := neg ? -v : v
	whole := int(av)
	frac := int((av - f32(whole)) * 100 + 0.5)
	if frac == 100 {
		whole += 1
		frac = 0
	}
	if neg {
		strings.write_byte(b, '-')
	}
	fmt.sbprintf(b, "%d", whole)
	if frac == 0 {
		return
	}
	if frac % 10 == 0 {
		fmt.sbprintf(b, ".%d", frac / 10)
	} else {
		fmt.sbprintf(b, ".%02d", frac)
	}
}

write_json_escaped :: proc(b: ^strings.Builder, s: string) {
	for i in 0 ..< len(s) {
		c := s[i]
		switch c {
		case '"':
			strings.write_string(b, "\\\"")
		case '\\':
			strings.write_string(b, "\\\\")
		case '\n':
			strings.write_string(b, "\\n")
		case '\r':
			strings.write_string(b, "\\r")
		case '\t':
			strings.write_string(b, "\\t")
		case:
			if c < 0x20 {
				fmt.sbprintf(b, "\\u%04x", int(c))
			} else {
				strings.write_byte(b, c)
			}
		}
	}
}
