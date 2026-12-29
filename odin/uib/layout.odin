package uib

// Flex layout: measure bottom-up, then arrange top-down.
//
// This is the small core of MyGo's layout story (flexbox row/column with
// gap, padding, align and justify — see style package). It is intentionally
// a readable subset, not a full CSS engine:
//
//   - Column stacks children vertically, Row horizontally.
//   - A child's measured size comes from its kind (text metrics come from
//     the app's measure proc, so tests can use deterministic numbers and
//     the Windows backend can use real font metrics later).
//   - Explicit width/height (-1 = auto) wins over measured size.
//   - grow shares leftover main-axis space proportionally.
//   - align aligns on the cross axis; justify distributes leftover
//     main-axis space when nothing grows.
//   - margin is space around a child, padding space inside a container.
//
// Everything is f32 logical pixels. layout_app is pure with respect to the
// widget tree + window size, which is what makes it unit-testable and what
// lets the TypeScript web harness mirror the exact same numbers.

default_measure_text :: proc(text: string, font_size: f32, weight: Weight) -> Size {
	if len(text) == 0 {
		return Size{w = 0, h = font_size * 1.3}
	}
	factor: f32 = 0.55
	if weight == .Bold {
		factor = 0.60
	} else if weight == .Medium {
		factor = 0.57
	}
	w := f32(rune_count(text)) * font_size * factor
	return Size{w = w, h = font_size * 1.3}
}

measure_widget :: proc(app: ^App, w: ^Widget) -> Size {
	if !w.visible {
		w.measured = Size{}
		return w.measured
	}

	size: Size
	switch w.kind {
	case .Text:
		size = app.measure_text(w.text, w.font_size, w.font_weight)
	case .Button:
		ts := app.measure_text(w.text, w.font_size, w.font_weight)
		size = Size {
			w = ts.w + w.padding.left + w.padding.right,
			h = max(ts.h + w.padding.top + w.padding.bottom, 28),
		}
	case .Checkbox:
		ts := app.measure_text(w.text, w.font_size, w.font_weight)
		size = Size{w = ts.w + 28, h = max(ts.h, 20)}
	case .Slider:
		size = Size{w = 160, h = 20}
	case .Text_Input:
		label := w.text
		if len(label) == 0 {
			label = w.placeholder
		}
		ts := app.measure_text(label, w.font_size, w.font_weight)
		size = Size {
			w = max(ts.w + w.padding.left + w.padding.right, 140),
			h = max(ts.h + w.padding.top + w.padding.bottom, 30),
		}
	case .Spacer:
		size = Size{w = 0, h = 0}
	case .Divider:
		size = Size{w = 0, h = 1}
	case .Box:
		size = measure_stack(app, w, .Column, stack_mode = .Max)
	case .Column:
		size = measure_stack(app, w, .Column)
	case .Row:
		size = measure_stack(app, w, .Row)
	}

	if w.width >= 0 {
		size.w = w.width
	}
	if w.height >= 0 {
		size.h = w.height
	}
	w.measured = size
	return size
}

Stack_Mode :: enum {
	Sum,
	Max,
}

// measure_stack measures children and combines them along `axis`
// (Sum: lengths add up, cross sizes take the max — Column/Row. Max: both
// axes take the max — Box.)
measure_stack :: proc(app: ^App, w: ^Widget, axis: Widget_Kind, stack_mode := Stack_Mode.Sum) -> Size {
	main_total: f32 = 0
	cross_max: f32 = 0
	visible_count := 0

	for child in w.children {
		if !child.visible {
			continue
		}
		cs := measure_widget(app, child)
		if visible_count > 0 {
			main_total += w.gap
		}
		visible_count += 1
		if axis == .Column {
			main_total += cs.h + child.margin.top + child.margin.bottom
			cross_max = max(cross_max, cs.w + child.margin.left + child.margin.right)
		} else {
			main_total += cs.w + child.margin.left + child.margin.right
			cross_max = max(cross_max, cs.h + child.margin.top + child.margin.bottom)
		}
	}

	pad_main: f32 = 0
	pad_cross: f32 = 0
	if axis == .Column {
		pad_main = w.padding.top + w.padding.bottom
		pad_cross = w.padding.left + w.padding.right
	} else {
		pad_main = w.padding.left + w.padding.right
		pad_cross = w.padding.top + w.padding.bottom
	}

	if stack_mode == .Max {
		return Size{w = cross_max + pad_cross, h = main_total + pad_main}
	}
	if axis == .Column {
		return Size{w = cross_max + pad_cross, h = main_total + pad_main}
	}
	return Size{w = main_total + pad_main, h = cross_max + pad_cross}
}

arrange_widget :: proc(w: ^Widget, frame: Rect) {
	w.frame = frame
	if w.kind != .Column && w.kind != .Row && w.kind != .Box {
		return
	}
	axis := w.kind
	if axis == .Box {
		axis = .Column
	}
	arrange_stack(w, rect_inset(frame, w.padding), axis)
}

arrange_stack :: proc(w: ^Widget, content: Rect, axis: Widget_Kind) {
	vertical := axis == .Column
	content_main: f32 = vertical ? content.h : content.w
	content_cross: f32 = vertical ? content.w : content.h
	main_start: f32 = vertical ? content.y : content.x
	cross_start: f32 = vertical ? content.x : content.y

	// Visible children, in order.
	kids: [dynamic]^Widget
	defer delete(kids)
	for child in w.children {
		if child.visible {
			append(&kids, child)
		}
	}
	if len(kids) == 0 {
		return
	}

	fixed: f32 = 0
	total_grow: f32 = 0
	for child in kids {
		m_main := vertical ? (child.margin.top + child.margin.bottom) : (child.margin.left + child.margin.right)
		fixed += (vertical ? child.measured.h : child.measured.w) + m_main
		total_grow += child.grow
	}
	if len(kids) > 1 {
		fixed += w.gap * f32(len(kids) - 1)
	}

	remaining := content_main - fixed
	leftover := remaining
	if remaining > 0 && total_grow > 0 {
		leftover = 0 // grow children consume everything
	}
	if leftover < 0 {
		leftover = 0
	}

	cursor := main_start
	extra_gap: f32 = 0
	switch w.justify {
	case .Start:
	case .Center:
		cursor += leftover / 2
	case .End:
		cursor += leftover
	case .Space_Between:
		if len(kids) > 1 {
			extra_gap = leftover / f32(len(kids) - 1)
		}
	case .Space_Around:
		unit := leftover / f32(len(kids))
		cursor += unit / 2
		extra_gap = unit
	}

	for child in kids {
		m_start := vertical ? child.margin.top : child.margin.left
		m_end := vertical ? child.margin.bottom : child.margin.right
		m_cross_start := vertical ? child.margin.left : child.margin.top
		m_cross_end := vertical ? child.margin.right : child.margin.bottom

		main_size := vertical ? child.measured.h : child.measured.w
		if remaining > 0 && child.grow > 0 && total_grow > 0 {
			main_size += remaining * child.grow / total_grow
		}
		cursor += m_start

		// Cross size: explicit measured size, unless stretching.
		explicit := vertical ? (child.width >= 0) : (child.height >= 0)
		cross_size := vertical ? child.measured.w : child.measured.h
		if w.align == .Stretch && !explicit {
			cross_size = max(0, content_cross - m_cross_start - m_cross_end)
		}
		cross_pos := cross_start + m_cross_start
		avail_cross := content_cross - m_cross_start - m_cross_end
		switch w.align {
		case .Start, .Stretch:
		case .Center:
			cross_pos += max(0, (avail_cross - cross_size) / 2)
		case .End:
			cross_pos += max(0, avail_cross - cross_size)
		}

		child_frame: Rect
		if vertical {
			child_frame = Rect{x = cross_pos, y = cursor, w = cross_size, h = main_size}
		} else {
			child_frame = Rect{x = cursor, y = cross_pos, w = main_size, h = cross_size}
		}
		arrange_widget(child, child_frame)

		cursor += main_size + m_end + w.gap + extra_gap
	}
}

// layout_app measures and arranges the whole tree for a window of the
// given size. Call it after every rebuild and on every resize.
layout_app :: proc(app: ^App, window_size: Size) {
	app.window_size = window_size
	if app.root == nil {
		return
	}
	measure_widget(app, app.root)
	arrange_widget(app.root, Rect{x = 0, y = 0, w = window_size.w, h = window_size.h})
}
