# Plan review request: SIT-037

You are a read-only reviewer. Review the plan below for the snitchmd project (repository root is the current directory; the Lightpanda fork with the engine sources is `3rdparty/lightpanda`, its edits are written back to `patches/lightpanda.patch`). Read the code you need. Do not edit files.

Task (from `docs/sites.md`):

> - [ ] SIT-037 Return clean valid Markdown for G2 documentation pages
>   G2 documentation pages (`documentation.g2.com/docs/<slug>`) return only the article as clean valid Markdown.
>
>   DoD: `snitchmd <url>` on these pages returns only the main content as valid Markdown. Check on:
>   - `https://documentation.g2.com/docs/buyer-intent-data-reference`
>   - `https://documentation.g2.com/`

Batch constraints: no fix keyed to literal strings of one page; the fix must hold for the page class. Prefer existing rule fields (`content`, `remove`, `waitFor`, `stylesheets`, `pageType`, `exactPath`, `removeSections`, `removeRanges`, `unwrap`); another rule field or engine change needs a clear reason. Changing a fetch default for all sites (for example loading stylesheets everywhere) is the owner's call. Older binaries must not get worse output from a new rule. Live fetches per domain under 10 per task (4 used).

Answer with: verdict (`approve` / `revise`), then findings labelled P0 (blocks), P1 (must fix), P2 (should consider), each with the reason and a concrete change. Then your answer to each product question in part 2.

## Part 1. Existing code facts (verified)

1. Default mode (`snitchmd URL` without DOM options and without a matching rule that has `waitFor`/`content`/`remove`/`stylesheets`/`pageType`) sends `Accept: text/markdown,text/html;q=0.9,…` (`acceptsMarkdown`, `markdown_accept` in `3rdparty/lightpanda/src/lightpanda.zig`).
2. `src/browser/Frame.zig` loads `application/json`, `text/javascript`, `text/css`, `text/plain` and `text/markdown` responses as `<html><head><meta charset="utf-8"></head><body><pre>` + escaped body, and records the response's MIME essence as `document._content_type` (`_pending_content_type`).
3. `markdown.markdownSource` (`src/browser/markdown.zig`) returns the root only when the document's content type is exactly `text/markdown`; `trafilatura.render` (`src/browser/trafilatura.zig`) then writes the served text as is, minus the rule's `removeSections`, `removeRanges`, `unwrap` cuts (`sections.rs`, `cut_blocks`), with `quality = null`. Every other document goes to rs-trafilatura.
4. The "markdown served" log line in `lightpanda.zig` fires only for `text/markdown`.
5. `--markdown-alternate` already accepts `text/markdown` or `text/plain` for a page's own Markdown alternate ("many servers send .md files that way", `markdown.zig` line ~704).
6. `cut_blocks` `removeRanges` entry `{from, to}`: takes the first top-level block whose first line starts with `to`, then the first top-level block before it whose first line starts with `from`, and cuts from there up to the `to` block, once. Code blocks never match. No match → the served text byte for byte.
7. Rule path matching (`src/site_rules.zig`, `pathMatches`): prefix by segments; `exactPath: true` requires exactly the pattern's segments, so path `/` with `exactPath` matches only the site root. First matching rule in file order wins.
8. The cache key includes a digest of the rules file; a changed `rules.json` misses old cache entries. Results with quality < 0.5 are not cached.

## Part 1b. Measurements (4 live fetches with the current `dist/snitchmd`, repo rules)

- `https://documentation.g2.com/docs/buyer-intent-data-reference`, default: `title="" quality=0.75 chars=8045`, no "markdown served" line. The whole output is one code fence (``` … ```) around Document360's Markdown: frontmatter, blockquote, H1, 7 tables. markdown-it: one `fence`, no heading.
- `https://documentation.g2.com/`, default with `--http-debug`: `HTTP/2 200`, `content-type: text/plain; charset=utf-8`, `vary: Accept, Accept-Encoding`, no redirect. Output: one code fence, 3675 chars. It is the Document360 home page (`type: home`).
- HTML path (`--wait-selector body`, no rule): article 13278 chars, quality 0.95, complete, but `[Prev](…) [Next](…)` under the H1, `(opens in new tab)` in link labels, inline code lost in all 7 tables (11 code spans vs 84 in the served Markdown). Root: quality 0.35, 1438 chars, stray `G2 Documentation` line above the H1, tiles as links wrapping `<h3>` + `<p>` (known converter defect: invalid Markdown), the `Recently Created Articles` list missing (inside `class="widget-links"`; rs-trafilatura discards any class containing `widget`, a known defect).
- Served text (recovered from the saved `<pre>`), every page (2 check URLs, corpus: one more `/docs/<slug>` article and `/help`):

```
---
title: "Buyer Intent data reference"
slug: "buyer-intent-data-reference"
updated: 2026-12-01T00:51:39Z
published: 2026-12-01T00:51:39Z
canonical: "documentation.g2.com/buyer-intent-data-reference"
---

> ## Documentation Index
> Fetch the complete documentation index at: https://documentation.g2.com/llms.txt
> Use this file to discover all available pages before exploring further.

# Buyer Intent data reference

Buyer Intent data gives insight into …
```

  markdown-it parses the frontmatter as a thematic break plus a setext H2. The body after the H1 is clean (headings, GFM tables with inline code, lists, links).
- Root only, the tiles in Document360's own Markdown (lines abbreviated):

```
Guides for building your G2 presence, collecting reviews, and acting on buyer intent.


[![](https://cdn.document360.io/…/knowledge1(1).svg?sv=…&st=…&se=…&sig=…) ### Get started with G2 Make the most of …](docs/get-started-with-g2?utm_source=…)
         [![](https://cdn.document360.io/…) ### G2 + integrations Build Buyer Intent signals …](docs/integrations?utm_source=…)
         [![](…) ### Track Your Prospects …](docs/track-your-prospects?utm_source=…)
         [![](…) ### Marketing content …](docs/widgets?utm_source=…)

         [![](…) ### G2 Scoring …](docs/research-scoring-methodologies?utm_source=…)
         [![](…) ### Reviewer Help Center …](https://documentation.g2.com/help?utm_source=…)


### Recently Created Articles

- [ROI dashboard security and data handling](/docs/roi-dashboard-security-and-data-handling)
- …
```

  Tiles 1-4 are one paragraph (lazy continuation lines), tiles 5-6 are an indented code block (9 spaces after a blank line). `### ` is literal text inside link labels. Icon URLs carry a 15-minute signed query.

## Part 2. The plan

### Root cause

1. Engine, all sites: a server that honours the Markdown request but labels it `text/plain` (Document360 here) is not recognised as serving Markdown; the text goes to rs-trafilatura as a `<pre>` and comes back fenced. This alone makes every documentation.g2.com page invalid as Markdown (all code).
2. Site template: Document360's served Markdown starts with YAML frontmatter and an llms.txt pointer blockquote before the article's H1.
3. Root only: Document360's own Markdown of the home tiles is malformed (above).

### Route choice

Served Markdown, not the HTML path: it keeps everything the article has, including inline code in tables, without Prev/Next or "(opens in new tab)". The HTML path loses the code spans and on the root also loses the recent-articles list and breaks the tiles.

### Changes

1. Engine (`3rdparty/lightpanda`, written back with `just patch`):
   - `src/browser/Frame.zig`: next to `_http_status` / `_bot_challenge`, record whether the main response's `Vary` header names `Accept` (case-insensitive token in a comma list), reset with them.
   - `src/lightpanda.zig`, in the results loop where "markdown served" is logged: when `acceptsMarkdown(opts)`, the document's content type is `text/plain` and the response varied on `Accept`, set the document's content type to `text/markdown` before the dump and log "markdown served". From there the existing served branch applies (as-is output, `quality = null`, rule cuts).
   - Why `Vary: Accept` is required: it shows the server chose this body by our `Accept` (first preference `text/markdown`). A plain `.txt` file, `robots.txt` or raw GitHub file (no `Vary: Accept`) keeps today's fenced output, so no global default changes for plain-text URLs. `text/x-markdown` and other labels are not added (not seen).
   - No new rule field. A per-host field ("treat text/plain as Markdown") was considered and rejected: the cause is not G2-specific, and a rule per Document360 site would be needed.
2. `rules.json`: one rule

```json
{
  "host": "documentation.g2.com",
  "path": "/",
  "removeRanges": [{ "from": "---", "to": "# " }]
}
```

   It cuts from the frontmatter's opening `---` (first top-level block) up to the first ATX H1, taking the frontmatter and the llms.txt pointer. A page without frontmatter or without an H1 stays byte for byte as served. Path `/` (not `/docs/`) because the root and `/help` share the template; the cut only removes what is before the H1. Older binaries: `removeRanges` alone does not turn the Markdown request off (not in `RuleOpts.any()`), and binaries without the engine change still take the `<pre>` path where `removeRanges` does nothing, so they keep today's fenced output; binaries before SIT-036 ignore the field.
3. Root tiles: see product question Q1. Default in this plan: option (a), no tile cut.
4. Tests:
   - Zig fetch tests (`src/test_routes.zig` route + fixture with invented Document360-shaped text): `text/plain` + `Vary: Accept` to the Markdown request → written as is (no fence, `quality == null`), "markdown served"; with the shipped rule the frontmatter and pointer are cut and the body is byte-equal; `text/plain` without `Vary: Accept` → fenced as today; a DOM option (`--wait-selector`) with the same route → old path. `--dump-max-bytes` cut after removal.
   - Shipped-rules test: `documentation.g2.com/docs/<slug>`, `/` and `/help` match the rule with one range and no DOM field.
   - Rust: no change to `sections.rs`; existing tests stay.
   - `tests/rules.bats`: live test `g2 documentation article returns the article as clean Markdown` on check URL 1: first line `# Buyer Intent data reference`, no line starting with ```` ``` ````, `title:`, `> ## Documentation Index`, `llms.txt`; tables kept (`| --- |` lines ≥ 7); inline code kept. Stub-`SNITCHMD` controls: the candidate output passes, today's fenced output fails.
5. Docs: `docs/design.md` default-mode paragraph names `text/plain` with `Vary: Accept` as served Markdown; `docs/sites.md` Implemented block at close.

### Behaviour checks

- Offline first (no fetch): `cut_blocks` prototype on both saved pages and the 2 corpus pages (done: each starts with its H1, sizes 7745 / 3416 / 6375 / 460 bytes).
- After `just dev`: check URL 1 and the root live (2 fetches, total 6), repo rules via a scratch `XDG_CONFIG_HOME`, `--no-cache --json`; output must equal the offline cut of the served text; stderr `quality=null`. Then the bats test (1 fetch, total 7).
- Markdown validity: markdown-it (CommonMark + GFM tables, html on) on each output: first block the H1; no `fence`, indented `code_block`, `html_block`, thematic break or setext heading; no image (articles have none here); no literal `#` marker in text; table count and inline code count equal to the served body (7 / 84 on check URL 1). Retention: the output equals the served text from the H1 on, byte for byte.
- Regression: `just test` (full engine suite), `cargo test -p lightpanda-trafilatura`. No live A/B on other sites: the engine change only affects `text/plain` + `Vary: Accept` answers to the Markdown request, covered by the fixture tests.

### Product questions

- Q1 (root tiles). Options: (a) keep Document360's tiles as sent: the root is then not clean (6 icon images with expiring signed URLs, `### ` literal in link text, tiles 5-6 as an indented code block); (b) a root-only rule (path `/`, `exactPath: true`, placed before the general rule) with a second range `{from: "[![](", to: "### Recently Created Articles"}` that drops the tile block: clean and valid (557 bytes: H1, H2, intro, recent-articles list) but loses the six section links; (c) HTML path for the root with two engine changes (converter: link wrapping a heading; extractor input: the `widget` class defect) — out of proportion for one page. Worker's recommendation: (b), because the DoD names the root and asks for valid Markdown, and the tiles are a navigation grid; the section pages stay reachable from every article.
- Q2: keep the `Designing complex integration workflows? … Contact G2 Technical Consulting` paragraph that sits inside the article body (in both the HTML and the served Markdown)? Recommendation: keep; it is authored article text and cutting it would key on a literal string.

## Part 3. Assumptions (author's, not verified facts)

- All Document360 articles on this host carry the same frontmatter + pointer template before an ATX H1 (seen on 2 articles, 2 home pages).
- Images inside Document360 articles (none in the samples) would stay with their signed URLs, as other served-Markdown sites keep their images.
- Servers that answer the Markdown request with `text/plain` and `Vary: Accept` are sending Markdown or text that reads fine as Markdown.
