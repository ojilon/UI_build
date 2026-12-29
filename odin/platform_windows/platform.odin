package platform_windows

// Platform backends turn an app's render commands into a real window.
// This package is the Win32 backend: pure Odin over core:sys/windows.
// window_windows.odin is the implementation (build-tagged `windows`);
// window_other.odin is the stub that lets the package type-check and give
// a clear error everywhere else, so `odin check` stays green on Linux/macOS
// while the real backend is developed on/for Windows.

Error :: enum {
	None,
	Invalid_App,
	Unsupported_Platform,
	Window_Class_Failed,
	Window_Create_Failed,
}

error_string :: proc(e: Error) -> string {
	switch e {
	case .None:
		return "no error"
	case .Invalid_App:
		return "app is nil"
	case .Unsupported_Platform:
		return "the native window backend is Windows-only in this milestone; run on Windows, or use the web test harness (odin/webtest)"
	case .Window_Class_Failed:
		return "RegisterClassExW failed"
	case .Window_Create_Failed:
		return "CreateWindowExW failed"
	}
	return "unknown error"
}
