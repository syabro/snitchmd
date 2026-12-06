# Plan review request: SIT-032

You are reviewing an implementation plan before any code is written. Read-only. Project root: the current directory (snitchmd: a CLI that fetches a page with a patched Lightpanda browser and extracts the main content as Markdown with rs-trafilatura plus a patched quick_html2md converter).

Task (from `docs/sites.md`):

> - [ ] SIT-032 Return clean valid Markdown for n8n integration and workflow pages
> n8n integration (`n8n.io/integrations/...`) and workflow template (`n8n.io/workflows/<id>-<slug>/`) pages return only their own content as clean valid Markdown.
> DoD: `snitchmd <url>` on these pages returns only the main content as valid Markdown. Check on:
> - `https://n8n.io/integrations/shopify/and/whatsapp-business-cloud/`
> - `https://n8n.io/workflows/8225-track-weekly-keyword-rankings-with-google-serp-serper-api-and-google-sheets/`
> - `https://n8n.io/workflows/5831-automate-support-qa-reviews-with-intercom-gpt-and-google-sheets/`

Constraints from the batch brief: no overfit (fix must hold for the page class, not strings of the sample pages); per-site fixes go to `rules.json`; extractor defects are worked around only in the project's own code that prepares the extractor input (`3rdparty/lightpanda/src/browser/dump.zig`, extractor path only) or in the wrapper `src/rust/trafilatura/src/lib.rs`, never by vendoring rs-trafilatura; engine edits are written back to `patches/lightpanda.patch` with `just patch`; at most ~10 live requests to n8n.io for the whole task (5 used); Lightpanda mis-handles `:has(> …)`; changing a `fetch` default for all sites (requests, timing) is not approved in this batch.

## Part 1. Existing code facts (verified)

1. Pipeline: `fetch` renders the page, applies the matching `rules.json` rule (`remove` selectors on the DOM, optional `content`, `pageType`, `stylesheets`), serializes the DOM for the extractor with `dump.zig` (`3rdparty/lightpanda/src/browser/trafilatura.zig` sets `html_opts.drop_variant_classes = true`, which leaves out class tokens containing `:`), then rs-trafilatura picks the content and `src/rust/html2md` converts `content_html` to Markdown. Rule path matching (`site_rules.zig` `pathMatches`): `/`-separated segments, `*` matches one segment, the pattern matches when its segments run out first; first matching rule wins.
2. `dump.zig` already has `isShellElement` / `hasSectioningAncestor`: `<header>`/`<footer>` count as page chrome only outside `article`, `aside`, `main`, `nav`, `section` (or the matching roles). That is used for the `strip.shell` option, not for the extractor input.
3. rs-trafilatura (pinned rev 2a4f56e) behaviour found while debugging:
   - `extract.rs` `push_filtered_html_children`: skips `<header>` and `<footer>` unless inside `article`/`main`. A `<header class="section-header">` inside a `<section>` with the section's `<h2>` is dropped.
   - `extractor/tags.rs` `TAGS_TO_CLEAN` contains `button`; an accordion heading `<h3><button>Question?</button></h3>` (WAI-ARIA accordion pattern) loses its text.
   - `selector/discard.rs`: substring match `class contains "widget"` (also "meta", "rating", "button", "-icon", …) discards the element. n8n uses `code-media-widget` and `bg-surface-backgrounds-widget` on content containers.
   - When the main extraction is short, the fallback extraction returns plain paragraphs of the whole page (no headings, no links).
4. Current output of `dist/snitchmd` (measured today, HTML path, harness reproduces it byte for byte):
   - Integration pair page: 10588 chars. Main extraction kept 60 chars, fallback used (warning "Used fallback extraction: 10567 chars (was 60 chars)"); output identical for every `pageType`. No H1, no headings, no links. Contains the llms.txt pointer, a 5276-char description of another workflow (teaser section), action lists without names, FAQ answers without questions, forum excerpts, "Trusted by", generic n8n feature texts, nine testimonials. WhatsApp actions, H1, section headings, FAQ questions missing.
   - Workflow pages 8225 / 5831: 3056 / 3115 chars. Above the H1: `See [llms.txt](/llms.txt) …`, `[Back to Templates](/workflows/)`, a truncated node icon list (`- Google Sheets … - +6`). After the description: related template cards as headings inside links (`[### Title` … `](/workflows/…)[### …`), 6 / 12 broken lines: invalid Markdown (known converter defect, not fixed: a link that wraps a heading). Their `More templates by …` H2 is dropped (header rule above).
   - Single-app integration page `/integrations/shopify/` (extra sample): 47574 chars, mostly a 772-item cross-integration link grid with headings inside links. Different layout from the pair page.
5. Page structure (n8n Nuxt site, same on all samples):
   - Pair integration page `/integrations/<a>/and/<b>/`: top-level `section`s with named classes: `.section-integration-hero` (breadcrumb `nav.base-breadcrumbs`, `h1`, intro, CTA links `a.type-action-label`), `.section-how-to-connect` (`header.section-header > h2`, one of five steps in the DOM inside `div.code-media-widget`, step buttons), `.workflow-template-teaser` (another template's description), `.section-integration-workflows` (template cards), unnamed "Build your own" section (`header.section-header` with `h2` + description, two `.section-supported-actions` blocks each with `h2`, tab buttons, two `table`s), `.section-integration-comparison-cards` (inside `div.bg-surface-backgrounds-widget`: `h2`, two app description cards with docs links), `.section-other-integrations`, unnamed CRM banner (`.preset-banner`, `a.type-action-label`), `.section-related-blog-posts`, unnamed FAQ section (`header.section-header` `h2`, items `h3 > button` + `[role=region]` answer), `.section-community-posts`, unnamed "Contact Sales" CTA (`h2`, `a.type-action-label`), unnamed "Trusted by" (no heading), unnamed "Why use n8n" (`[aria-label="Change feature"]` tabs), unnamed testimonials (`li.testimonial-slide`, no heading), unnamed "Start building" CTA. Before them `p.sr-only` with the llms.txt link.
   - Workflow page `/workflows/<id>-<slug>/`: one outer `section` holding the hero (`a.back-link`, `ul[class~="group/icons"]` node icons, `h1`, "Use for free" button, `n8n-demo` canvas), a details section (`.content-label-stack` blocks Created by / Last update / Categories, `.share-links`, description `div.content-styles`), then 1-3 related sections (`header.section-header > h2` + `a.card` grid, cards repeat `ul[class~="group/icons"]`).

## Part 2. The plan

### A. Engine: extractor input (dump.zig, extractor path only)

New `dump.Opts` field (e.g. `extractor_tags: bool`, set next to `drop_variant_classes` in `trafilatura.zig`). When set, the serializer writes (start and end tag):
- `<header>` that has a sectioning ancestor (reuse `hasSectioningAncestor`) as `<div>`: such a header is that section's header by the HTML spec and by the project's own `isShellElement`; rs-trafilatura drops it with the section's heading.
- `<button>` with an `h1`-`h6` ancestor as `<span>`: the accordion-heading pattern; rs-trafilatura removes every `button` with its text.
Nothing else changes; `--dump html` and `--html-output` stay as they are. Zig unit test in `dump.zig` (like the `drop_variant_classes` test): a page-level `<header>` stays `header`, a header inside `section` becomes `div`, a button in an `h3` becomes `span`, a button outside headings stays. The `widget` substring discard is not worked around (no class-level principle that would not be a per-site hack); it is recorded as an upstream defect in the docs.

Offline evidence: on the pair page with the rule below, this restores the 4 section H2s and the 5 FAQ questions; on 13 saved pages from earlier tasks (gh, mdn, orto, pg, reddit, reviews, so, wiki, pricemole, supermetrics, datarade, capterra ×2) Markdown is byte-identical with and without it.

### B. rules.json

Rule 1 `{"host":"n8n.io","path":"/integrations/*/and/*/"}`, `remove`:
- `p.sr-only:has(a[href$="llms.txt"])`
- `nav.base-breadcrumbs`
- `.section-integration-hero a.type-action-label` (CTA links)
- `section.section-how-to-connect` (its only DOM content, one of five generic steps, sits in a `widget` container the extractor drops; without the section the H2 would be left empty)
- `section.workflow-template-teaser`, `section.section-integration-workflows`, `section.section-other-integrations`, `section.section-related-blog-posts`, `section.section-community-posts`
- `section:has(a.type-action-label):not(:has(h1, .section-header))` (CRM banner, Contact Sales, Start building)
- `section:has([aria-label="Change feature"])` (generic "Why use n8n")
- `section:not(:has(h1, h2, h3))` (Trusted by, testimonials)

Rule 2 `{"host":"n8n.io","path":"/workflows/*/"}`, `remove`:
- `p.sr-only:has(a[href$="llms.txt"])`, `a.back-link`, `ul[class~="group/icons"]` (truncated node icon list, also in the cards)
- `body:has(n8n-demo) section:has(header.section-header):not(:has(h1))` (related template sections; the `n8n-demo` guard keeps the rule from emptying `/workflows/categories/…` listings, which the path also matches)

Kept on the pair page: H1, intro, "Build your own" H2 + description, the two "supported actions" H2s with their four tables, FAQ (H2, five H3 questions, answers). Kept on workflow pages: H1, Created by, Last update, Categories, the full description.

Offline result (cheerio removal + class filter + retag + harness): pair page 3830 bytes (headings: H1, Build your own, Shopify supported actions, WhatsApp Business Cloud supported actions, FAQ, five H3 questions), workflow pages 2011 / 1273 / 2011 bytes (8225 / 5831 / 2903). One H1 each, markdown-it clean, no `[#` or `](` line starts.

### C. Tests

- Fixtures in `3rdparty/lightpanda/src/browser/tests/snitchmd/` with the real structure and class tokens, invented text: `n8n_integration.html` (all sections above), `n8n_workflow.html` (hero, details, two related sections). Zig tests in `src/lightpanda.zig` like the capterra one: the shipped rule gives the full expected Markdown. Control runs: with the rule's selectors disabled and with the new dump option off, the tests fail.
- Add an n8n case to `fetch: shipped remove rules strip clutter without dropping article links` if a guard needs it (the `n8n-demo` guard: a listing fixture keeps its sections).
- `tests/rules.bats`: live tests, one for the pair page, one for a workflow page; structure-only assertions (starts with `# `, has `## FAQ`, has a `### ` question, no line starting `[#` or `](`, no llms.txt / Back to Templates / Contact Sales lines).
- `just test` (full engine suite), `just patch` with a clean replay, `just dev` before the live checks.

### D. Behaviour checks

- Live (after the rebuild, repo `rules.json` via scratch `XDG_CONFIG_HOME`, `--no-cache --json --html-output`): the three check URLs; the bats runs use a `SNITCHMD` wrapper that saves Markdown and HTML, so the two bats tests double as two of the three checks. n8n requests: 5 + 3 = 8.
- Harness on each live post-removal HTML must give the live Markdown byte for byte.
- Validity: markdown-it CommonMark + GFM tables parse: exactly one H1 (the page `h1`), no empty heading, no literal `#`/`**`/`[…](` in text tokens, no code block unless the source had `pre`, no line starting `[#` or `](`, tables parse as table tokens.
- Retention, computed from the HTML saved without the rule, not from the rule's selectors: pair page, text nodes of the hero `h1` + intro, the "Build your own" section, the FAQ section (questions and answers); workflow page, text of the `h1`, `.content-label-stack` blocks and the description `div.content-styles`. Allowed missing: tab button labels (`Order`, `Product`, …), CTA/button texts. Any other missing text fails. Negative control: delete one FAQ answer from the output, the check must fail.
- Junk check: none of llms.txt, Back to Templates, `+N`, testimonial quotes, forum excerpts, teaser text, "Trusted by", "Why use n8n" headings.
- Regression for the engine option: the 13 saved pages above through the harness with and without the option (byte-identical expected); report any diff.

### E. Not covered (to be named in the Implemented block)

- How-to-connect step and the "integration details" app descriptions: lost to rs-trafilatura's `widget` substring discard (upstream defect).
- Supported-action tab labels (`Order`/`Product`) are buttons and are dropped; tables have no header row so the converter uses the first row as the header.
- Workflow 8225 description has no list structure in the site's DOM; `Last update` repeats in the site's own text; `[Sr.no](http://Sr.no)` is the site's link.
- Single-app integration pages `/integrations/<app>/` (different layout) are not covered by rule 1.

## Part 3. Assumptions (author's, not verified facts)

1. "Integration pages" in the task means the pair pages `/integrations/<a>/and/<b>/` (the check URL and the only corpus sample); single-app pages `/integrations/<app>/` are a different class and stay out of scope. Product question for the supervisor.
2. The page's own content of a pair page is: intro, supported actions, FAQ. Template teaser and cards, other integrations, tutorials, forum posts, generic "Why use n8n", testimonials and CTAs are not its own content.
3. The truncated node icon list above a workflow H1 is chrome (3 names plus `+N`), not content.
4. The extractor-input change is general and safe because rs-trafilatura already keeps headers inside `article`/`main` and `isShellElement` already treats section headers as content.

## Questions to the reviewer

Verdict (approve / revise), findings with priority P0-P3. In particular: is the dump.zig option scoped correctly (sectioning ancestors incl. `aside`/`nav`, buttons in headings only) and are there risks for other sites; are the selectors class-robust and free of overfit; is the `n8n-demo` guard sound; is the validity/retention method sufficient; anything in the plan nobody asked for.
