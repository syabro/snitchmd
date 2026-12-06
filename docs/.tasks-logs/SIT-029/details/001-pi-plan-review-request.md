# Plan review request: SIT-029

You review an implementation plan before any code is written. Read-only. Project root: the current directory (snitchmd, a CLI that fetches a page with a patched Lightpanda browser and prints the main content as Markdown).

Task (from `docs/sites.md`):

> - [ ] SIT-029 Return clean valid Markdown for Shopify App Store listings
>   Shopify App Store app pages (`apps.shopify.com/<app>`) return only the app listing as clean valid Markdown.
>
>   DoD: `snitchmd <url>` on these pages returns only the main content as valid Markdown. Check on:
>   - `https://apps.shopify.com/pricemole`
>   - `https://apps.shopify.com/supermetrics`
>   - `https://apps.shopify.com/1-click-bundle-builder`

Constraints from the batch brief: the fix must hold for the page class, not for one page; no per-page hacks; engine-level fixes are allowed when the defect is general; existing rules and their live tests (Upwork, Reddit, X) must keep working; live fetches per domain stay under about 10 per task; dependency manifests change only through package-manager CLIs (`cargo add`/`cargo remove`), never by hand; smallest complete change; `patches/lightpanda.patch` is the source of truth for edits in `3rdparty/lightpanda` (`just patch`).

Answer format: verdict (`approve` / `revise`), then numbered remarks with severity P0 (plan cannot work / wrong result), P1 (must change), P2 (should consider). For each remark: what, why (with file/line evidence where possible), and the concrete change to the plan.

## Part 1. Existing code facts (verified)

1. Pipeline for HTML-path pages: Lightpanda renders the page, applies the matching `rules.json` rule (`content` selector, `remove` selectors, also inside shadow roots; `3rdparty/lightpanda/src/lightpanda.zig` `applySiteRule`, `removeMatching`, `dumpRoot`), dumps HTML; `3rdparty/lightpanda/src/rust/trafilatura/src/lib.rs` runs rs-trafilatura (git dependency, rev 2a4f56e, `trafilatura/Cargo.toml`) and converts its `content_html` with the vendored, patched quick_html2md in `3rdparty/lightpanda/src/rust/html2md`. The Rust workspace is `3rdparty/lightpanda/src/rust/Cargo.toml` (members `ffi`, `html5ever`, `render`, `trafilatura`).
2. Rule matching (`src/site_rules.zig` `pathMatches`): host exact (ignoring `www.`), path by `/`-segments from the start, `*` is one segment, the pattern matches when its segments run out first. So `path: "/*"` matches every non-root path of the host, including `/<app>/reviews`, `/categories/...`, `/partners/...`. A matching rule turns off the `Accept: text/markdown` request; apps.shopify.com does not answer with Markdown anyway (current output has a title and `quality=0.95`).
3. Re-measured on 2026-12-06 with the current `dist/snitchmd` (SIT-028 state, commit 857c15f), no apps.shopify.com rule: all three check URLs rc 0, `quality=0.95`, `page_type=article`; pricemole 9224 chars, supermetrics 6930, 1-click-bundle-builder 8156. Output in order: `## Featured images gallery` (an `h2.tw-sr-only` inside `.gallery-component`); the tagline `##` heading; the lead paragraph; its truncated mobile copy `... more` (`div[data-truncate-app-details]`, the full copy is a sibling `p.tw-hidden.lg:tw-block`); highlights list; Languages, Works with; Categories with the primary category link and the collapsed accordion panels of feature tags (`[data-accordion-target="wrapper"]`, each a list of `/categories/...?feature_handles%5B%5D=...&surface_detail=...` links, 6-15 per page, up to ~150 on corpus pages); `## Pricing` with plans; reviews (date, text, store, country, usage time, developer reply); Resources, Developer, Launched; `## More apps like this` (`section#adp-similar-apps`); `## Want to add an app?` with a signup link (last child of `main`, link `https://admin.shopify.com/signup?...`). The split empty-heading defect listed in the corpus is already fixed by the SIT-028 converter.
4. Missing from the current output: the app name (`#adp-hero h1`), the hero facts (`#adp-hero dl`: pricing summary, rating with review count link, developer link), the `## Reviews (N)` heading with overall rating and per-level counts, and the `## Support` text. Cause, found by bisection on the saved HTML with a scratch harness that calls `trafilatura_markdown` from the current source (its output is byte-identical to the live output on all three pages): rs-trafilatura `extract.rs` `is_boilerplate` (around line 3220) tests each class token against `NAVIGATION_CLASS` (`src/patterns.rs:31`, `(?i)(^nav$|^nav[-_]|[-_]nav$|navbar|navigation|top[-_]?nav|main[-_]?menu|site[-_]?nav|\bmenu\b|...)`). The three columns holding those parts carry the Tailwind token `lg:tw-top-navOffset--desktop` / `md:tw-top-navOffset--desktop`; `top[-_]?nav` matches it, so the columns are dropped as navigation. The pattern's own doc comment says nav should match only at a token boundary ("`main-nav`, `site-nav`, `top-nav` (nav at end after separator)"). Replacing `navOffset` in the saved HTML brings all four parts back; extracting `#adp-hero` alone also works.
5. Review and developer-reply texts are cut to ~175-450 chars with ` ...` in the rendered DOM. The server HTML (one plain curl) has the full texts; the page script `application_next-*.js` truncates them in place on load (`[data-truncate-content-copy]`) and keeps the original only in a JS property of the "Show more" button (`truncateData.originalContent`). Nothing in the rendered DOM holds the full text, so no `remove`/`content` rule can restore it. Rules v1 support only `waitFor`, `content`, `remove`.
6. Per-review star ratings are empty `div[role=img][aria-label="5 out of 5 stars"]`; the extractor outputs nothing for them.
7. Offline candidate (cheerio applies the remove list below to the saved rendered HTML, `navOffset` replaced to emulate fix A, then the harness): pricemole 4942 chars, supermetrics 3748, 1-click-bundle-builder 3522. Output: `# <app name>` as the only H1, hero facts, tagline H2, lead paragraph once, highlights, Languages / Works with, Categories with the primary category link only, Pricing, `## Reviews (N)` with overall rating, per-level percentages, `All reviews` link, reviews with replies, Support, Resources, Developer, Launched. No gallery heading, truncated copy, feature-tag lists, similar apps, CTA. markdown-it (CommonMark) parse: no code blocks, no empty headings, no literal `#`/`**`/`[..](` in text tokens. Adding `content: "main"` gives byte-identical output. The same rule without fix A: 4310 / 3217 / 2987 chars, no app name, no rating.
8. Corpus `.local/motherlode/` (pre-SIT-027 Markdown snapshots, no HTML): 17 app pages and 1 reviews page (`/cod-order-verification/reviews?page=2`). App-page notes repeat the same families (gallery heading, duplicated lead paragraph, feature-tag link lists, similar apps, truncated reviews). The reviews page notes: empty H1 split, truncated developer replies, pagination links, `Feedback submitted`, Install text.
9. Tests that exist: `tests/rules.bats` (live, every rule; Reddit, X, Upwork tests); vendored converter unit tests (`cargo test -p quick_html2md@0.2.1`); Zig tests `just test` (2465) including fixture tests that read the shipped `rules.json`, match a URL, apply the removals and run the production extractor (`src/lightpanda.zig` tests `fetch: a site rule and the extractor turn a job card into valid Markdown`, `fetch: the shipped reddit rule and the extractor keep each comment with its author`, fixtures in `src/browser/tests/snitchmd/`).
10. Shopify live requests used in planning: 3 snitchmd fetches, 1 curl of the page, 1 curl of a CDN script.

## Part 2. The plan

### A. Engine: rs-trafilatura drops elements whose class token merely contains `top-nav` / `site-nav` (all HTML-path pages)

A1. Vendor rs-trafilatura at rev 2a4f56e into `3rdparty/lightpanda/src/rust/rs-trafilatura/` (its `Cargo.toml`, `src/`, license files, README; without `tests/`, `benches/`, `examples/` unless its `Cargo.toml` requires them), the same way quick_html2md was vendored in SIT-027. In `trafilatura/`: `cargo remove rs-trafilatura`, then `cargo add rs-trafilatura --path ../rs-trafilatura`. The crate sits inside the workspace directory, so it becomes a workspace member as a path dependency; `Cargo.lock` updates through cargo.
A2. In the vendored `src/patterns.rs` `NAVIGATION_CLASS`: `top[-_]?nav` → `top[-_]?nav(?:$|[-_])`, `site[-_]?nav` → `site[-_]?nav(?:$|[-_])` (the regex crate has no look-ahead). `topnav`, `top-nav`, `top_nav_bar`, `site-nav`, `siteNav` still match; `navbar`/`navigation` stay covered by their own alternatives; `lg:tw-top-navOffset--desktop` and `tw-top-navHeight--desktop` no longer match.
A3. Unit tests next to the existing `navigation_class_matches_nav_elements` test: the cases from A2, both directions. Run `cargo test -p rs-trafilatura` (unit tests in `src/`) and the converter tests.
A4. Written back with `just patch`; the build script applies the patch, so the vendored crate ships through it.

### B. Site rule: Shopify App Store listing chrome

`rules.json`, new rule `{ "host": "apps.shopify.com", "path": "/*", "remove": [...] }`, no `content` (fact 7: no effect on the listing; leaving it out keeps the rule from changing which subtree other App Store pages extract):
- `.gallery-component` (screenshots and video gallery with the sr-only heading);
- `[data-truncate-app-details]` (truncated mobile copy of the lead paragraph);
- `#adp-hero [aria-hidden="true"]` (mobile duplicate of the pricing summary);
- `#analytics-viewItem` (Install button);
- `[data-accordion-target="wrapper"] > div:not(:first-child)` (collapsed feature-tag panels; the category link stays);
- `#adp-reviews [aria-hidden="true"]` (star digits and zero counts of the rating bars);
- `#adp-similar-apps`;
- `main > div:last-child:has(a[href^="https://admin.shopify.com/signup"])` (signup CTA).
Kept as listing content: app name, hero facts, tagline, description, highlights, languages, integrations, primary category, pricing plans, reviews summary and reviews with replies, support text, resources, developer, launch date.

### C. Tests

- rs-trafilatura unit tests from A3.
- Zig fixture test in `src/lightpanda.zig` with `src/browser/tests/snitchmd/shopify_app.html` (reduced listing: hero column with `lg:tw-top-navOffset--desktop`, gallery, lead paragraph with its truncated copy, accordion, reviews summary column with `md:tw-top-navOffset--desktop`, one review, similar apps, CTA): reads the repo `rules.json`, matches `https://apps.shopify.com/pricemole`, applies the removals, runs the production extractor; asserts the output starts with `# <app name>`, contains the rating and developer, the lead paragraph exactly once, the review text, `## Reviews`; does not contain `Featured images gallery`, `... more`, `feature_handles`, `More apps like this`, `Want to add an app`, `Install`.
- `tests/rules.bats`: live test `shopify app listing returns only the listing as clean Markdown` on `https://apps.shopify.com/pricemole`: output starts with `# PriceMole`, contains `Rating`, `## Pricing`, `## Reviews`, `Launched`; none of the chrome strings above.

### D. Behaviour checks

- Build with `just dev`; use `dist/snitchmd` (rm + copy again if macOS kills it with rc 137); rules from a scratch `XDG_CONFIG_HOME` holding the edited `rules.json`.
- Class coverage before the final build, saved with the current binary and iterated offline (harness built from the edited source + cheerio emulation of the rule): one more corpus app page with a large feature-tag list (`/0rto-cod-form-upsells-otp`) and the corpus reviews page (`/cod-order-verification/reviews?page=2`). For the reviews page the check is only "no worse than without the rule" (diff of both outputs, no lost review text), since it is not in the target class.
- Final live check with the final binary: the three check URLs (two fetched directly, pricemole through the rules.bats test and then read from the snitchmd cache with the same rules file). Shopify requests in total: 5 (planning) + 2 + 3 = 10.
- Validity and completeness, per page, with a scratch markdown-it (CommonMark) script against the saved rendered HTML of the same fetch: exactly one H1 and it equals `#adp-hero h1` text; no `code_block`/`fence`; no empty heading; no link with empty text; no text token containing literal `#`/`**`/`](`; the lead paragraph text (`#app-details > p`) appears exactly once; every review text node (`[data-truncate-content-copy]` under `#adp-reviews`) and every plan name in `#adp-pricing` appears in the text rebuilt from the tokens; the chrome strings from C are absent.
- Engine regression (fix A changes every HTML-path page): A/B with the harness on saved HTML of the reference pages (Wikipedia Web_scraping, Stack Overflow 11227809, GitHub lightpanda-io/browser, paulgraham greatwork, MDN User-Agent, the Upwork check page; one live fetch each, other domains), baseline harness from the unmodified source vs the edited source; every diff reviewed; plus a search of each saved page for class tokens that match the old and not the new pattern, to explain any diff.
- Test commands: `cargo test -p rs-trafilatura`, `cargo test -p quick_html2md@0.2.1`, `just test`, `just test-rules`.

### E. Out of scope (reported, not changed)

- Full review and reply texts (fact 5): the page itself shows them cut until "Show more" is clicked; restoring them needs a script capability in rules or an engine change keyed to Shopify's JS, both larger than this task. Reported to the supervisor as an open product question.
- Per-review star ratings (fact 6).
- `/<app>/reviews` pages and other App Store page types: not in the target class; only checked for no regression.
- Prices shown in the visitor's local currency (location-dependent page content).

## Part 3. Assumptions (author's, not verified project facts)

1. Vendoring the whole rs-trafilatura crate (~23k lines of Rust in `src/`) into the Lightpanda patch is acceptable for a regex fix. Alternatives considered: (a) rule only, without the app name, rating and reviews summary in the output (fact 7 numbers); (b) rewriting class attributes in the wrapper before extraction (e.g. dropping Tailwind variant tokens with `:`), which is a heuristic in our code that hides the real defect; (c) a newer upstream rs-trafilatura, not checked, would change much more behaviour. The vendoring decision is also raised with the supervisor.
2. The app name, rating and developer in the hero are part of "the main content" of an app listing, so the rule-only result (no app name) does not meet the DoD.
3. The feature-tag lists are navigation into category search (collapsed by default, links with tracking queries, flagged as nav chrome in the corpus), not listing content; the primary category link stays.
4. The `/*` rule's removals are no-ops on non-listing App Store pages except the signup CTA removal, which is chrome there too.
5. The `[aria-hidden="true"]` removals inside `#adp-hero` and `#adp-reviews` only drop duplicates and decorative digits on the sampled pages; the same holds on other listings (to be confirmed on the 0rto page).
