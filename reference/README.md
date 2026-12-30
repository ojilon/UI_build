# reference/ — frozen history, not the active implementation

Everything under `reference/go/` is the **original Go implementation**
(MyGo, forked from [egoist/mygo](https://github.com/egoist/mygo)),
quarantined here when the repository became Odin-primary. It is kept
readable — pure `git mv`, file history preserved with `git log --follow` —
so remaining pieces can be ported to Odin against a working reference.

The active Odin tree in [`../odin/`](../odin/README.md) mirrors this Go
tree **folder-for-folder**: replace the `reference/go/` prefix with
`odin/` to find the matching Odin code (or notice that the Odin folder
does not exist yet). See [`../odin/PORTING.md`](../odin/PORTING.md) and
[`../odin/RESTRUCTURE.md`](../odin/RESTRUCTURE.md).

Rules:

- **Do not build, test, or extend this code.** No CI runs against it,
  there is no Go toolchain requirement for this repo any more, and its
  dependencies (see `reference/go/go.mod`) are not maintained.
- **Do not patch behaviour here.** If you need a feature, port it into the
  matching path under `odin/` (see `../odin/PORTING.md`) and leave the Go
  original as the historical version.
- Rust leftovers and Bun/TS tooling that served the Go apps were
  **deleted**, not quarantined (`benchmarks/`, `website/`, `packages/`,
  `scripts/*.ts`, root Bun files, all `*.rs`) — they remain recoverable
  from git history. See `../odin/CLEANUP.md` for the full inventory.

The active implementation is [`../odin/`](../odin/README.md).
