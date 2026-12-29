#+build !windows
package main

import "core:fmt"

main :: proc() {
	fmt.println("hello_window (Odin port): run this example on Windows:")
	fmt.println("  odin run odin/examples/hello_window")
}
