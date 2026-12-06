# Diff review request: SIT-036 (Shopify Community threads)

Read-only code review. Project root: the current directory (snitchmd). Answer with a verdict (`approve` / `revise`), then findings labelled P0 (blocks), P1 (must fix), P2 (should fix), each with file, the problem, and a concrete fix. Report only real defects in this change.

Scope: uncommitted changes on top of commit 850babc. Files:
- Repository: `rules.json`, `tests/rules.bats`, `docs/design.md`, `patches/lightpanda.patch` (carries the engine edits below).
- Lightpanda tree (`3rdparty/lightpanda`): `src/rust/trafilatura/src/sections.rs`, `src/rust/trafilatura/src/lib.rs`, `src/site_rules.zig`, `src/lightpanda.zig`, `src/browser/trafilatura.zig`, `src/test_routes.zig`, new fixture `src/browser/tests/snitchmd/discourse_thread.md`.
Diffs: `docs/.tasks-logs/SIT-036/details/002-engine.diff` (engine files against the previous patch state) and `docs/.tasks-logs/SIT-036/details/002-repo.diff`. Read the full files where context matters.

Task:

> - [ ] SIT-036 Return clean valid Markdown for Shopify Community threads
> Shopify Community threads (`community.shopify.com/t/<slug>/<id>`) return only the discussion as clean valid Markdown.
> DoD: `snitchmd <url>` on these pages returns only the main content as valid Markdown. Check on:
> - `https://community.shopify.com/t/image-alt-text-bulk-editing/416660`
> - `https://community.shopify.com/t/best-app-for-bulk-uploading-resizing-images/54918`

Approved plan (plan review: `details/001-pi-plan-review-request.md` / `-response.md`; worker log `docs/.tasks-logs/SIT-036/subagent_log.md` steps 1-3):
- Keep Discourse's own served Markdown. Two new generic rule fields act only on served Markdown and keep the Markdown request: `removeRanges` `{from, to}` (one cut from the first top-level block starting with `from`, only when it comes before the first top-level block starting with `to`, up to that block) and `unwrap` `{open, close, removeImages}` (cut a top-level block equal to `open` and the next one equal to `close`, keep the blocks between, optionally cut images between them). Kept text is never re-serialized; no match → output byte-identical to what the server sent.
- Rule `community.shopify.com` `/t/*/*/` with `exactPath`. No `removeSections` in it, so a binary that knows `removeSections` but not the new fields leaves the output as today.
- Supervisor conditions: `removeSections` behaviour and the apify output byte-for-byte unchanged; each post keeps its author and date line in source order; only avatars inside the metadata wrappers are cut, post images stay, `--include-images` does not restore avatars; `apps.shopify.com` rule unaffected; no Discourse- or Shopify-specific engine code.

Checks already run (see log step 3): `cargo test -p lightpanda-trafilatura` 15/15; `just test` 2484/2484; controls (each rule entry disabled → fixture test fails); offline production FFI cut equals the prototype on 16 corpus pages and both check pages; SIT-035 apify cut byte-identical on 37 corpus pages; clean patch replay; live: both check URLs equal the offline cut; markdown-it source-aware check OK (every post's author/date and body equal to the source, in order; no wrapper, avatar, metadata or summary left).

Please look in particular at: block range and offset handling in `top_level_blocks` (leaf events at depth 0, HTML blocks, setext headings, tables are off), cut assembly (overlap, blank-line hygiene, CRLF, a cut at the start or the end of the text), image cuts and the spare-space rule, FFI memory/lifetime safety and `bool` layout across Rust/Zig, Zig validation of the new fields, and whether the served-branch order (sections, then blocks) can change any existing output.
