# Cleanup inventory — phasing out the Go tree

Goal: the repository becomes **Odin-primary**. The original Go
implementation (MyGo) is quarantined under `reference/go/` — frozen,
not built by CI, kept readable — and everything that only served the Go
apps (Rust, Bun/TS tooling, Go CI, benchmark harnesses) is deleted.
`odin/` is the active implementation; see [STATUS.md](STATUS.md) for
the Odin side's own status and [PORTING.md](PORTING.md) for the
piece-by-piece correspondence.

> **Path note (post-restructure, 2026-12-30):** the Odin tree now mirrors
> `reference/go/` folder-for-folder. Old flat Odin paths in this historical
> inventory map as: `odin/uib/` → `odin/ui/`, `odin/platform_windows/` →
> `odin/internal/platform/`, `odin/native_zig/` → `odin/native/zig/`,
> `odin/examples/counter/` → `odin/examples/counter-native/`,
> `odin/examples/hello_window/` → `odin/examples/hello/`,
> `odin/examples/scene_dump/` → `odin/examples/scene-dump/`,
> `odin/android/java_xml_odin_jni/` → `odin/internal/mobile/android/`.
> See [RESTRUCTURE.md](RESTRUCTURE.md).

## Inventory (2026-12-29, before the move)

| Path | Files ≈ | Odin counterpart | Disposition |
|---|---:|---|---|
| `odin/` | 48 | — (the port itself) | **Stays at root — primary** |
| root `*.go` (app/window/IPC/menus/dialogs/…) | ~210 | `ui/app.odin`, `internal/platform/` (native path); webview/IPC deferred | → `reference/go/` |
| `go.mod`, `go.sum` | 2 | none (Odin needs no module file) | → `reference/go/` |
| `ui/` | 1373 | `ui/widget.odin`, `layout.odin`, `signal.odin`, `events.odin` (core widgets; advanced widgets deferred) | → `reference/go/` |
| `internal/` | 1627 | `internal/platform/` (Win32/GDI); GPU/mobile/webview backends deferred | → `reference/go/` |
| `cmd/` (`mygo` CLI) | 170 | none yet (plain `odin build/run/test` today) | → `reference/go/` |
| `style/` | 19 | style fields/setters on `ui.Widget` | → `reference/go/` |
| `apptest/` | 5 | `ui/ui_test.odin` + webtest (headless Tester role) | → `reference/go/` |
| `audio/` | 69 | none yet | → `reference/go/` |
| `i18n/`, `locales/` | 59 | none yet | → `reference/go/` |
| `netproxy/`, `protocol/`, `transfer/` | 22 | none yet | → `reference/go/` |
| `ffi/` (Go purego loader) | 9 | `odin/ffi/` (new C ABI; different purpose) | → `reference/go/` |
| `native/` (native modules) | 47 | `odin/native/zig/` template (+ `odin/ffi/`) | → `reference/go/`, **except Rust files (deleted)** |
| `plugins/` | 472 | none yet | → `reference/go/` |
| `examples/` (Go) | 188 | `odin/examples/{counter-native,hello,scene-dump}` for counter/hello; rest deferred | → `reference/go/examples/`, **except `examples/rust-native` (deleted)** |
| `docs/`, `docs-zh/` | 285 | `odin/README.md`, `ARCHITECTURE.md`, `PORTING.md` | → `reference/go/` |
| `benchmarks/` (incl. Rust GPUI/ZGUI refs) | 78 | none (Odin benchmarks not yet) | **Deleted** (Rust + competitor harnesses; results preserved in git history) |
| `website/` (Bun docs site) | 117 | none (docs now in `odin/`) | **Deleted** (Bun tooling for Go apps) |
| `packages/` (TS bridge/cli/runtime) | 66 | `odin/webtest/src/client.ts` (minimal typed client) | **Deleted** (Bun workspaces for Go apps) |
| `scripts/*.ts`, `package.json`, `bun.lock`, `tsconfig.json`, `.bun-version`, `mise.toml` | ~15 | `odin/webtest/` keeps its own pinned `package.json` | **Deleted** |
| `examples/rust-native/`, `native/internal/roundtrip/rust/`, all `*.rs` | 34 `.rs` files | `odin/native/zig/` (Zig replaces Rust) | **Deleted** |
| `.github/workflows/{ci,bench,comparison,release,website,contributors}.yml` | 6 | `.github/workflows/odin.yml` | **Deleted with the move** (Go CI no longer the main path) |
| `.github/workflows/odin.yml` | 1 | — | **Stays** (updated triggers) |
| `AGENTS.md` (Go contributor rules) | 1 | new root `AGENTS.md` (Odin rules) | Replaced; old → `reference/go/AGENTS.md` |
| `README.md` (MyGo pitch) | 1 | new root `README.md` (Odin-first) | Rewritten; old → `reference/go/README.md` |
| `.claude/settings.json` | 1 | superseded by root `AGENTS.md` | **Deleted** |
| `LICENSE`, `.gitignore`, `.gitattributes` | 3 | — | Stay at root (`.gitignore` trimmed) |

## Rules during the cleanup

1. `odin/` must stay green throughout: its CI (`odin.yml`) does not
   build any Go code, before or after the move.
2. The move is a pure `git mv` quarantine (content-identical renames),
   so `git log --follow` keeps file history readable.
3. `reference/go/` is **frozen reference**: no new features, no CI.
   If a piece is needed again, port it to Odin (see PORTING.md) rather
   than reviving the Go file.
4. Deletions (Rust/Bun/benchmarks/Go CI) are permanent in the tree but
   remain recoverable from git history (`git show <before-move>:path`).

## Execution log

- 2026-12-29 cleanup: inventory (this file).
- 2026-12-29 cleanup: deleted Rust (`benchmarks/`, `examples/rust-native/`,
  `native/internal/roundtrip/rust/`, all `*.rs`) and Bun/TS scaffolding for
  the Go apps (`website/`, `packages/`, `scripts/`, root `package.json`,
  `bun.lock`, `tsconfig.json`, `.bun-version`, `mise.toml`, `.claude/`).
  The webtest keeps its own minimal TypeScript under `odin/webtest/`.
- 2026-12-29 cleanup: quarantined the Go tree to `reference/go/` (pure
  `git mv`: root `*.go`, `go.mod/go.sum`, `ui/ internal/ cmd/ style/
  apptest/ audio/ i18n/ locales/ docs/ docs-zh/ examples/ ffi/ native/
  netproxy/ plugins/ protocol/ transfer/ testdata/`), deleted Go-only CI
  (`.github/workflows/{ci,bench,comparison,release,website,contributors}.yml`,
  `.github/actions/`, old PR template), rewrote root `README.md` and
  `AGENTS.md` as Odin-first, added `reference/README.md`, trimmed
  `.gitignore`. Root now holds only `odin/`, `reference/`, `.github/`
  (odin.yml), `LICENSE`, `README.md`, `AGENTS.md`.
- 2026-12-29 cleanup: final pass — `.gitattributes` path updated for the
  quarantined tree, CI header records the Go-free guarantee, verified
  zero `*.go` outside `reference/`, zero `*.rs` anywhere, no Bun files.
  Go test files/cmd entrypoints remain only inside the frozen reference.
