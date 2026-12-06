# Diff review request: SIT-038

You are a read-only reviewer. Project root: the current directory (snitchmd). Review the change below for correctness bugs, regressions, overfit and missing tests. Answer with a verdict (`approve` / `revise`), then numbered findings tagged P0 (blocks), P1 (must fix), P2 (should consider), each with file, reason and the concrete change you want.

## Scope

Uncommitted changes on top of commit cccf18d. Files:

- `rules.json` (new `shopify.dev` rule)
- `tests/rules.bats` (new live test)
- `docs/design.md` (one paragraph extended)
- `patches/lightpanda.patch` (regenerated with `just patch`; its effective changes are in the Lightpanda tree `3rdparty/lightpanda`):
  - `src/lightpanda.zig` (new test)
  - `src/site_rules.zig` (shipped-rules assertions)
  - `src/test_routes.zig` (new route `/markdown-api/<name>`)
  - new fixtures `src/browser/tests/snitchmd/shopify_reference.md`, `shopify_bare.md`, `shopify_untitled.md`

Diffs: `docs/.tasks-logs/SIT-038/details/002-engine.diff` (Lightpanda files against the HEAD patch state) and `docs/.tasks-logs/SIT-038/details/002-repo.diff` (repo files). The current files can be read in `3rdparty/lightpanda/` and the repo root.

## Task (verbatim)

> - [ ] SIT-038 Return clean valid Markdown for shopify.dev API reference pages
> shopify.dev API reference pages (`shopify.dev/docs/api/...`) return only the reference article as clean valid Markdown.
>
> DoD: `snitchmd <url>` on these pages returns only the main content as valid Markdown. Check on:
> - `https://shopify.dev/docs/api/admin-graphql/latest/mutations/fileUpdate`
> - `https://shopify.dev/docs/api/admin-graphql/latest/mutations/collectionUpdate`

## Approved plan and conditions (supervisor)

- shopify.dev answers the Markdown request with its own Markdown: YAML frontmatter directly followed by the article's H1. The only junk is the frontmatter. Fix: rule `shopify.dev` `/docs/api/` with the existing field `removeRanges` `[{from: "---", to: "# "}]` (same entry as the shipped documentation.g2.com rule). No new field, no engine code change besides the test route, fixtures and tests.
- A page without frontmatter, or with frontmatter and no H1, must come out byte-identical.
- apps.shopify.com, community.shopify.com, Apify and G2 rules and tests unchanged.
- Accepted as not covered: Shopify's own formatting defects (double-escaped code and links in example descriptions, escaped HTML in one Note), the empty `* ### <name> reference` last list item; example language variants and the kind label stay.
- Plan review remarks applied: docs describe the cut as "first `---` block to first H1", not YAML-aware, with its exceptions; a frontmatter-without-H1 fixture; validity check includes explicit fence closure.

## Checks already run

- `just test` 2486/2486 (13 skipped); `just test "shopify.dev"` 1/1; `just test "site_rules"` 11/11; `cargo test -p lightpanda-trafilatura` 16/16.
- Controls: `from` changed in a copy of `rules.json` → new test fails; rule deleted → new test fails.
- Clean patch replay rc 0, six files byte-identical. `just dev` after the last source change.
- Live: check URL 1 `quality=null chars=50411`, check URL 2 via `bats tests/rules.bats -f 'shopify.dev'` ok; both byte-identical to the served text after the closing frontmatter line. markdown-it: first block H1, every fence closed, on both and on 6 more `/docs/api/` corpus pages.
