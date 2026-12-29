package uib

// Signals: the state primitive ported from MyGo's `ui.NewSignal`.
//
// In MyGo a view runs once and a Text bound to a signal updates itself when
// the signal changes. In this first Odin port the render model is simpler
// and more predictable for a backend-driven GUI: the view proc rebuilds the
// widget tree after every input event, and signals are plain typed cells
// that hold the app's state between rebuilds. That keeps headless tests and
// the web harness trivial (set a signal, ask again, read the new text) and
// leaves room for subscription-based updates later without changing the API
// app code uses: get / set / update.

Signal :: struct($T: type) {
	value: T,
}

signal_new :: proc($T: type, initial: T, allocator := context.allocator) -> ^Signal(T) {
	s := new(Signal(T), allocator)
	s.value = initial
	return s
}

signal_get :: proc(s: ^Signal($T)) -> T {
	return s.value
}

signal_set :: proc(s: ^Signal($T), value: T) {
	s.value = value
}

// update applies fn to the current value: `signal_update(n, inc)` where
// `inc :: proc(v: int) -> int`. When you need captured state (the usual
// Odin pattern), keep state in a struct and write a small named proc.
signal_update :: proc(s: ^Signal($T), fn: proc(value: T) -> T) -> T {
	s.value = fn(s.value)
	return s.value
}
