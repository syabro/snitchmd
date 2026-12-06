# Plan review request: SIT-038

You are a read-only reviewer. Project root: the current directory (snitchmd, a patched Lightpanda build that prints a page's main content as Markdown). Review the plan below for correctness, overfit, regressions and missing checks. Answer with a verdict (`approve` / `revise`), then numbered remarks tagged P0 (blocks), P1 (must fix), P2 (should consider), each with the reason and the concrete change you want. Also answer the product questions at the end with your recommendation.

## Task (verbatim)

> - [ ] SIT-038 Return clean valid Markdown for shopify.dev API reference pages
> shopify.dev API reference pages (`shopify.dev/docs/api/...`) return only the reference article as clean valid Markdown.
>
> DoD: `snitchmd <url>` on these pages returns only the main content as valid Markdown. Check on:
> - `https://shopify.dev/docs/api/admin-graphql/latest/mutations/fileUpdate`
> - `https://shopify.dev/docs/api/admin-graphql/latest/mutations/collectionUpdate`

Batch constraints from the supervisor: no overfit to the sample pages; the fix must hold for the URL pattern; solve with existing rule fields if at all possible (`content`, `remove`, `waitFor`, `stylesheets`, `pageType`, `exactPath`, `removeSections`, `removeRanges`, `unwrap`, `plainMarkdown`); an eighth field or another engine change needs a strong reason; `apps.shopify.com` and `community.shopify.com` rules must not be affected; at most ~10 live requests to shopify.dev per task; a changed `fetch` default for all sites is the owner's call.

## Part 1. Existing code facts (verified)

- Default mode sends `Accept: text/markdown,text/html;q=0.9,...`. A matching rule with a DOM field (`content`, `remove`, `waitFor`, `stylesheets`, `pageType`) turns that request off (`RuleOpts.any()` in `3rdparty/lightpanda/src/lightpanda.zig`); `removeSections`, `removeRanges`, `unwrap`, `plainMarkdown` keep it on and act only on Markdown the server sent (`docs/design.md`, rule fields paragraph).
- `removeRanges` entry `{from, to}` (`3rdparty/lightpanda/src/rust/trafilatura/src/sections.rs`, `cut_blocks`): pulldown-cmark top-level blocks; the first block whose first source line starts with `to` is found, then the first block before it starting with `from`; the source is cut from that block up to the `to` block. Code blocks never match. No match or wrong order → `None` → served text byte for byte. Kept text is never rewritten.
- The same `{from: "---", to: "# "}` range is already shipped for documentation.g2.com (SIT-037) to cut YAML frontmatter.
- Rule host matching is exact (minus `www.`): `site_rules.zig` `match` uses `eqlIgnoreCase(withoutWww(rule.host), host)`. A `shopify.dev` rule does not match `community.shopify.dev`, `apps.shopify.com` or `community.shopify.com`. `path` matches by segment prefix (`pathMatches`).
- Parser uses `ignore_unknown_fields = true`. Binaries before 930cb75 do not know `removeRanges`; a rule with no field they know changes nothing for them (`docs/design.md`).
- Shipped-rule fixture tests live in `3rdparty/lightpanda/src/lightpanda.zig` (`fetch: the shipped apify rule …`, `… shopify community rule …`, `… g2 documentation rules …`), routes in `src/test_routes.zig` (`/markdown-actor`, `/markdown-thread`, `/markdown-plain/<name>` with fixtures in `src/browser/tests/snitchmd/`). Live tests in `tests/rules.bats` (`fetch_with_rules`). Engine edits are written back with `just patch`.

## Part 1b. Measured current output (dist/snitchmd built from HEAD 19dea95, repo rules via a scratch XDG_CONFIG_HOME)

shopify.dev requests so far: 3 (two default-mode, one HTML path). No challenge.

- Both check URLs: `HTTP/2 200`, `content-type: text/markdown; charset=utf-8`, `vary: Accept, Accept-Encoding`. stderr `title="" quality=null`; served Markdown passed through. fileUpdate 52651 chars, collectionUpdate 111839 chars. Both byte-equal to the corpus snapshots (minus the final newline).
- Shape: YAML frontmatter (`---` … `---`; `title`, a folded `description` that repeats the intro with lists, a `> Note:` blockquote and links, `api_version`, `source_url.html/md`, `api_name`, `api_type`, `type`), then `# fileUpdate`, a kind label paragraph `mutation`, access scope line, intro, `## Arguments`, `## <Payload> returns`, `## Examples` (one top-level bullet list: per example `* ### <title>` with `#### Description`, `#### Query`, `#### Variables`, `#### cURL`, `#### React Router`, `#### Ruby`, `#### Node.js`, `#### Shopify CLI`, `#### Direct API Access`, `#### Response`, each followed by a fenced block), last item `* ### fileUpdate reference` with no body.
- markdown-it (CommonMark, html on) parses the frontmatter as thematic break + paragraphs + list + blockquote + setext H2 (`type: mutation` underlined by the closing `---`). After the frontmatter the article is valid: first block H1; no setext heading, HTML block, indented code block or literal heading marker; fences balanced (108 / 180 fence lines).
- Junk: the frontmatter (2240 / 2129 bytes) duplicates the intro and adds metadata; it is the only junk block outside the article.
- Source-side defects inside the article (Shopify's own Markdown, also present in the HTML): example descriptions double-escaped (`\`fileUpdate\``, `\[\`userErrors\`]\(https://…)`: render as literal backticks and literal link syntax, text and URL kept) — 4+6 lines on fileUpdate, 9+1 on collectionUpdate; one Note paragraph on fileUpdate with escaped HTML (`\<code>ready\</code>`, `\<span class="PreventFireFoxApplyingGapToWBR">`, `\<wbr/>`, `\&#39;`); the empty `* ### <name> reference` last list item (in the HTML it is `<li><h3>fileUpdate reference</h3></li>`, the page's own markup).
- HTML path (`--wait-selector body`): `title="GraphQL Admin" quality=0.85 chars=3765`: `2026-10latest` version picker, `[Anchor to …]` links, the Note three times, `Show input fields` / `Was this section helpful?`, and the whole Examples section missing (rendered in a client-side panel). Route 1 (DOM rule) rejected.

Corpus `.local/motherlode/` (older engine, served Markdown): 7 more `shopify.dev/docs/api/...` pages: `admin-graphql/latest/mutations/productVariantsBulkUpdate`, `admin-graphql/latest/queries/abandonedCheckouts`, `storefront/latest/objects/shop`, `storefront/latest/objects/ProductOptionValueSwatch`, `ajax/reference/cart` (REST-like), `web-pixels-api`, plus the two check URLs. Two `/docs/apps/build/...` guide pages have the same frontmatter shape (outside the task's pattern). All 10 start with YAML frontmatter directly followed by the page's H1. Object pages have no `type:`/`api_name` keys on one sample (`shop`), so the frontmatter keys vary, but the frame `---` … `---` + H1 is the same. Non-GraphQL pages end with a `***` thematic break (valid, Shopify's section separator).

Offline prototype: scratch crate with the current `sections.rs`, `cut_blocks(text, [{from: "---", to: "# "}], [])` on all 12 samples. Each result is byte-equal to the source after the closing `---` line with leading blank lines removed, i.e. the cut removes exactly the frontmatter and nothing of the article. Sizes: fileUpdate 52652 → 50412 bytes, collectionUpdate 111840 → 109711, productVariantsBulkUpdate 62050 → 59612, abandonedCheckouts 11842 → 10952, shop 8335 → 7057, Swatch 1363 → 764, ajax cart 40471 → 40202, web-pixels 6098 → 5733. markdown-it on all cuts: first block H1, no setext, HTML block or indented code block.

Edge prototypes (synthetic): no frontmatter → NOMATCH (byte-identical); frontmatter without any H1 → NOMATCH; a YAML comment line `# x` or a block-scalar line `  # x` inside the frontmatter ends the cut there (frontmatter tail left as junk, article intact). Not seen in any sample.

## Part 2. The plan

Route 2 (served Markdown kept), existing field only, no engine change.

1. `rules.json`: append
   ```json
   {
     "host": "shopify.dev",
     "path": "/docs/api/",
     "removeRanges": [
       { "from": "---", "to": "# " }
     ]
   }
   ```
   Covers every `/docs/api/...` page (GraphQL Admin and Storefront mutations, queries, objects; Ajax REST reference; web-pixels and other APIs): all share the frontmatter + H1 frame. No `exactPath`.
2. Tests (Zig, in the Lightpanda tree, written back with `just patch`):
   - Route `/markdown-api/<name>` in `test_routes.zig` answering `text/markdown; charset=utf-8` when Markdown is asked for, HTML otherwise; fixtures in `src/browser/tests/snitchmd/` with invented text: `shopify_reference.md` (frontmatter with a folded description holding a list, a `> Note:` quote and a link line, `source_url` map; H1; kind label; a `***` and a `---` thematic break after the H1; `## Examples` list item with `#### cURL` and a fence holding a `# ` comment line and a `---` line), `shopify_bare.md` (no frontmatter, starts with H1, has `---` later).
   - Test `fetch: the shipped shopify.dev rule cuts the frontmatter from served API reference Markdown`: through the fetch entry like the g2 test; reference → expected text = fixture from the H1 on, byte-equal, on result and direct writer paths, `quality == null`; bare → byte-identical; `acceptsMarkdown(opts)` true for the rule.
   - Shipped-rules assertions: `https://shopify.dev/docs/api/admin-graphql/latest/mutations/x` and `https://shopify.dev/docs/api/ajax/reference/cart` match with 1 range and no DOM field, no `plainMarkdown`; `https://shopify.dev/docs/apps/build/x` and `https://community.shopify.dev/t/x/1` unmatched; the apps.shopify.com and community.shopify.com rules unchanged (same entries as today).
   - Control runs: `from` changed in a jq copy of `rules.json` → the new test fails; rule removed → fails.
3. `tests/rules.bats`: live test `shopify.dev API reference returns the reference as clean Markdown` on check URL 2: stderr `quality=null`; output starts with `# collectionUpdate`; contains `## Arguments`, `## CollectionUpdatePayload returns`, `## Examples`; ≥ 5 `* ### ` example items and ≥ 5 fenced `graphql` blocks; no `title: `, `api_version:`, `source_url:` line and no line `---` before the H1. Stub `SNITCHMD` controls: offline cut passes, today's output fails.
4. Docs: `docs/design.md` sentence next to the `removeRanges` paragraph naming the YAML frontmatter cut (no new field). `docs/sites.md` Implemented block in step 6.
5. Behaviour checks:
   - `just test` (full), `cargo test -p lightpanda-trafilatura` not needed (no Rust change) but run once anyway; `just patch` + clean replay; `just dev` before the live checks.
   - Live: check URL 1 with repo rules (`--no-cache --json`), byte-equal to the offline cut of step-1 text (or, if the served text changed, to the new served text after its closing `---`); check URL 2 via `bats tests/rules.bats -f 'shopify.dev'` with a tee wrapper that returns snitchmd's exit code. Total shopify.dev requests ≤ 5.
   - Markdown validity: markdown-it (CommonMark, html on, tables on) on both live outputs and all 8 docs/api corpus cuts: first block H1; no setext heading, HTML block, indented code block, unbalanced fence; plus byte-equality of the output with the served text after the frontmatter (proves nothing of the article was lost or rewritten).
   - Old binaries from code: the rule has no DOM field and no `removeSections`; pre-930cb75 binaries keep today's pass-through; 930cb75+ binaries apply the range.
   - Regression: apps.shopify.com / community.shopify.com / apify / g2 fixture tests pass in `just test`; no live refetch of other sites.

## Part 3. Assumptions (author's, not project facts)

- A1. Every `shopify.dev/docs/api/...` page that answers with Markdown uses the generator seen in the 10 samples: YAML frontmatter immediately followed by the H1. A page with no frontmatter or no H1 stays as served. A page whose frontmatter holds an unindented YAML comment or a `# ` line in a block scalar would keep the frontmatter tail (junk, no content loss).
- A2. A served page with no frontmatter whose first H1 is preceded by a `---` thematic break would lose the blocks between them. Not seen; Shopify's article separators are `***`.
- A3. The source-side defects (double-escaped example descriptions, escaped HTML in a Note, the empty `* ### <name> reference` item) are Shopify's own Markdown. Fixing them means rewriting kept text or cutting inside a list, which no existing field does; the plan leaves them, they are named under "not covered". Text and URLs stay readable; the Markdown stays valid.
- A4. The kind label (`mutation`, `object`) under the H1 and the per-language code variants (`#### cURL`, `#### Ruby`, …) are article content (the page shows them), so they stay.

## Product questions

- Q1. Source-side defects (A3): accept and document as not covered, or build an engine-level text rewrite (eighth field, contradicts "kept text is never rewritten")? Recommendation: accept.
- Q2. The trailing empty `* ### <name> reference` item on mutation/query pages: keep (valid, no existing field reaches into a list) or add a field? Recommendation: keep, name it under not covered.
- Q3. Path scope: `/docs/api/` (task pattern) or `/docs/` (also guide pages such as `/docs/apps/build/...`, same frontmatter shape)? Recommendation: `/docs/api/` as the task says; widening is a one-line follow-up.
- Q4. Six language variants per example are kept (A4). Recommendation: keep.
