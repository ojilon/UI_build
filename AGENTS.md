# AGENTS.md — working on this repo (Odin-primary)

This repository is the **Odin port of UI_build / MyGo**. The active
implementation lives in `odin/` and mirrors the frozen Go reference under
`reference/go/` folder-for-folder: replace the `reference/go/` prefix with
`odin/` to find the matching Odin code (for example
`reference/go/ui/` ↔ `odin/ui/`,
`reference/go/internal/mobile/android/` ↔
`odin/internal/mobile/android/`). Read the Go tree when porting, but do
not add features to it and do not build on it.

## Read first

- `odin/STATUS.md` — current progress, verification log, next steps.
- `odin/RESTRUCTURE.md` — the parallel-layout rule and move log.
- `odin/CLEANUP.md` — what happened to every Go package and why.
- `odin/ARCHITECTURE.md` — how views become pixels (commands → backends).
- `odin/PORTING.md` — Go path/feature ↔ Odin correspondence map.

## Languages (strict)

- **Odin** (latest release; `dev-2026-12a` at time of writing) — primary.
- **TypeScript** — only in `odin/webtest/` (harness + typed client stub).
- **Zig** — only small isolated native modules under `odin/native/zig/`.
- **C** — only FFI headers/ABI (`odin/ffi/`).
- **Java / XML / Gradle** — only the Android skeleton, in Android
  Scaffold Studio shape (`odin/internal/mobile/android/`, runtime
  `java_xml_odin_jni`; Java-first, no Kotlin).
- **No Go, no Rust, no Bun** in anything new. Go code under
  `reference/go/` is history, not a dependency.

## Rules

1. **Keep Odin CI green.** `.github/workflows/odin.yml` is the only CI:
   Windows (check/test/build counter+hello+FFI, scene compare), Linux
   (check/test/scene), webtest, zig. Run what you can locally:
   `odin test odin/ui`, `cd odin/webtest && npm test`,
   `cd odin/native/zig && zig build test`.
2. **`odin check` on libraries needs `-no-entry-point`** (e.g.
   `odin check odin/ui -no-entry-point`). `odin test` does not.
3. **Small, pushable steps.** Commit with `odin:` or `cleanup:` prefix,
   push immediately, and update `odin/STATUS.md` in the same step when
   status changes. Never write `[skip ci]` in a commit message.
4. **Architecture invariants:** views build widget trees from signals;
   backends only consume the flat render-command list / scene JSON.
   Layout numbers are contracts — `odin/ui/ui_test.odin` and
   `odin/webtest/src/scene.test.ts` must agree (CI compares the
   Odin-generated `scene.json` against the committed copy).
5. **Signals:** pass the type explicitly at call sites
   (`ui.signal_get(int, s)`), and use *named* procs for
   `signal_update`, not inline literals (Odin generic inference limits).
6. **Handlers are `(proc, user_data)` pairs** — no closures. Keep app
   state in a struct; copy widget state (text input text/cursor,
   checkbox, slider) into it in `on_change` handlers before rebuilds.
7. **`reference/go/` is frozen.** Port pieces from `reference/go/<path>`
   into the matching `odin/<path>` (update `PORTING.md`); never patch Go
   behaviour in place. Prefer adding new Odin-only tools at the Odin root
   (`odin/webtest/`, `odin/scripts/`) and document them.
8. Beginner-friendly code and comments: explain *why*, prefer clear
   names over cleverness, keep procs small.

## Priority order (from STATUS.md)

PC/desktop first (GPU painter → DPI/font metrics → Linux backend under
`odin/internal/platform/` → more widgets → WebView host → desktop APIs),
Android second (`odin/internal/mobile/android/`). When in doubt, check
`odin/STATUS.md` "Next steps" before starting new work.
