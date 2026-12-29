# Porting map — Go tree → Odin tree

The Go implementation at the repo root is the *reference*. This file maps
each relevant piece to its Odin home and states what is ported, stubbed,
or deferred. Nothing in the Go tree is deleted by this port milestone:
pieces move over one at a time, each landing with tests, and the Go
original is retired only after its Odin twin is solid (per the port plan).

## Native UI core (`ui/`, `style/`, `internal/reactive`, `internal/scene`)

| Go | Odin | Status |
|---|---|---|
| `ui.NewSignal`, `Signal.Update` | `uib/signal.odin` `Signal($T)` + `signal_get/set/update` | Ported (rebuild-model; no per-element subscriptions yet) |
| `ui.Column/Row`, `style` (gap/padding/align/justify/fill) | `uib/widget.odin` builders + setters, `uib/layout.odin` flex | Ported (flex subset: grow/align/justify/gap/padding/margin, explicit sizes) |
| `ui.Text/Textf`, `ui.Button/PrimaryButton` | `uib.text/button/primary_button` | Ported |
| `ui.Checkbox`, `ui.Slider`, `ui.TextInput` (basic) | `uib.checkbox/slider/text_input` + editing in `uib/events.odin` | Ported (single-line; no IME/undo/selection yet) |
| `ui.Shortcut` (↑/↓ in counter) | `uib.add_shortcut` + `dispatch_key` | Ported |
| `ui.Tester` (headless click/key tests) | direct `dispatch_*` calls in `uib/uib_test.odin` | Ported (same counter script as `examples/counter-native/*_test.go`) |
| Renderers (`internal/gpu/*`, `internal/scene`, shaders) | `uib/render.odin` command list; GDI painter in `platform_windows/` | Ported as command list + software backend; GPU backend deferred |
| Text shaping/IME/accessibility, virtualized lists, editor/richtext/markdown widgets… | — | Deferred (post-milestone; widget-by-widget) |

## App/window shell (`app.go`, `window.go`, `internal/platform/*`)

| Go | Odin | Status |
|---|---|---|
| `mygo.App.Run/WhenReady`, `WindowOptions` | `uib.create_app` + `Window_Options`, `platform_windows.run_window` | Ported (single-window core; multi-window is just more `run_window` state) |
| Windows platform backend (WebView2/GPU host) | `platform_windows/window_windows.odin` over `core:sys/windows` | Ported for the native-UI path; WebView2 host deferred (web mode = TS harness today) |
| macOS/Linux/mobile backends | stubs returning `Unsupported_Platform` | Deferred |

## Web frontend path (`bridge.go`, `ipc.go`, generated TS client)

| Go | Odin/TS | Status |
|---|---|---|
| Generated typed TS client (`mygo.call`) | `webtest/src/client.ts` `UibClient` + typed `Counter` bindings | Ported as hand-written twin; generator comes with the Odin service registry |
| WebView2/WKWebView/WebKitGTK hosts | — | Deferred (native path first, per plan) |

## Native modules (`native/`, `examples/rust-native`, plugin native libs)

| Go/Rust | Odin/Zig | Status |
|---|---|---|
| Rust native module example | `native_zig/` Zig shared lib + C harness check | Ported (Zig template; Rust removed from the new tree) |
| Zig-built libs (terminal/sqlite plugins) | same pattern via `native_zig` | Template ported; modules themselves deferred |

## Desktop APIs (`dialog.go`, `clipboard.go`, `menu.go`, tray…)

Deferred wholesale for milestone 1 except what's needed to open/close a
window and handle input. Port order after the GPU backend: dialogs →
clipboard → menus → notifications → tray. Each is a predictable
`platform_windows` addition (Win32 has first-class APIs for all of them)
behind small `uib`-level procedures.

## Android (`internal/mobile/{android,ios}`, `ui/mobile`)

| Go | Odin/Java | Status |
|---|---|---|
| Kotlin host + wire protocol | `android/java_xml_odin_jni/` Java Activity + XML + Odin JNI | Skeleton (Scaffold Studio shape; see its README) |
| Swift/Kotlin phone widgets | — | Deferred |

## Examples

| Go | Odin | Status |
|---|---|---|
| `examples/counter-native` | `examples/counter` (+ headless twins in tests/harness) | Ported |
| `examples/hello` (web page + bound method) | `examples/hello_window` (native window) + `webtest` IPC stub | Ported in spirit |
| gallery/editor/terminal/… | — | Deferred, by widget-ripeness |

## Tooling (`cmd/mygo` CLI)

Deferred. The Odin tree builds with plain `odin build/run/test` today;
a `uibuild` CLI (init/dev/build, modelled on Scaffold Studio's
`asstudio`) is a later milestone, not a blocker for the library.
