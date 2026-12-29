#+build !windows
package platform_windows

import uib "../uib"

// Non-Windows stub: same signature as the Win32 backend, clear error.
// The core library and its tests are platform-neutral; only opening a
// native window is Windows-only so far (Linux/macOS backends are future
// work — see ../ARCHITECTURE.md). Use odin/webtest to evaluate the UI on
// any OS in the meantime.
run_window :: proc(app: ^uib.App) -> Error {
	if app == nil {
		return .Invalid_App
	}
	return .Unsupported_Platform
}
