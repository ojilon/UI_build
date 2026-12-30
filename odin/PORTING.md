# Porting map — Go tree → Odin tree

The Go implementation under `reference/go/` is the *reference*. The active
Odin implementation under `odin/` mirrors it folder-for-folder: replace
the `reference/go/` prefix with `odin/` to find the matching Odin code.
Nothing in the Go tree is deleted by the port; pieces move over one at a
time, each landing with tests, and the Go original stays frozen as history.

## Path map (`reference/go/…` → `odin/…`)

| Go reference | Odin implementation | Status |
|---|---|---|
| `reference/go/ui/` | `odin/ui/` (`package ui`) | Partial — core widgets, signals, layout, render commands, events, app shell |
| `reference/go/app.go`, `window.go` | `odin/ui/app.odin`, `types.odin` | App/window options subset; single window; rebuild model |
| `reference/go/internal/platform/`, `internal/windows/`, `backend_windows.go` | `odin/internal/platform/` | Win32/GDI backend ported (`window_windows.odin`); non-Windows stub returns `Unsupported_Platform` |
| `reference/go/internal/reactive/` | `odin/ui/signal.odin` | Rebuild-model port (no per-element subscriptions yet) |
| `reference/go/internal/scene/`, `internal/gpu/*`, shaders | `odin/ui/render.odin` + `odin/internal/platform/` | Flat command list + scene JSON ported; GDI painter shipped; GPU backend deferred |
| `reference/go/style/` | `odin/ui/widget.odin` style fields/setters | Flex subset ported (grow/align/justify/gap/padding/margin/size) |
| `reference/go/examples/counter-native/` | `odin/examples/counter-native/` | Ported |
| `reference/go/examples/hello/` | `odin/examples/hello/` | Ported in spirit as a native window (Go original is web page + bound method) |
| — (no Go twin) | `odin/examples/scene-dump/` | Odin-only headless scene JSON tool |
| `reference/go/ffi/` | `odin/ffi/` | New C ABI (different purpose from Go purego loader) |
| `reference/go/native/` (incl. `native/internal/roundtrip/zig/`) | `odin/native/zig/` | Zig template ported (Rust removed from active tree) |
| `reference/go/internal/mobile/android/` | `odin/internal/mobile/android/` | Skeleton in Scaffold Studio shape (`java_xml_odin_jni`: Java + XML + Odin JNI + Gradle; Java direction, no Kotlin) |
| `reference/go/apptest/` | `odin/ui/ui_test.odin` + `odin/webtest/` | Headless unit-test driver + browser parity harness |
| `reference/go/docs/`, `docs-zh/` | `odin/README.md`, `ARCHITECTURE.md`, `PORTING.md`, `STATUS.md` | Port docs (not a 1:1 mirror) |
| `reference/go/cmd/mygo/` | — (`odin/scripts/` is only a local helper) | CLI deferred |
| Other Go packages (`audio/`, `plugins/`, `protocol/`, `i18n/`, …) | — | Not yet ported; see feature tables below |

Odin-only directories with no Go twin: `odin/webtest/` (TypeScript browser
harness), `odin/scripts/` (local build helper), and the port docs.

## Native UI core (`ui/`, `style/`, `internal/reactive`, `internal/scene`)

| Go | Odin | Status |
|---|---|---|
| `ui.NewSignal`, `Signal.Update` | `odin/ui/signal.odin` `Signal($T)` + `signal_get/set/update` | Ported (rebuild-model; no per-element subscriptions yet) |
| `ui.Column/Row`, `style` (gap/padding/align/justify/fill) | `odin/ui/widget.odin` builders + setters, `odin/ui/layout.odin` flex | Ported (flex subset: grow/align/justify/gap/padding/margin, explicit sizes) |
| `ui.Text/Textf`, `ui.Button/PrimaryButton` | `odin/ui` `text/button/primary_button` | Ported |
| `ui.Checkbox`, `ui.Slider`, `ui.TextInput` (basic) | `odin/ui` `checkbox/slider/text_input` + editing in `odin/ui/events.odin` | Ported (single-line; no IME/undo/selection yet) |
| `ui.Shortcut` (↑/↓ in counter) | `odin/ui` `add_shortcut` + `dispatch_key` | Ported |
| `ui.Tester` (headless click/key tests) | direct `dispatch_*` calls in `odin/ui/ui_test.odin` | Ported (same counter script as `reference/go/examples/counter-native/*_test.go`) |
| Renderers (`internal/gpu/*`, `internal/scene`, shaders) | `odin/ui/render.odin` command list; GDI painter in `odin/internal/platform/` | Ported as command list + software backend; GPU backend deferred |
| Text shaping/IME/accessibility, virtualized lists, editor/richtext/markdown widgets… | — | Deferred (post-milestone; widget-by-widget) |

## App/window shell (`app.go`, `window.go`, `internal/platform/*`)

| Go | Odin | Status |
|---|---|---|
| `mygo.App.Run/WhenReady`, `WindowOptions` | `odin/ui` `create_app` + `Window_Options`, `odin/internal/platform` `run_window` | Ported (single-window core; multi-window is just more `run_window` state) |
| Windows platform backend (WebView2/GPU host) | `odin/internal/platform/window_windows.odin` over `core:sys/windows` | Ported for the native-UI path; WebView2 host deferred (web mode = TS harness today) |
| macOS/Linux/mobile backends | stubs returning `Unsupported_Platform` | Deferred |

## Web frontend path (`bridge.go`, `ipc.go`, generated TS client)

| Go | Odin/TS | Status |
|---|---|---|
| Generated typed TS client (`mygo.call`) | `odin/webtest/src/client.ts` `UibClient` + typed `Counter` bindings | Ported as hand-written twin; generator comes with the Odin service registry |
| WebView2/WKWebView/WebKitGTK hosts | — | Deferred (native path first, per plan) |

## Native modules (`native/`, `examples/rust-native`, plugin native libs)

| Go/Rust | Odin/Zig | Status |
|---|---|---|
| Rust native module example | `odin/native/zig/` Zig shared lib + C harness check | Ported (Zig template; Rust removed from the new tree) |
| Zig-built libs (terminal/sqlite plugins) | same pattern via `odin/native/zig/` | Template ported; modules themselves deferred |

## Desktop APIs (`dialog.go`, `clipboard.go`, `menu.go`, tray…)

Deferred wholesale for milestone 1 except what's needed to open/close a
window and handle input. Port order after the GPU backend: dialogs →
clipboard → menus → notifications → tray. Each is a predictable
`odin/internal/platform/` addition (Win32 has first-class APIs for all of
them) behind small `odin/ui`-level procedures.

## Android (`internal/mobile/{android,ios}`, `ui/mobile`)

| Go | Odin/Java | Status |
|---|---|---|
| Kotlin host + wire protocol | `odin/internal/mobile/android/` Java Activity + XML + Odin JNI | Skeleton (Scaffold Studio shape; see its README). Direction is Java, not Kotlin |
| Swift/Kotlin phone widgets | — | Deferred |

## Examples

| Go | Odin | Status |
|---|---|---|
| `examples/counter-native` | `odin/examples/counter-native/` (+ headless twins in tests/harness) | Ported |
| `examples/hello` (web page + bound method) | `odin/examples/hello/` (native window) + `odin/webtest/` IPC stub | Ported in spirit |
| gallery/editor/terminal/… | — | Deferred, by widget-ripeness |

## Tooling (`cmd/mygo` CLI)

Deferred. The Odin tree builds with plain `odin build/run/test` today;
a `uibuild` CLI (init/dev/build, modelled on Scaffold Studio's
`asstudio`) is a later milestone, not a blocker for the library.
