# Ponytail request: SIT-034

Read-only. Compare the change with the requirements below and list what in the change nobody asked for: features, options, guards, rules, tests, fixture parts, comments that can be deleted without losing a requirement or a critical protection. For each item give file, what to delete and why. If nothing, answer `VERDICT: nothing to delete`.

## Requirements (verbatim)

> - [ ] SIT-034 Return clean valid Markdown for Clay integration and template pages
> Clay integration (`clay.com/integrations/...`) and template (`clay.com/templates/<slug>`) pages return only their own content as clean valid Markdown.
> DoD: `snitchmd <url>` on these pages returns only the main content as valid Markdown. Check on:
> - `https://www.clay.com/integrations/action/create-personalized-landing-page-prismic`
> - `https://www.clay.com/templates/auto-generate-personalized-landing-pages-for-all-prospects`
> - `https://www.clay.com/templates/automate-pre-meeting-notes-in-notion`

Worker brief, step 3: implement, add or extend tests the project already has for this kind of change (`tests/rules.bats`, engine tests), run the checks.

Supervisor decisions: rules only, no engine change; integration scope `/integrations/action/*` only (other layouts not covered); template sidebar and "Other actions" dropped; keep the guard `:not(:has(.w-richtext))` on the resources removal and per-removal controls (a test must fail when any removal or content selector is disabled); live tests only via `bats tests/rules.bats -f 'clay'`.

Applied review remarks: plan review asked to guard the resources removal against an enclosing section (wrapper case in `fetch: shipped remove rules …`), and to drop the iframe removal because it had no effect (dropped). Diff review: approve, no findings.

## Change

Uncommitted changes on top of dc0941d: `rules.json`, `tests/rules.bats`, `patches/lightpanda.patch` (carrying `3rdparty/lightpanda/src/lightpanda.zig` tests and fixtures `3rdparty/lightpanda/src/browser/tests/snitchmd/clay_integration.html`, `clay_template.html`). Diff: `docs/.tasks-logs/SIT-034/details/003-repo.diff`.
