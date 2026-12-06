# Ponytail request: SIT-030

Read-only. Project root: the current directory (snitchmd). Find what in this change nobody asked for: features, options, guards, rewrites, tests, comments or docs beyond the requirements. Critical protection stays. Answer with a list of items to delete (file, lines, why it is not required) or `VERDICT: nothing to delete`.

## Requirements (verbatim from `docs/sites.md`)

> - [ ] SIT-030 Return clean valid Markdown for Datarade data product pages		#extraction
>   Datarade product pages (`datarade.ai/data-products/<slug>`) return only the data product as clean valid Markdown.
>
>   DoD: `snitchmd <url>` on these pages returns only the main content as valid Markdown. Check on:
>   - `https://datarade.ai/data-products/google-search-engine-ranking-data-1bn-serps-monthly-100-iglg-networks`
>   - `https://datarade.ai/data-products/10-000-hours-of-german-multi-speaker-conversation-audio-fu-avant-garde`
>   - `https://datarade.ai/data-products/1-6m-brazilian-companies-5x-better-quality-brazilian-of-b2-xverum`

Batch brief: fix the page class, not one page; add or extend the tests the project has for this kind of change (`tests/rules.bats`, engine tests); smallest complete change.

Supervisor decisions: description line breaks through a per-rule `stylesheets` field (CLI `--load-resources` wins), with tests that the rule turns loading on and the CLI flag overrides it, documented in `docs/design.md`; a `pageType` rule field with validated values only and a zero-cards fixture, documented next to the other rule fields; struck list price dropped; FAQ "similar products" item and country list kept; the link-wrapping-heading converter defect out of scope.

## Change

Uncommitted changes on top of 3595151.
- `docs/.tasks-logs/SIT-030/details/002-repo.diff`: `rules.json`, `tests/rules.bats`, `docs/design.md`.
- `docs/.tasks-logs/SIT-030/details/002-engine.diff`: the Lightpanda tree change (`src/lightpanda.zig`, `src/site_rules.zig`, `src/browser/trafilatura.zig`, `src/rust/trafilatura/src/lib.rs`, new fixture `src/browser/tests/snitchmd/datarade_product.html`). `patches/lightpanda.patch` is generated from it.
