# Plan review request: SIT-031

You review an implementation plan before any code is written. Read-only. Project root: the current directory (snitchmd, a CLI that fetches a page with a patched Lightpanda browser and prints the main content as Markdown).

Task (from `docs/sites.md`):

> - [ ] SIT-031 Return clean valid Markdown for Capterra review pages
>   Capterra review pages (`capterra.com/p/<id>/<product>/reviews/`) return only the product reviews as clean valid Markdown.
>
>   DoD: `snitchmd <url>` on these pages returns only the main content as valid Markdown. Check on:
>   - `https://www.capterra.com/p/150854/Apify/reviews/`
>   - `https://www.capterra.com/p/202311/Coupler-io/reviews/`
>   - `https://www.capterra.com/p/166110/Iconosquare/reviews/`

Constraints from the batch brief: the fix must hold for the page class (the URL pattern), not for literal strings of the three sample pages; engine-level fixes are allowed when the defect is general; existing rules and their live tests must keep working; live fetches per domain stay under 10 per task (6 used in planning, Capterra sits behind anti-bot protection); fetch target sites only with snitchmd; smallest complete change; `patches/lightpanda.patch` is the source of truth for edits in `3rdparty/lightpanda` (`just patch`); changing a `fetch` default for all sites is not approved in this batch. Lightpanda does not match `:has(> …)` correctly; `:has(<descendant selector>)` works (SIT-029, SIT-030).

Answer format: verdict (`approve` / `revise`), then numbered remarks with severity P0 (plan cannot work / wrong result), P1 (must change), P2 (should consider). For each remark: what, why (with file/line evidence where possible), and the concrete change to the plan.

## Part 1. Existing code facts (verified)

1. Pipeline for HTML-path pages: Lightpanda renders the page, applies the first matching `rules.json` rule (`3rdparty/lightpanda/src/site_rules.zig` `match`/`pathMatches`: host without `www.`, path matched segment by segment with `*` as one segment, query ignored, prefix match), removes `remove` selectors from the DOM (`src/lightpanda.zig` `applySiteRule`), dumps HTML for the extractor (`src/browser/trafilatura.zig`, `dump.zig` with `newlines_as_br` and `drop_variant_classes`), `src/rust/trafilatura/src/lib.rs` runs rs-trafilatura (git rev 2a4f56e) and converts its `content_html` with the patched quick_html2md (`src/rust/html2md`). Rule fields: `host`, `path`, `waitFor`, `content`, `remove`, `stylesheets`, `pageType` (`docs/design.md` "Site rules as data, not code"). A matching rule turns off the `Accept: text/markdown` request; capterra.com answers HTML anyway.
2. rs-trafilatura removes `<time>` elements (`src/extractor/tags.rs` `TAGS_TO_CLEAN`, upstream go-trafilatura `tagsToClean`), so `Last updated <time>November 20th, 2026</time>` comes out as `Last updated`.
3. Measured on 2026-12-06 with the current `dist/snitchmd` (SIT-030 build), no Capterra rule: all three check URLs rc 0, no challenge, `quality=1.00`, `page_type=article`; chars Apify 19252, Coupler.io 33370, Iconosquare 30230. A scratch harness calling `trafilatura_markdown` from the current source on the saved `--html-output` HTML (class tokens with `:` removed, as `dump.zig` does) reproduces the live output byte for byte.
4. Current output, junk (all three pages): before the H1 the hero: product name, overall rating `4.9 (121)`, `[View alternatives](/p/…/alternatives/)`, `Provider data verified by our Software Research team, … [Learn more](https://www.capterra.com/our-story/)`, `Last updated` (date dropped, fact 2). After the H1 and the Ease of use / Customer Service ratings: `## Pros and Cons in Reviews` with 8 excerpt cards (avatar initials such as `MH` as their own paragraph, reviewer lines glued: `OwnerInternet, Self-employedUsed the software for: Less than 6 months.`, a quote, a date; pro or con is marked only by an `i.icon-plus` / `i.icon-minus` icon, so the Markdown cannot tell them apart; several excerpts repeat full reviews further down the same page, e.g. Coupler.io "I launched my solutions using coupler.io …"). In the list header: `Sort by:`, `Most Helpful`, `Rating`, `Company Size`, `Reviewer's Role`, `Length of Use`, `Frequency of Use` each as its own paragraph. In the review list: avatar initials before the reviewer name (`YL`, `DC`, `WM`; cards with a photo give nothing), `Review Source` after every review (its tooltip text "Originally submitted on G2. The reviewer was invited by the vendor. …" sits in a `[role=dialog]` popover and is dropped), on gated reviews `Log in to unlock the full review, detailed ratings, and pros & cons`. At the end `Similar Products` and `Featured`. Junk lines: Apify 39, Coupler.io 41, Iconosquare 53.
5. Current output, validity: markdown-it (CommonMark preset) finds no literal Markdown markup in text, no code blocks, no HTML tokens, no empty headings; one H1 per page. The current Markdown is valid; the defect is junk.
6. Current output, other properties (not junk): reviewer block `Name\` + `Role\` + `Used the software for: …` (hard breaks from `<br>`), then `### "Review title"`, date, rating number (`4.5`), question/answer paragraphs, the collapsed rest of the review (present in the DOM, kept), `Switched from` / `Alternatives considered` / `Reasons for choosing …` with product links, vendor `Response from …` with date and text. Gated reviews (no name in the DOM): role, optional use period, rating, date, `AI summary based on a full review`, the summary. Adjacent product links render glued: `[Stacksync](/p/10035719/Stacksync/)[Fivetran](/p/170147/Fivetran/)` (two `a.flex` items in an `inline-flex` container; the gap is CSS). Review text with source newlines (`<p>- Large Actor Store …\n- Per-run max charge …</p>`) is joined into one paragraph starting `\- Large …`. `&amp;` in roles comes from the site's double-escaped `&amp;amp;` (renders as `&`). `Joyce Tsang �.` comes from a lone surrogate (`\ud83d`) in the site's data.
7. Apify fetched once more with `--load-resources stylesheet`: Markdown byte-identical to the run without stylesheets. Either the site CSS keeps no line breaks in review text or it did not load; not distinguished.
8. Page structure (identical on all three pages; corpus snapshots of Stillio, Modash and SerpApi `?page=2` in `.local/motherlode/snapshots/` show the same blocks; page 2 has no pros/cons section). Most class tokens are Tailwind utilities; a few are hashed design-system tokens (`e1xzmg0z`, `ajdk2qt`, `hpgn492`) and are not used in the plan.
   - Hero `div.z-70.top-0.mb-8.bg-white`: name `span`, rating `span` (no `<p>`), `[data-testid="view-alternatives-button"]` (the `View alternatives` link), save button, `div.my-4` with the trust `p` (link to `/our-story/`) and `p` holding `<time>`.
   - Main column `div.flex.w-full.flex-col.gap-y-12`: (a) `div.flex.flex-col.gap-y-6` with `h1` and the two summary ratings; (b) pros/cons `div.flex.flex-col.gap-y-6` holding `div.flex.justify-between > h2 + button` and `div.flex.flex-col.gap-y-6` with `.grid.grid-cols-1.grid-rows-2` (excerpt cards), `.transition-max-height` (more cards) and a Show more button; (c) list header `div.mb-6.flex.flex-col.gap-y-6`: `h2` `Showing most helpful reviews`, `span` `Showing 1-25 of 673 available reviews`, sort row `div.flex.w-full.items-center.gap-x-2` containing `[data-testid="filters-sort-by"]`, filter row `div.flex.flex-wrap.gap-y-2.gap-x-2` containing `[data-testid^="filter-"]` dropdowns; (d) review list `div.flex.scroll-mt-[200px].flex-col.gap-y-6` with 25 `div[id^="review-"]` cards and `[data-testid="pagination-section"]`. Sidebar sibling `div > div.sticky.top-32.flex.flex-col.gap-y-6` (`Similar Products`, `Featured`).
   - Review card `div[id^="review-"]`: avatar `div.….h-12.w-12.shrink-0.overflow-hidden.rounded-full` (photo `img[data-testid=reviewer-profile-pic]` or initials text), `div.typo-10` with name `span`, `<br>`, role, `<br>`, use period; share button and `[role=dialog]` share popover; `h3` title; date; `[data-testid=rating]` stars and number, detailed ratings in a `[role=dialog]` popover; Q/A blocks; `Continue reading` button; collapsed block (inline `max-height:0`, text in DOM); `[role=group][aria-labelledby="review-source-label"]` (label `Review Source` + tooltip popover); vendor response. Gated card: avatar `img[data-testid=gated-reviewer-avatar]` in `.rounded-full`, role, rating, date, `AI summary based on a full review`, summary `p`, login prompt `div.relative.mt-4.pb-10.pt-4 > div.border-neutral-30.relative.z-10.flex.flex-wrap` (`p` "Log in to unlock …" + `button.….rounded-full` "Unlock full review") and an `aria-hidden` skeleton.
9. Offline bisect (cheerio removal on the saved HTML, class filter, harness): when the hero's `div.my-4` (trust text + last updated) is removed, rs-trafilatura drops the remaining hero (name + `4.9 (121)`) on Coupler.io and Iconosquare but keeps it on Apify. Removing only the trust `p` keeps the hero with a `Last updated` stub; removing only the `time` `p` keeps the trust text. Forcing each of the 7 page types (`PT` 1-7 in the harness, the `pageType` rule path) does not change this.
10. Tests that exist: `tests/rules.bats` (live tests per rule, `fetch_with_rules` uses the repo `rules.json`; the brief allows running only the new test with `bats tests/rules.bats -f '<name>'`), Zig tests `just test` including fixture tests that read the shipped `rules.json`, apply it to a fixture in `src/browser/tests/snitchmd/` and run the production extractor (`src/lightpanda.zig` tests `fetch: the shipped shopify rule …`, `fetch: the shipped datarade rule …`).

## Part 2. The plan

### A. Site rule (`rules.json`), no engine change

```json
{
  "host": "capterra.com",
  "path": "/p/*/*/reviews/",
  "remove": [
    "div.mb-8:has([data-testid=\"view-alternatives-button\"])",
    "div.gap-y-6:has(.grid-rows-2):not(:has([id^=\"review-\"]))",
    "div.items-center:has([data-testid=\"filters-sort-by\"])",
    "div.flex-wrap:has([data-testid^=\"filter-\"])",
    "[id^=\"review-\"] .rounded-full",
    "[id^=\"review-\"] .z-10",
    "[aria-labelledby=\"review-source-label\"]",
    "div.sticky.top-32"
  ]
}
```

- Hero: removed whole (name, overall rating, View alternatives, trust text, Last updated stub), so every page of the class starts at the H1 (fact 9: a partial removal gives a different result per page). See product question 2.
- Pros/cons excerpts: the section is removed; `:not(:has([id^="review-"]))` keeps the selector from ever matching a container that holds full reviews. See product question 1.
- Sort and filter rows removed; the list `h2` and `Showing 1-25 of N available reviews` stay.
- `[id^="review-"] .rounded-full`: avatars (initials text, photo, gated avatar) and the `Unlock full review` button. In cheerio it matches only those on all three pages (apify 40, coupler 31, icono 25 elements).
- `[id^="review-"] .z-10`: the gated login prompt (15 / 6 / 0 matches, only the prompt).
- `[aria-labelledby="review-source-label"]`: the `Review Source` label and its tooltip.
- `div.sticky.top-32`: the Similar Products sidebar.
- No `stylesheets` (fact 7), no `pageType` (fact 9), no `content`.

Offline result (cheerio + harness, same extractor as the binary): Apify 14871 bytes, Coupler.io 29835, Iconosquare 27056. Each starts `# Reviews of <product>`, then Ease of use / Customer Service ratings, `## Showing most helpful reviews`, `Showing 1-25 of N available reviews`, the 25 reviews, and ends with the last review. markdown-it: one H1, no issues. Junk lines 0 (list in fact 4). Retention: text nodes of the H1 block, list header and every review card in the HTML saved without a rule (minus the rule's removals, `[role=dialog]` popovers, buttons, `aria-hidden`): 124 / 194 / 203 checked, 0 missing; a control with the output cut at 8000 bytes reports 135 missing.

### B. Tests

1. Fixture `3rdparty/lightpanda/src/browser/tests/snitchmd/capterra_reviews.html`: the real structure trimmed to: hero, H1 block, pros/cons section with two excerpt cards (one `icon-plus`, one `icon-minus`), list header with sort and filter rows, a G2-sourced review card with a photo avatar, a review card with initials avatar, Switched from, Alternatives considered with two links and a vendor response, a gated AI-summary card with login prompt, pagination, the Similar Products sidebar. Class tokens copied from the page.
2. Zig test in `src/lightpanda.zig`: `fetch: the shipped capterra rule keeps only the reviews`, full expected Markdown (same pattern as the datarade test). This also proves the selectors on Lightpanda's selector engine (`:not(:has(...))`, `[id^=…]` inside `:has`). If Lightpanda does not support `:not(:has(...))`, fall back to removing the pieces of the pros/cons section (`.grid-rows-2`, `.transition-max-height`, the `h2` row through `div.justify-between:has(h2):has(button)` checked on the fixture) and record it.
3. A dependency check like SIT-030: with the rule taken out of the fixture test's rules, the test fails (junk present).
4. Live test in `tests/rules.bats`: `capterra review page returns only the reviews as clean Markdown` on the Coupler.io check URL: output starts with `# Reviews of Coupler.io`, contains `## Showing most helpful reviews`, `Showing 1-25 of`, at least 10 lines starting `### "`, `What do you like best about Coupler.io?`, `AI summary based on a full review`; contains none of `View alternatives`, `Provider data verified`, `Last updated`, `Pros and Cons in Reviews`, `Sort by:`, `Review Source`, `Log in to unlock`, `Unlock full review`, `Similar Products`, and no line of exactly two letters (avatar initials). Assertions use structure, not review text that changes when new reviews arrive.
5. `just patch` writes the fixture and the Zig test back to `patches/lightpanda.patch`; `just dev`, `just test`; clean replay of the patch (`BUILD_DIR=<scratch> scripts/build.sh prepare`), as in SIT-030.

### C. Behaviour checks (step 3)

- Live: Apify and Iconosquare with the rebuilt `dist/snitchmd` and the repo `rules.json` (scratch `XDG_CONFIG_HOME`), `--no-cache --json --html-output`; Coupler.io through the live bats test. Capterra fetches: 6 in planning + 3 = 9.
- Each live output compared with the offline candidate built from the HTML saved in planning (byte-identical expected unless the page changed; if it changed, the checks below run on the live output).
- Validity: markdown-it CommonMark parse: exactly one H1 and it is the page `h1`; one `h3` per titled review card; no code blocks, no HTML tokens, no empty headings, no literal markup in text (`#`, `**`, `[text](` in text tokens), no line starting with `[#` or `](`.
- Junk: none of the strings in B.4, no two-letter lines.
- Retention: `cretain.ts` (fact in Part 2 A) against the HTML saved without the rule: 0 missing texts; number of `### "` headings equals the number of non-gated cards; number of `AI summary based on a full review` equals the number of gated cards.

### D. Not covered (recorded in the `**Implemented:**` block)

- Glued adjacent links in `Alternatives considered` (valid Markdown; a separator would be a converter change for all sites).
- Review text line breaks (fact 7).
- Detailed per-review ratings (hover popover) and the review-source tooltip text.
- Reviewer block stands before the review's `###` title (DOM order).
- `&amp;` and U+FFFD come from the site's data.

## Part 3. Assumptions of the author (not verified)

1. The Tailwind utility tokens used (`mb-8`, `gap-y-6`, `grid-rows-2`, `items-center`, `flex-wrap`, `rounded-full`, `z-10`, `sticky`, `top-32`) and the `data-testid` / `aria-labelledby` / `id="review-…"` hooks are the same on every review page of the class, including `?page=N` pages and products with few reviews (only three pages were saved as HTML; the corpus has Markdown only).
2. Lightpanda supports `:not(:has(...))` and `[attr^=…]` inside `:has`; to be proved by the fixture test.
3. Removing the pros/cons section and the hero is what "only the product reviews" means (product questions below).
4. The rule's `Accept: text/markdown` switch-off changes nothing for Capterra, because it answers HTML today.

## Product questions (for the supervisor, not for you to decide; comment if you see a technical reason either way)

1. Pros and Cons in Reviews excerpts: removed (recommended: they quote reviews, often repeating full reviews on the same page, and the pro/con marker is an icon that does not survive) or kept as they are.
2. Hero: the product name and overall rating (`4.9 (121)`) go with the hero (recommended: the H1 names the product, `Showing 1-25 of 121` keeps the count; rs-trafilatura drops the hero on its own on two of three pages once the trust text is gone) or the hero kept with the trust text and a `Last updated` stub.
