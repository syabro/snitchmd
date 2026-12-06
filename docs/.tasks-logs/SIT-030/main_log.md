# SIT-030 main log (supervisor)

TLDR; Datarade data product pages now return the product name as one H1, provider, facts, data dictionary, description with its line breaks, coverage, pricing, sizes, delivery, use cases and FAQ (11848 chars on the google check URL, was 14778 with a sidebar, placeholder table, glued prices and invalid Markdown). Done by a `rules.json` rule plus two new generic rule fields in the engine: `stylesheets` and `pageType`. Accepted, commit 12256a7.

Status: done, accepted | last commit: 12256a7

## Task

> - [ ] SIT-030 Return clean valid Markdown for Datarade data product pages
> Datarade product pages (`datarade.ai/data-products/<slug>`) return only the data product as clean valid Markdown.
> DoD: `snitchmd <url>` on these pages returns only the main content as valid Markdown. Check on the three product URLs from the task.

## Log

- Created `docs/.tasks-logs/SIT-030/`.
- New worker launched for step 1 (plan and Pi plan review); launch confirmed by the harness.
- Worker stopped by the usage limit (HTTP 429, 5-hour limit) before the Pi plan review request was written. After the limit reset the same worker was resumed with SendMessage; resume confirmed by the harness.
- Worker returned the plan. Measured on the current build: 14778 / 12962 / 23240 chars on the three check URLs. Junk: action links, a placeholder preview table, an empty `Related Products` heading, a pricing CTA, the whole sidebar with a second pricing table and the provider card. Wrong content: struck list price glued to the real price, inactive company sizes listed. The description loses its line breaks. The sidebar provider card gives invalid Markdown (a heading inside a link).
- Worker findings: `fetch` does not load external stylesheets, so the site's `white-space: pre-line` never reaches the newline-to-`<br>` code; when the related-products section is removed, rs-trafilatura reclassifies the page as `product` and drops the hero with the H1.
- Plan: (A) `rules.json` rule for `datarade.ai` `/data-products/` with nine `remove` selectors; (B) new rule field `pageType` passed to the extractor; (C) description line breaks, three options: stylesheets on by default in `fetch` (B1), a per-rule field (B2), no change (B3); (D) fixture tests, engine tests, a live test; (E) CommonMark and GFM checks with markdown-it, retention against HTML saved without the rule.
- Pi verdict: revise, 2 P1 and 2 P2, no P0. Three applied, one P2 declined with a reason (the FAQ item about similar products has no safe selector).
- Deviations recorded by the worker: part of the log appended with a shell heredoc instead of Edit; the Pi call was moved to the background by the harness and waited out; the reviewer's remark moved the plan from a rule-only fix to an engine change (`pageType`).
- Supervisor decision: plan approved with option B2. B1 changes requests and timing of `fetch` on every site, which is Max's call, so it is not approved. `pageType` field approved. Struck list price dropped. FAQ item and country list kept. The converter defect (link wrapping a heading) is out of scope and stays named as not covered. Conditions: no Datarade-specific logic in engine code, installed binaries must tolerate the unknown rule fields, Datarade fetches at 8 or under.
- Decision sent to the worker with SendMessage; resume confirmed by the harness.
- Worker reported done, commit 12256a7. Two generic rule fields added: `stylesheets: true` (loads the page's CSS for matching pages, `--load-resources` on the command line wins) and `pageType` (overrides the extractor's page type guess). Pi diff review: approve, no findings. Ponytail: nothing to delete. Older binaries ignore the unknown fields (checked by the worker on a saved SIT-028 binary). Datarade requests by the worker: 8.
- Acceptance by supervisor. `dist/snitchmd` dated 15:04, commit at 15:13; no source change after the build per the worker log (reviews found nothing), so no rebuild.
  - Google check URL with the repository `rules.json`: `title="1Bn+ SERPs Monthly, Customizable Data Delivery" quality=1.00 chars=11848` (was 14778). Output read: one H1, provider link, hero facts, data dictionary table, description with its line breaks, country list, volume and pricing tables (only `$225`), two active company sizes, quality, delivery, use cases, categories, FAQ. No action links, placeholder table, sidebar, CTA, related headings.
  - `bats tests/rules.bats -f 'datarade'`: 1 ok.
  - `just test`: 2471 of 2471 passed.
  - `cargo test -p quick_html2md@0.2.1`: 99 unit and 4 doc tests passed.
- Accepted.

## Open risks (kept for the retrospective)

- Description list items come out as escaped `\-` lines with hard breaks, not as Markdown lists, because the source is plain pre-line text. Valid Markdown.
- The country list is one country per line with blank lines between, several hundred lines on some pages.
- The related product cards stay in the page and are dropped only because rs-trafilatura treats their id (`...related...`) as boilerplate. If the id changes, they leak as headings inside links.
- Binaries released before this change ignore `pageType` and `stylesheets`: they keep the H1 only while the related cards exist and give the description as one paragraph.
- The converter still turns a link that wraps a heading into invalid Markdown. Not fixed, no task filed.
- The FAQ item about similar products stays and names other products.
- Selectors depend on Datarade class names.
- Datarade requests today: 10 in total with the two acceptance fetches.
