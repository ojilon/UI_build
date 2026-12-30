# Restructure note — Odin tree mirrors the Go tree

Branch: `restructure/odin-go-parallel`

## Why

Milestone 1 put everything under one flat `odin/` folder. That was fine for
getting the first PC library working, but it made it hard to see progress
against the original Go implementation.

This branch keeps `reference/go/` frozen and intact, and re-organises the
active Odin implementation so its folder layout mirrors the Go tree. The
mapping rule is now simple:

> Replace the prefix `reference/go/` with `odin/` to go from the Go
> reference to the matching Odin code. If the Odin folder does not exist
> yet, that piece has not been ported yet.

## Target layout

```
reference/go/                       # frozen Go reference (unchanged)
odin/                               # active Odin implementation (mirrors reference/go/)
  ui/                               # core library: widgets, signals, layout, render, events
  internal/
    platform/                       # Win32/GDI backend + non-Windows stub
    mobile/
      android/                      # Android Scaffold Studio project (Java + XML + Odin JNI + Gradle)
  examples/
    counter-native/                 # port of Go examples/counter-native
    hello/                          # native-window variant of Go examples/hello
    scene-dump/                     # Odin-only headless scene JSON generator
  ffi/                              # C ABI library (matches Go ffi/)
  native/
    zig/                            # tiny isolated Zig native module (matches Go native/)
  webtest/                          # Odin-only TypeScript browser test harness
  scripts/                          # Odin-only local build scripts
  README.md, ARCHITECTURE.md, PORTING.md, STATUS.md, CLEANUP.md, RESTRUCTURE.md
```

## What moves where

| Before | After | Why |
|---|---|---|
| `odin/uib/` | `odin/ui/` | Maps directly to Go `ui/`; Odin package is now `ui` |
| `odin/platform_windows/` | `odin/internal/platform/` | Sits at Go's `internal/platform` / backend path |
| `odin/examples/counter/` | `odin/examples/counter-native/` | Same folder name as Go `examples/counter-native/` |
| `odin/examples/hello_window/` | `odin/examples/hello/` | Same folder name as Go `examples/hello/` (native window variant) |
| `odin/examples/scene_dump/` | `odin/examples/scene-dump/` | Consistent with Go's kebab-case example names |
| `odin/native_zig/` | `odin/native/zig/` | Mirrors Go's `native/` tree, visible as a native-module slot |
| `odin/ffi/` | `odin/ffi/` | Already matches Go `ffi/` |
| `odin/android/java_xml_odin_jni/` | `odin/internal/mobile/android/` | Maps directly to Go `internal/mobile/android/`; stays Scaffold Studio shape (`java_xml_odin_jni`) with Java + XML + Odin JNI + Gradle |
| `odin/webtest/` | `odin/webtest/` | Odin-only browser harness (no Go twin) |
| `odin/scripts/` | `odin/scripts/` | Odin-only build helper |
| `odin/*.md` | `odin/*.md` | Port documentation stays at the Odin root |

No Go code is moved, edited, or deleted. No Rust or Kotlin is added; Rust
is already gone and Android stays Java-first.

## Result / verification

The moves above are complete on this branch. Verification results (Odin
unit tests, Windows counter/hello builds + start check, scene JSON match,
webtest parity, Zig module, Android XML) are recorded in
[STATUS.md](STATUS.md). `reference/go/` is untouched; Odin CI
(`.github/workflows/odin.yml`) runs the same jobs against the new paths.
