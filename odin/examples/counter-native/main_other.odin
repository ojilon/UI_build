#+build !windows
package main

import "core:fmt"

// The native window backend is Windows-only in this milestone. The same
// view logic is exercised headlessly by `odin test odin/ui` and previewed
// on any OS by the web harness in odin/webtest.
main :: proc() {
	fmt.println("counter (Odin port): run this example on Windows:")
	fmt.println("  odin run odin/examples/counter-native")
	fmt.println("On this OS, try: odin test odin/ui  —  or open odin/webtest.")
}
