## What changes

<!-- Odin-first: cite odin/STATUS.md / PORTING.md when porting from reference/go/. -->

## Checklist

- [ ] `odin test odin/ui` passes (and `odin check odin/ui -no-entry-point`)
- [ ] If widgets/layout/rendering changed: `odin/webtest` parity kept (`npm test`), and `scene.json` regenerated via `odin run odin/examples/scene-dump` if the counter scene changed
- [ ] Windows examples still build: `odin build odin/examples/counter-native`
- [ ] Docs updated (`odin/STATUS.md`, `PORTING.md`/`CLEANUP.md` when relevant)
- [ ] No Go/Rust/Bun added; `reference/go/` untouched (port to Odin instead)
