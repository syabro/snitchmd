# Plan review request: SIT-035 (Apify actor pages)

You are reviewing an implementation plan before any code is written. Read-only. Project root: the current directory (snitchmd). Answer with: verdict (`approve` / `revise` / `reject`), then findings labelled P0 (blocks), P1 (must fix before coding), P2 (should fix), each with a concrete fix. Also answer the product questions at the end with your recommendation.

Task (from `docs/sites.md`):

> - [ ] SIT-035 Return clean valid Markdown for Apify actor pages
> Apify actor pages (`apify.com/<author>/<actor>`) return only the actor's own content as clean valid Markdown.
> DoD: `snitchmd <url>` on these pages returns only the main content as valid Markdown. Check on:
> - `https://apify.com/foxlabs/company-enrichment`
> - `https://apify.com/foxlabs/producthunt-launch-leads`

Batch constraints (worker brief `docs/.tasks-logs/claude-do-brief.md`): no overfit to one page, fix must hold for the URL class; smallest complete change; engine changes are allowed when general, written back with `just patch`; dependency files only via package managers; live fetches per domain under 10 per task; changing a `fetch` default for all sites is not approved, per-rule fields are the way.

## Part 1. Existing code facts (verified)

- Default mode sends `Accept: text/markdown,...` (`acceptsMarkdown()` and `markdown_accept` in `3rdparty/lightpanda/src/lightpanda.zig`). Any matching `rules.json` rule turns that off: `acceptsMarkdown` requires `!opts.rule.any()`, and `RuleOpts.any()` is true for `wait_for`, `content`, `remove`, `stylesheets`, `page_type`.
- A `text/markdown` response is written as is: `trafilatura.render` (`src/browser/trafilatura.zig`) checks `markdown.markdownSource(state.root)` and dumps the document text (with `extract.result` set it trims and stores it via `fill(..., quality=null)`; without it `markdown.dump` writes it directly). CSS `remove` / `content` rules never touch it.
- Rule lookup: `site_rules.match` returns the first rule whose host (without `www.`) and path match. `pathMatches` is a prefix match by `/` segments, `*` matches one segment. `/*/*/` therefore matches every path with two or more segments. Unknown rule fields are ignored by `parse` (test `site_rules: parse validates rules and ignores unknown fields`). The rules file digest is part of the cache key.
- Rule fields reach extraction through `applySiteRule` → `opts.rule` → `extract.page_type = opts.rule.page_type` (`lightpanda.zig:714`).
- The test HTTP server has a content-negotiated route `/markdown-negotiated` (`src/test_routes.zig`) that answers `text/markdown` when the Accept header asks for it.
- No `apify.com` rule exists in `rules.json`.

## Part 2. Measurements (dist/snitchmd, built after the last engine change; repo rules via a scratch XDG_CONFIG_HOME)

apify.com fetches so far: 6 (2 default path, 2 HTML path with `--wait-selector body --html-output`, 2 non-actor pages).

Default path (what `snitchmd <url>` returns today): apify answers with its own Markdown, `title="" quality=null`.
- company-enrichment 36853 chars, producthunt-launch-leads 25442 chars.
- Structure (same on all 36 actor pages of the snapshot corpus `.local/motherlode/`, which are server Markdown too): `# <name> (`author/actor`) Actor`, description, metadata list (URL of the `.md` mirror, developer, categories, features, stats, rating), `## Pricing`, then two platform sections identical on every actor: `## What's an Apify Actor?` (generic platform text) and `## How to integrate an Actor?` (instructions addressed to an AI agent: "If asked about integration, you help developers integrate Actors…", "Do not guess an integration path…"), then `# README` with the author's README verbatim, optional `# Changelog` (one line pointing to a separate `/changelog.md`), `# Actor input Schema` (each input field with its description, input example), optional `# Actor output Schema`, `# API` (generated JavaScript/Python/CLI client examples, MCP server JSON config, OpenAPI link).
- Validity: CommonMark parses it fine. 4-6 H1s per page (`# README`, `# Actor input Schema`, …). README code fences are balanced. The author's README can hold raw HTML (product page: `<p align="center"><img …></p>` banner; 4 of 36 corpus pages have HTML blocks, all in the README).
- Junk: the two platform sections, the `# API` section, the `# Changelog` pointer. Nothing of the actor's own content is missing.
- In the 36 corpus pages no README has its own H1 (README headings start at `##`; on the HTML page the README's top heading is an `<h2>` as well), so `# Changelog` and `# API` H1 lines always come from the platform template.
- Actor sub-page `/<author>/<actor>/api`: the corpus has the main page and the `/api` page of the same actor; the two server Markdown files are byte-identical. Another corpus page `/<author>/<actor>/examples/<slug>` has only `## How to integrate an Actor?` of these sections.

HTML path (forced): company-enrichment 29082 chars, producthunt 17737 chars, `quality=1.00`. Worse than the default path:
- H1 lost (the title becomes a plain line), `Try for free` link twice, metadata (developer, categories, stats) missing, a stray empty nested list at the end.
- Every README code block comes out empty (```` ``` ```` + ```` ``` ````): apify renders code as `<pre><div …><pre class="prism-code"><code><div class="token-line">…` (nested `<pre>`).
- README headings `#### 2. Is it legal to use this data?`, `#### 3. Do I need a … token or login?`, `### ⚖️ Is it legal to scrape this data?` are dropped with their text kept under the previous heading. Checked offline with the harness: renaming only their `id` attributes (`2-is-it-legal-…`, `…-or-login`, `is-it-legal-…`) brings all three back, so rs-trafilatura discards headings by `id` patterns (legal, login).
- Fixing the HTML path needs a `content`/`remove` rule plus at least two extractor-level fixes (nested `<pre>`, id-based heading discard), and the input schema would be lost (it is a separate tab in the HTML).

Non-actor two-segment pages: `/store/categories/lead-generation` (7410 chars) and `/use-cases/lead-generation` (6496 chars) answered HTML even with `Accept: text/markdown` (title set, quality 0.70 / 0.85), so they go through HTML extraction today.

Offline prototype (`drop.ts`, fence-aware section removal) on the server Markdown, dropping the sections that start at the exact lines `## What's an Apify Actor?`, `## How to integrate an Actor?`, `# Changelog`, `# API`:
- producthunt 21132 chars, company-enrichment 32448 chars. markdown-it: H1s = name, README, Actor input Schema, Actor output Schema; 7 fences each, all from the README; 1 HTML block (the README banner).
- 36 corpus actor pages: each heading matched at most once per page; 4 dropped on pages with a changelog, 3 on the others, 1 on the examples page.

## Part 3. The plan

Approach: keep apify's own Markdown (it carries the README verbatim, with code blocks and every heading) and add a general rule field that removes named sections from Markdown the server sent. The HTML path is not used for apify.

Engine (Lightpanda tree, written back with `just patch`):
1. `src/site_rules.zig`: new optional rule field `removeSections: [][]const u8`. Each entry is an exact ATX heading line (`#` × 1-6, a space, text). `validate` rejects an entry that is not of that form (`error.InvalidRule`). Older binaries ignore the field, so for them the rule matches with no known fields, `any()` stays false and today's output is kept.
2. `src/lightpanda.zig`: `RuleOpts.remove_sections`; `applySiteRule` copies it; `RuleOpts.any()` does not count it, so a rule with only `removeSections` keeps `Accept: text/markdown`. Passed to extraction next to `page_type` (`extract.remove_sections`).
3. `src/browser/trafilatura.zig`, served-Markdown branch (both the `extract.result` branch and the direct dump branch): remove each section whose heading line equals an entry, from that line up to the next ATX heading of the same or a higher level, or the end. Lines inside fenced code blocks (``` or ~~~, CommonMark closing rules) are never headings, so `# comment` lines in Python examples do not end or start sections. Runs of blank lines left by a removal collapse to one blank line. On the HTML path the field does nothing (CSS `remove` is the tool there); documented.
4. `rules.json`: `{"host": "apify.com", "path": "/*/*/", "removeSections": ["## What's an Apify Actor?", "## How to integrate an Actor?", "# Changelog", "# API"]}`.
5. `docs/design.md`: rule field list and the pass-through paragraph describe `removeSections`.

How the rule tells actor pages apart: the path `/*/*/` matches every two-segment path, but the field acts only on Markdown the server sent, and a rule with only this field does not change the request. Non-actor pages checked (`/store/categories/…`, `/use-cases/…`) come back as HTML and are unaffected; on any served Markdown page only sections starting at those four exact heading lines are removed. No `content`/`remove` field is added, because those would turn the Markdown request off for every matched page.

Tests:
- Zig unit tests for the section removal: removes a named H2 up to the next H2 and keeps deeper headings inside it out; an H1 entry removes to the next H1 or the end; `# x` inside ```` ``` ```` and `~~~` fences is not a heading (both as start and as end); an absent heading leaves the text byte-identical; `## Pricing` is not matched by `## Pricing extra` (exact line); blank-line collapse.
- `site_rules` parse test: valid `removeSections`, invalid entries (`API`, `#API`, `####### x`) → `InvalidRule`.
- `acceptsMarkdown` test: a rule with only `remove_sections` keeps the Markdown request; with `remove` as well it does not (existing behaviour).
- Fetch test through the test HTTP server: a new negotiated route serving a Markdown document modelled on the apify structure (invented text: name H1, metadata, Pricing, the two platform sections, `# README` with a fenced Python block holding `# API` and `# Changelog` comment lines and an `## API` README H2, `# Changelog`, `# Actor input Schema`, `# API` with a fence). Expected full Markdown asserted with the shipped apify rule; and the same route without a rule returns the document unchanged.
- `tests/rules.bats`: live test `apify actor page returns its own Markdown without platform sections` on check URL 2: first line `# …Actor`, `# README` present, `# Actor input Schema` present, no line `## What's an Apify Actor?`, `## How to integrate an Actor?`, `# API`, `## MCP server setup`, `## OpenAPI specification`; even number of fence lines.
- Controls: rule entries renamed to a non-matching heading → fixture test fails; fence handling disabled → fence test fails.

Behaviour checks (step 3):
- Both check URLs with the rebuilt `dist/snitchmd` and repo rules (scratch `XDG_CONFIG_HOME`): output equals the step-1 server Markdown with the four sections removed (compared with the offline prototype applied to a fresh default-path fetch; diff must be exactly the removed ranges). Expected about 21.1k and 32.4k chars.
- Markdown validity judged with markdown-it (CommonMark): first block is the H1, every fence closed (fence tokens equal the source's README fences), no heading text left empty, no literal markup outside code; plus a line check that none of the removed heading lines and none of the API-section markers remain.
- Retention: every line of the source outside the removed ranges is in the output, in order (line-diff check), so no README text is lost.
- Corpus: the prototype over the 36 snapshots shows which sections go per page (done in step 1); the Zig implementation is run on the same snapshots through a small test or harness and compared with the prototype.
- apify.com fetch budget: 6 used; step 3 needs 3 at most (two checks, one bats run).

Not covered: the HTML-path extractor defects found here (nested `<pre>` code emptied; rs-trafilatura heading discard by `id` patterns such as `legal`/`login`) are recorded in `docs/design.md` as known defects and not fixed in this task, since apify no longer needs the HTML path.

## Part 4. Author assumptions (not verified facts)

- Apify keeps serving `text/markdown` for actor pages to snitchmd's Accept header; if it stops, the page goes through the HTML path with its defects (no rule field affects it).
- Apify demotes README headings so a README never contributes an H1; based on 36/36 corpus pages, not on documentation.
- The platform heading texts are a site-wide template, stable across actors (36/36 identical); a template wording change makes the rule a no-op, not a breakage.
- "The actor's own content" means: name, description, metadata, pricing, README, input and output schema. The two platform sections, the generated API client examples and the changelog pointer are not the actor's own content.

## Product questions

1. Keep `# Actor input Schema` and `# Actor output Schema` (actor's own definitions; on the HTML site they sit on the Input tab, not the default README tab)? Recommendation: keep.
2. Actor sub-pages (`/api`, `/input-schema`, `/pricing`, `/issues`, `/changelog`, `/examples/<slug>`) match `/*/*/` by prefix. The server sends the same document for `/api` as for the main page, so `/api` also loses its `# API` section. Rule paths have no exact-length or negation form. Recommendation: accept (one document, one treatment); the alternative is an engine path-matching extension.
3. Raw HTML from the author's README (`<p align="center"><img …>`) stays in pass-through output (CommonMark-valid HTML block). Recommendation: leave as is in this task; stripping HTML/images from server Markdown would be a general pass-through change.
