# native/zig — tiny Zig native modules

Maps to the Go reference's `reference/go/native/` tree (which contains the
Rust/Roundtrip native-module examples). This is the one place Zig is
allowed in the Odin port: small, isolated native helpers with a C ABI,
replacing the Rust pieces of the Go tree (`examples/rust-native`, native
plugin libraries). Everything else is Odin (+ TypeScript for the web
harness/client, Java/XML for Android, C headers for FFI).

## Build & test

```sh
cd odin/native/zig
zig build        # -> zig-out/lib/libuibuild_zig.so (or .dll/.dylib)
zig build test
```

## Use from Odin

```odin
foreign import zig_lib "native/zig/libuibuild_zig.lib" // path per your build

@(default_calling_convention = "c")
foreign zig_lib {
	counter_apply :: proc(action: i32, count: i32) -> i32 ---
}
```

(Adjust the import path/library name to your OS build output; the point is
the shape: a few `@export`s in Zig, a `foreign` block in Odin, no build
system coupling beyond linking the shared library.)

## Exports (`src/counter.zig`)

| Function | Meaning |
|---|---|
| `uibuild_zig_add(a, b)` | sanity check |
| `uibuild_zig_counter_apply(action, count)` | inc/dec/reset rules (action codes shared with `odin/ffi/uib.h`) |
| `uibuild_zig_clamp01(v)` | slider-value clamp, NaN-safe |

This is a *native module* in MyGo's sense, at skeleton scale: future
modules (SQLite, terminal VT, …) follow the same pattern — Zig library,
C ABI, Odin `foreign` block, `package.json`-style manifest later.
