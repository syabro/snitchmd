# Diff review request: SIT-035 (Apify actor pages)

Read-only code review. Answer with a verdict (`approve` / `revise`) and findings labelled P0 / P1 / P2, each with file, line and a concrete fix.

Scope: uncommitted changes on top of commit 2714960 in the snitchmd repository (project root = current directory).
Files in the snitchmd repo: `rules.json`, `tests/rules.bats`, `docs/design.md`, `patches/lightpanda.patch`.
Files in the Lightpanda tree `3rdparty/lightpanda` (the patch carries them): `src/site_rules.zig`, `src/lightpanda.zig`, `src/browser/trafilatura.zig`, `src/test_routes.zig`, `src/rust/trafilatura/src/lib.rs`, `src/rust/trafilatura/src/sections.rs` (new), `src/rust/trafilatura/Cargo.toml`, `src/rust/Cargo.lock` (pulldown-cmark 0.13.6 added with `cargo add --no-default-features`), `src/browser/tests/snitchmd/apify_actor.md` (new fixture).
Diffs: `docs/.tasks-logs/SIT-035/details/002-engine.diff` (Lightpanda files, against a clean replay of the HEAD patch; Cargo.lock left out), `docs/.tasks-logs/SIT-035/details/002-repo.diff`.

Task:

> - [ ] SIT-035 Return clean valid Markdown for Apify actor pages
> Apify actor pages (`apify.com/<author>/<actor>`) return only the actor's own content as clean valid Markdown.
> DoD: `snitchmd <url>` on these pages returns only the main content as valid Markdown. Check on:
> - `https://apify.com/foxlabs/company-enrichment`
> - `https://apify.com/foxlabs/producthunt-launch-leads`

Approved plan and supervisor decisions (see `docs/.tasks-logs/SIT-035/subagent_log.md`, steps 1-2):
- apify answers `Accept: text/markdown` with its own Markdown: name H1, metadata, `## Pricing`, two platform sections (`## What's an Apify Actor?`, `## How to integrate an Actor?`), `# README` (author's README verbatim), optional `# Changelog` pointer, `# Actor input Schema`, optional `# Actor output Schema`, `# API` (generated client examples). The HTML path is worse (empty code blocks, dropped headings), so the served Markdown is kept.
- Two generic rule fields, no apify-specific engine logic: `removeSections` (exact ATX heading lines; cut from served Markdown only; entries in order, each at its first top-level heading after the previous match; to the next heading of the same or higher level; parsed with pulldown-cmark so headings in code, HTML blocks, comments, lists and quotes do not count; kept text never re-serialized; no match → byte-identical; does not turn the Markdown request off; inert on HTML) and `exactPath` (path must have exactly the pattern's segments).
- Rule `apify.com` `/*/*/` with `exactPath`; sub-pages (`/api`, …) keep today's full Markdown. Schemas kept. Author README HTML left as is.
- Conditions: old binaries that do not know the fields must load the rules and keep apify output unchanged; other sites' served Markdown unchanged; a README H1 named exactly like a platform heading is a stated residual risk.

Checks already run: `cargo test -p lightpanda-trafilatura` 5/5; `just test` 2482/2482; controls (non-matching entries → fixture test fails; line scanner instead of the parser → block-context test fails); clean patch replay byte-identical; offline production cut on 37 corpus pages + 2 check pages equals the prototype; live: company-enrichment 32161 chars, producthunt 21132 bytes (byte-identical to the offline candidate), `bats tests/rules.bats -f 'apify'` ok; markdown-it check: fences and HTML blocks equal to the source outside the removed ranges, no kept line missing.

Review focus: correctness of the offset/range logic in `sections.rs` (UTF-8 boundaries, overlapping cuts, setext headings, CRLF), FFI memory ownership and freeing, the served-Markdown branch in `trafilatura.zig` (both paths, truncation, byte identity), `exactPath` matching, validation, backward compatibility, tests that would not catch a regression, docs accuracy.
