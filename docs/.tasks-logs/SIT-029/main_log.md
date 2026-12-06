# SIT-029 main log (supervisor)

TLDR; Shopify App Store listings now return the app name as one H1, the pricing, rating and developer summary, the description once, pricing plans, reviews, support and developer (3732 chars on the supermetrics check URL, was 6930 with the app name, rating summary and support missing). Done by a `rules.json` rule for `apps.shopify.com` plus two engine changes that touch every HTML-path page: class tokens containing `:` are left out of the extractor input, and headings and code blocks inside list items stay in the item. Accepted, commit 44e9860.

Status: done, accepted | last commit: 44e9860

## Task

> - [ ] SIT-029 Return clean valid Markdown for Shopify App Store listings
> Shopify App Store app pages (`apps.shopify.com/<app>`) return only the app listing as clean valid Markdown.
> DoD: `snitchmd <url>` on these pages returns only the main content as valid Markdown. Check on `pricemole`, `supermetrics`, `1-click-bundle-builder`.

## Log

- Created `docs/.tasks-logs/SIT-029/`.
- New worker launched for step 1 (plan and Pi plan review); launch confirmed by the harness.
- Worker returned the plan. Measured on the current build: 9224 / 6930 / 8156 chars on the three check URLs. Junk left: gallery heading, truncated copy of the description, feature-tag link lists, `More apps like this`, sign-up CTA. Missing: app name (H1), hero block, reviews summary, support section.
- Worker finding: the missing blocks are dropped by rs-trafilatura (rev 2a4f56e, `NAVIGATION_CLASS`), whose `top[-_]?nav` pattern matches the Tailwind class token `lg:tw-top-navOffset--desktop`, so the three columns count as navigation.
- Plan: (A) vendor rs-trafilatura into the tree and narrow the regex; (B) `rules.json` rule for `apps.shopify.com/*` with eight `remove` selectors; (C) regex tests, a fixture test, a live test; (D) CommonMark checks, retention against HTML saved without the rule, regression comparison, clean-source patch replay.
- Pi verdict: revise, 2 P1 and 1 P2, all applied by the worker.
- Supervisor decision: plan approved with part A replaced. Vendoring about 23k lines of a third-party crate into `patches/lightpanda.patch` for a two-token regex fix is a maintenance cost that only Max can accept, so it is not approved. Replacement: in the extractor-input serialization (`dump.zig`, extractor path only) drop class tokens with a variant prefix (containing `:`) before rs-trafilatura sees them. If that does not restore the content, the worker stops and reports. Cut review texts stay as the page shows them. Feature-tag lists removed. Reviews pages are outside the class.
- Test budget decision for the rest of the batch: workers run only their own live test with `bats -f`; the full `just test-rules` runs once at the end of the batch, because Reddit and other sites already had many fetches today.
- Decision sent to the worker with SendMessage; resume confirmed by the harness.
- Worker reported done, commit 44e9860. The replacement worked: with the class-token filter the hero, reviews summary and support come back on all three pages. Pi diff review: one P1, fixed. Ponytail: nothing to delete.
- Deviations recorded by the worker:
  - Beyond the approved plan: two converter fixes (a heading inside a list item no longer ends the item; a fenced code block in a list item stays in it), found on the `Data access` list of another Shopify listing. Accepted: both are needed for valid Markdown on the page class and have unit tests.
  - One plain `curl` fetch of `/pricemole` and one CDN asset fetch during planning, against Max's rule to use snitchmd in this project. The brief did not state that rule; it is added now.
  - 13 Shopify requests, over the per-task aim of 10.
  - The xhigh Pi calls were moved to the background by the harness and waited out.
- Worker finding kept for later: Lightpanda does not match `:has(> …)` selectors correctly. Not fixed, no task filed.
- Acceptance by supervisor. `dist/snitchmd` dated 13:34, commit at 13:36:56; the commit after the build holds docs and logs only per the worker log, so no rebuild.
  - `https://apps.shopify.com/supermetrics` with the repository `rules.json`: `title="Supermetrics - Aggregate data from your favorite marketing platforms" quality=1.00 chars=3732`. Output read in full: one H1 with the app name, pricing, rating, developer, description once, highlights, languages, works-with list, category link, four pricing plans, reviews summary and one review, support, developer, launch date. No gallery heading, tag lists, `More apps like this` or sign-up CTA.
  - `bats tests/rules.bats -f 'shopify app listing'`: 1 ok.
  - `just test`: 2467 of 2467 passed.
  - `cargo test -p quick_html2md@0.2.1`: 99 unit and 4 doc tests passed.
- Accepted.

## Open risks (kept for the retrospective)

- The class-token filter changes extractor input on every HTML-path page with Tailwind-style variant classes. The worker compared seven reference pages, identical output.
- The ratings list item for a non-zero level renders as text plus a hard break and a bare count link (`100% of ratings are 2 stars\` then `[1](/supermetrics/reviews?...)`). Valid Markdown, relative link.
- Review and developer-reply texts are cut by the page's own script; per-review stars are absent.
- The rule depends on Shopify ids and data attributes.
- The `/*` rule also matches reviews pages (`/<app>/reviews`); checked only for no regression on one page.
