# Ponytail request: SIT-035

Read-only. Compare the change with the requirements below and list what in it nobody asked for: features, options, guards, tests, comments, docs that the requirements do not need. Critical protection stays. For each item: file, what to delete, why it is not required. End with `VERDICT: nothing to delete` or `VERDICT: delete N items`.

## Requirements (verbatim)

Task:

> - [ ] SIT-035 Return clean valid Markdown for Apify actor pages
> Apify actor pages (`apify.com/<author>/<actor>`) return only the actor's own content as clean valid Markdown.
>
> DoD: `snitchmd <url>` on these pages returns only the main content as valid Markdown. Check on:
> - `https://apify.com/foxlabs/company-enrichment`
> - `https://apify.com/foxlabs/producthunt-launch-leads`

Brief, step 3: "Implement, add or extend tests the project already has for this kind of change (`tests/rules.bats`, `tests/sites.bats`, engine tests), run the checks from the plan, run the project's test commands that cover your change."

Supervisor decisions: schemas kept; rule restricted to `/<author>/<actor>` with `exactPath`, sub-pages keep today's Markdown; README raw HTML left as is; pulldown-cmark approved (only via `cargo add`); `removeSections` and `exactPath` are generic rule fields, documented in `docs/design.md`, no apify-specific engine logic. Conditions: kept text never re-serialized, a page with no matching entry byte-identical to what the server sent, and that test kept; old binaries must load the rules and keep apify output unchanged; other sites' served Markdown unchanged.

Applied review remarks: plan review (ordered first-match entries; CommonMark parser instead of a line scanner; `exactPath`; validity checks against the source's fences and HTML blocks; both output paths tested; fetch budget). Diff review: a cut keeps a blank line between the text around it; a cut to the end removes only blank lines; heading lines compared without trimming.

## Change

Diffs: `docs/.tasks-logs/SIT-035/details/003-engine.diff` (Lightpanda tree: `site_rules.zig`, `lightpanda.zig`, `browser/trafilatura.zig`, `test_routes.zig`, `rust/trafilatura/src/lib.rs`, `rust/trafilatura/src/sections.rs`, `rust/trafilatura/Cargo.toml`, fixture `browser/tests/snitchmd/apify_actor.md`; `Cargo.lock` gains pulldown-cmark 0.13.6 and unicase), `docs/.tasks-logs/SIT-035/details/003-repo.diff` (`rules.json`, `tests/rules.bats`, `docs/design.md`). The project root is the current directory; the Lightpanda tree is `3rdparty/lightpanda`.
