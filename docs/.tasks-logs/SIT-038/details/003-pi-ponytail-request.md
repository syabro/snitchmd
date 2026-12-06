# Ponytail request: SIT-038

You are a read-only reviewer. Compare the change with the requirements below and list what in the change nobody asked for: unrequested features, options, guards, rewrites, tests, docs or comments. Critical protection and tests the requirements and conditions ask for stay. For each item give file, what to delete and why. End with `VERDICT: nothing to delete` or `VERDICT: delete <n> items`.

## Requirements (task text and DoD, verbatim)

> - [ ] SIT-038 Return clean valid Markdown for shopify.dev API reference pages
> shopify.dev API reference pages (`shopify.dev/docs/api/...`) return only the reference article as clean valid Markdown.
>
> DoD: `snitchmd <url>` on these pages returns only the main content as valid Markdown. Check on:
> - `https://shopify.dev/docs/api/admin-graphql/latest/mutations/fileUpdate`
> - `https://shopify.dev/docs/api/admin-graphql/latest/mutations/collectionUpdate`

## Process requirements (worker brief, step 3)

Implement, add or extend tests the project already has for this kind of change (`tests/rules.bats`, `tests/sites.bats`, engine tests), run the checks from the plan, run the project's test commands that cover your change.

## Supervisor decisions and conditions

- Rule `shopify.dev` `/docs/api/` with the existing `removeRanges` field `[{from: "---", to: "# "}]`; no new field; no engine code change besides the test route, fixtures and tests.
- A page without frontmatter, or with frontmatter and no H1, comes out byte-identical (tested).
- apps.shopify.com, community.shopify.com, Apify and G2 rules and tests unchanged.
- Approved plan included: fixture fetch test through the fetch entry, shipped-rules assertions (match on `/docs/api/`, no match on `/docs/apps/...` and `community.shopify.dev`), one live bats test on check URL 2, a `docs/design.md` sentence next to `removeRanges` describing the cut as "first `---` block to first H1", not YAML-aware, with its exceptions (plan review P2).

## Diffs

- `docs/.tasks-logs/SIT-038/details/002-engine.diff` (Lightpanda test route, test, shipped-rules assertions, three fixtures)
- `docs/.tasks-logs/SIT-038/details/002-repo.diff` (`rules.json`, `tests/rules.bats`, `docs/design.md`)

No change was made after the diff review (verdict approve, no findings).
