# Plan review request: SIT-030

You review an implementation plan before any code is written. Read-only. Project root: the current directory (snitchmd, a CLI that fetches a page with a patched Lightpanda browser and prints the main content as Markdown).

Task (from `docs/sites.md`):

> - [ ] SIT-030 Return clean valid Markdown for Datarade data product pages
>   Datarade product pages (`datarade.ai/data-products/<slug>`) return only the data product as clean valid Markdown.
>
>   DoD: `snitchmd <url>` on these pages returns only the main content as valid Markdown. Check on:
>   - `https://datarade.ai/data-products/google-search-engine-ranking-data-1bn-serps-monthly-100-iglg-networks`
>   - `https://datarade.ai/data-products/10-000-hours-of-german-multi-speaker-conversation-audio-fu-avant-garde`
>   - `https://datarade.ai/data-products/1-6m-brazilian-companies-5x-better-quality-brazilian-of-b2-xverum`

Constraints from the batch brief: the fix must hold for the page class, not for one page; no per-page hacks; engine-level fixes are allowed when the defect is general; existing rules and their live tests (Upwork, Reddit, Shopify, X, Wikipedia) must keep working; live fetches per domain stay under about 10 per task; fetch target sites only with snitchmd; dependency manifests change only through package-manager CLIs; no vendoring of third-party crates to change a few lines (extractor defects are worked around in the project's own code: `dump.zig` extractor input or the wrapper, or in rules); smallest complete change; `patches/lightpanda.patch` is the source of truth for edits in `3rdparty/lightpanda` (`just patch`). Lightpanda does not match `:has(> …)` correctly; `:has(<descendant selector>)` works (SIT-029).

Answer format: verdict (`approve` / `revise`), then numbered remarks with severity P0 (plan cannot work / wrong result), P1 (must change), P2 (should consider). For each remark: what, why (with file/line evidence where possible), and the concrete change to the plan.

## Part 1. Existing code facts (verified)

1. Pipeline for HTML-path pages: Lightpanda renders the page, applies the matching `rules.json` rule (`3rdparty/lightpanda/src/lightpanda.zig` `applySiteRule`, `removeMatching`), dumps HTML for the extractor (`src/browser/trafilatura.zig` `render`: `newlines_as_br = true`, `drop_variant_classes = true`), `src/rust/trafilatura/src/lib.rs` runs rs-trafilatura (git rev 2a4f56e) and converts its `content_html` with the vendored quick_html2md (`src/rust/html2md`). Rules v1 fields: `host`, `path`, `waitFor`, `content`, `remove` (`src/site_rules.zig`). A matching rule turns off the `Accept: text/markdown` request; datarade.ai answers HTML anyway.
2. `dump.zig` `newlines_as_br` writes `<br>` for text newlines only when the computed `white-space` of the parent keeps newlines (`keepsNewlines`, dump.zig:645-660).
3. External stylesheets: `Frame.loadExternalStylesheet` (Frame.zig:2742) returns early unless `session.load_resources.stylesheet`. `Config.init` (Config.zig:614-623) turns stylesheet loading on by default only for `mcp` and `agent` ("The agent-facing modes read visibility, which is wrong without external stylesheets"); `fetch` (used by `snitchmd <url>`) loads none unless `--load-resources stylesheet` is passed, which replaces the default. The fetch markdown path does not strip invisible elements unless `--strip-mode invisible` is given (`dump.zig:517`, `trafilatura.zig:48-51`).
4. Re-measured on 2026-12-06 with the current `dist/snitchmd` (commit 44e9860 build), no datarade rule: all three check URLs rc 0, `quality=1.00`, `page_type=article`; chars 14778 / 12962 / 23240. A scratch harness calling `trafilatura_markdown` from the current source on the saved `--html-output` HTML (after removing class tokens containing `:`) reproduces the live output byte for byte.
5. Page structure (same on all three pages and consistent with 13 corpus snapshots in `.local/motherlode/`): `main > .page-content` holds `.breadcrumbs`, `.sticky-page-navbar`, `.product-hero` and `.product-main-area`. `.product-hero`: `h1`, provider link `a.provider`, `.provider__trust-subheader` (rating link `[No reviews yet](#provider-profile-reviews)` or `[5.0(1)](…)` plus a `span.provider-verified-badge` "Verified Data Provider", rendered glued), `.product-hero__header-actions` (`Contact Provider`, `Save for later`), `.samples-display > .samples-display__request-access` (a sample table whose cells are `xxxx` placeholders plus a `Sign In To Preview Data` link; the gated state for anonymous visitors). `.product-main-area`: `.product-content` (`.dataset__facts`, then `section.content-section` blocks each with `h2.header`: Data Dictionary, Description, Country Coverage, History, Volume, Pricing, Suitable Company Sizes, Quality, Delivery, Use Cases, Categories, Related Searches (google only, `a.search-tag` links), Related Products (`a.product-card` cards), Frequently asked questions) and `.product-sidebar` (`Report this product` link, a price box repeating the pricing table and `Starts at`, provider card `a.header > h3 + tagline`, `Verified Provider`, `section.trusted-by` with logos, response-time stats, a `Promoted` ad).
6. Current output junk: `Contact Provider` / `Save for later`; the placeholder table and `Sign In To Preview Data`; `[No reviews yet](#provider-profile-reviews)Verified Data Provider`; empty `## Related Products` (all) and `## Related Searches` (google) headings (their links are dropped by the extractor); `Request detailed pricing` link (`.product-content__pricing-cta`); after the FAQ the whole sidebar: report link, second pricing table, `Starts at`, provider card, `Verified Provider`, `#### Trusted by`, response stats.
7. Current output, wrong or unclear content: prices with a Datarade discount print as `$6,000$5,400 / purchase` (`span.pricing-plan__base-price` struck list price, then `span.pricing-plan__price` with the unit). `Suitable Company Sizes` and `Delivery` render every `.checked-tag-group__item`, active or not; on google `Small Business` is inactive (the page's FAQ JSON-LD says "best suited if you're a Medium-sized Business or Enterprise"), yet the output lists it.
8. Current output, invalid Markdown: the sidebar provider card renders as `[### IGLG Networks PREMIUM …` + blank line + `](/data-providers/iglg-networks/profile)` on all three pages (`<a><h3>…</h3>…</a>` written as a heading inside link text: literal `[###` paragraph and a stray `](…)` paragraph). GFM tables parse as tables (markdown-it default preset 5/5, 4/4, 5/5), no code blocks.
9. Current output, lost structure: `.product-content__description` is plain text with `\n` line breaks (google: `Core Data Extraction Capabilities\n- Organic …\n\n- Commercial …`; german: `‣ Volume: …\n‣ Format: …`; brazil: `✔ 1.6M+ Verified Companies …\n✔ …`). The output joins it into one paragraph. A probe run (`--script-file` writing to `document.title`): computed `white-space` of the description is empty and `document.styleSheets` holds only 3 inline sheets; the 4 `<link rel=stylesheet>` files (`/vite/assets/application-*.css` etc.) are not loaded. The same URL with `--load-resources stylesheet`: the description comes out with paragraphs and hard breaks (`Core Data Extraction Capabilities\` then `\- Organic …`), every other line of the output is identical.
10. Hero loss when the Related Products section is removed (bisected offline on the saved HTML, debug build of the harness prints rs-trafilatura's decisions): with the `a.product-card` cards present the page is classified `article` (confidence 0.55) and a div holding hero and main column is extracted; with the cards removed it is classified `product` (0.95) and the PRODUCT profile (`rs-trafilatura src/page_type/mod.rs:216-260`, content selectors include `.product-content`, checked first in `extract.rs:1838-1849`) picks `.product-content`, which excludes the hero: the H1 and provider disappear, quality 0.8. Same on brazil. Forcing `Options.page_type = Article` in a scratch copy of the wrapper restores the hero. `content: "main"` in the rule does not change this. All 13 corpus product pages and the 3 check pages have 3-4 related product cards.
11. Retention reference: the `--html-output` files saved in planning were taken without any datarade rule. Datarade requests used in planning: 5 (3 check URLs, 1 probe, 1 stylesheet run).
12. Tests that exist: `tests/rules.bats` (live tests per rule; `fetch_with_rules` helper uses the repo `rules.json`), Zig tests `just test` (2467) including fixture tests that read the shipped `rules.json`, apply its removals to a fixture and run the production extractor (`src/lightpanda.zig` test `fetch: the shipped shopify rule and the extractor keep the whole app listing`, fixtures in `src/browser/tests/snitchmd/`), converter unit tests (`cargo test -p quick_html2md@0.2.1`). `testing.zig` `HtmlRunnerOpts.load_resources` lets a test page load stylesheets.

## Part 2. The plan

### A. Site rule (rules.json)

New rule, placed with the other site rules:

```json
{
  "host": "datarade.ai",
  "path": "/data-products/",
  "remove": [
    ".product-hero__header-actions",
    ".provider__trust-subheader",
    ".samples-display__request-access",
    ".checked-tag-group__item:not(.active)",
    ".pricing-plan__base-price",
    ".product-content__pricing-cta",
    "section.content-section:has(.search-tag)",
    "section.content-section:has(.product-card) > h2",
    ".product-sidebar"
  ]
}
```

- `.samples-display__request-access` is the gated preview only; a public sample rendered without that wrapper stays.
- `.checked-tag-group__item:not(.active)` keeps only the options the product has (company sizes, delivery methods, frequencies, formats).
- `.pricing-plan__base-price` drops the struck list price and keeps the price shown as the current one (see product question 2).
- Related Products: only its heading is removed. The cards stay in the DOM because removing them flips rs-trafilatura's page type to `product` and loses the hero (fact 10); the cards themselves produce no Markdown.
- No `content` selector: the extractor already keeps only hero plus main column; `content: "main"` gives identical output.

### B. Description line breaks (product question 1, recommended B1)

- B1 (recommended, engine-level, general): `fetch` loads external stylesheets by default, like `mcp` and `agent` (Config.zig:614-623: extend the default to `.fetch`; an explicit `--load-resources` still replaces it). Then `white-space: pre-line` / `pre-wrap` from linked CSS reaches `newlines_as_br` on every site, not only Datarade. Gate before keeping it: A/B on reference pages with the current binary, `--load-resources stylesheet` vs default (Wikipedia Web_scraping, Stack Overflow 11227809, GitHub lightpanda-io/browser, paulgraham greatwork, MDN User-Agent, the SIT-027 Upwork page, the SIT-028 Reddit page, Shopify pricemole): one fetch each way per domain, compare Markdown and wall time. Keep B1 only if the outputs are identical or better and the time cost is small; otherwise fall back to B2 and report.
- B2 (fallback): a rule field (for example `"stylesheets": true`) that turns on stylesheet loading for matching pages only (`site_rules.zig` Rule field, applied to the session before navigation in `lightpanda.zig` fetch; unknown fields are already ignored by older binaries).
- B3: no change; descriptions stay one paragraph.

### C. Not changed

- The converter defect in fact 8 (`<a>` wrapping a heading gives invalid Markdown) is general, but after the rule it does not occur on this page class (the sidebar is removed). Reported as a finding for a separate task, not fixed here.
- The rs-trafilatura page-type flip (fact 10) is upstream behaviour; worked around by keeping the cards (A). Recorded as an upstream defect in the Implemented block.
- Country Coverage stays as the page shows it: region labels such as `Africa (58)` and one country per paragraph (250 lines on google and german). It is product data; the converter has no list structure to work with (plain divs).
- FAQ stays (product-specific Q/A).
- `\[Sample\] Data Rade 100 Companies Data Rade 100 Companies` is the page's own text and stays.

### D. Tests

- Zig fixture test in `src/lightpanda.zig`, pattern of the shopify test: `src/browser/tests/snitchmd/datarade_product.html`, a trimmed copy of the real structure (hero with actions, trust subheader, gated sample, facts, Description with `\n` text and a linked fixture stylesheet setting `white-space: pre-line`, sections including an inactive company size, a discounted price, pricing CTA, Related Searches, Related Products with cards, FAQ, sidebar). Reads the shipped `rules.json`, matches a `/data-products/` URL, applies removals, runs the production extractor, expects the full Markdown. With B1 the test page loads stylesheets (`load_resources.stylesheet`) and the expected output has the description breaks; plus a Config test that `fetch` defaults to stylesheet loading and that an explicit `--load-resources` replaces it.
- `tests/rules.bats` live test `datarade data product returns only the product as clean Markdown` on the google check URL: starts with the product H1, has `## Description` with the `Core Data Extraction Capabilities` line followed by a hard break, has `## Pricing` and `## Frequently asked questions`; none of `Contact Provider`, `Save for later`, `Sign In To Preview Data`, `xxxxxxxxxx`, `Verified Data Provider`, `Request detailed pricing`, `Related Products`, `Related Searches`, `Report this product`, `Trusted by`, `Small Business`, `$250$225`.
- `just test`; with B1 also the clean patch replay (`BUILD_DIR=<scratch> scripts/build.sh prepare`) as in SIT-029. No converter change, so converter tests are not rerun.

### E. Behaviour checks

- Live, repo `rules.json` via a scratch `XDG_CONFIG_HOME`, rebuilt `dist/snitchmd`: google via the bats test, german and brazil with `--no-cache --json --html-output`. Datarade requests in total: 5 planning + 2 + 1 bats = 8.
- Markdown validity (scratch markdown-it script): CommonMark parse has no `code_block`/`fence`/`html_block`/`html_inline` tokens, no empty heading, exactly one H1 equal to `.product-hero h1` text, no text token with literal `#`-heading, `**`, `[..](` or a line starting with `[#` or `](`; GFM parse (markdown-it default) turns every pipe table in the source into a table. The `*******` masked example in the german data dictionary (the page's own value) is a literal by CommonMark and is accepted.
- Retention against the HTML saved without a rule in planning: every leaf text of the hero H1, provider link and `.product-content` minus removed parts (the removed selectors applied by cheerio) is found in the output text rebuilt from markdown-it tokens. Offline result for the candidate: 393 / 379 / 197 texts, only the FAQ JSON-LD `<script>` missing.
- Chrome strings from the bats list absent on all three pages.
- Offline candidate result (cheerio removal + harness + description newlines emulated as `<br>`; the emulated google description equals the live `--load-resources stylesheet` output): google 11848 chars, german 10767, brazil 12051, one H1 each, tables 3/3, 2/2, 3/3.
- Existing rules: the new rule matches only `datarade.ai/data-products/…`. With B1 the A/B above covers the other rules' sites; then `bats tests/rules.bats -f 'datarade'` only (the supervisor runs the full live suite at the end of the batch).

## Part 3. Author assumptions (not verified)

- The gated sample wrapper `.samples-display__request-access` is what every anonymous visitor gets; a product with a public sample would render it without that wrapper (not seen on any sample).
- Every product page has related product cards, so the classifier stays at `article` (13 corpus pages + 3 check pages all have them; a page without cards would lose the hero today too, with or without the rule).
- The struck `pricing-plan__base-price` is the list price and `pricing-plan__price` the price via Datarade; the FAQ text says "starts at USD2.50 … offers a 10% discount when you buy data from them through Datarade".
- Loading stylesheets in `fetch` costs a few extra requests per page and some time; MCP and agent modes already run with it by default, so the CSS code path is exercised.
- Datarade pages outside `/data-products/` (category, provider, search) are other page classes and are not targeted; the rule path does not match them.
