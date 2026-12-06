# Plan review request: SIT-033

You are a read-only reviewer. Do not edit files. Project root: `/Users/syabro/code/labs/snitchmd`. Review the plan below for correctness, robustness for the page class, missing checks and over-reach. Answer with a verdict (`approve` / `revise`), then findings labelled P0 (blocks), P1 (must fix), P2 (should fix), each with the reason and a concrete change. Comment on the product questions if you have a view.

Task (from `docs/sites.md`):

> - [ ] SIT-033 Return clean valid Markdown for Freelancer project pages
> Freelancer project pages (`freelancer.com/projects/<category>/<slug>`) return only the job post as clean valid Markdown.
> DoD: `snitchmd <url>` on these pages returns only the main content as valid Markdown. Check on:
> - `https://www.freelancer.com/projects/project-management/Skilled-Trades-Candidate-Sourcing`
> - `https://www.freelancer.com/projects/shopify-development/Set-Shopify-Bundles`
> - `https://www.freelancer.com/projects/data-scraping/youtube-business-leads-scrape`

Constraints from the worker brief (`docs/.tasks-logs/claude-do-brief.md`): no overfit to sample strings, fix must hold for the URL class; fetch only with `dist/snitchmd`, under 10 freelancer.com requests per task; smallest complete change; rs-trafilatura is not vendored, its defects are worked around in project code or noted; Lightpanda does not match `:has(> …)` correctly.

## Part 1. Existing code facts (verified)

- `rules.json` rules match by host (exact, after dropping `www.`) and path (segment prefix, `*` = one segment): `3rdparty/lightpanda/src/site_rules.zig` `match`, `pathMatches`. A matching rule turns the `Accept: text/markdown` request off. `content` picks one subtree (falls back to the page if it matches nothing); `remove` drops elements first. Fields documented in `docs/design.md` "Site rules as data, not code".
- No freelancer rule exists. Freelancer pages already go through HTML extraction (title set, `page_type=article`).
- Pipeline: Lightpanda DOM -> `dump.zig` extractor input (class tokens with `:` dropped, section headers and whole-heading buttons retagged) -> rs-trafilatura picks main content -> patched quick_html2md (`src/rust/html2md`). `--html-output` saves the extractor input.
- Shipped-rule tests live in `3rdparty/lightpanda/src/lightpanda.zig` (for example `fetch: the shipped capterra rule keeps only the reviews`, `fetch: the shipped n8n rule keeps a workflow template without related templates`) with fixtures in `src/browser/tests/snitchmd/`; `fetch: shipped remove rules strip clutter without dropping article links` holds guard cases. Live structure tests in `tests/rules.bats`. `just patch` writes the Lightpanda tree changes back to `patches/lightpanda.patch`.

## Part 1b. Measurements (current `dist/snitchmd`, 5 live fetches, saved and analysed offline)

Current output on all five pages (3 check URLs + Excel-Import-PostgreSQL-Table + traffic-video-vehicle-annotation from the corpus), 1452-2438 chars:

```
# <title>
## <budget>
<status: Closed / In Progress / Cancelled>
Posted <relative time>
## <budget>            <- duplicate: the site renders the budget h2 in two heading columns
Paid on delivery       <- fixed-price only
<description, p.whitespace-pre-line, lines joined by hard breaks>
[Skill](/jobs/skill) [Skill](/jobs/...) ... (8 tag links on one line)
Project ID: <n>
### About the project
<n> proposals / Remote project / Active <time>
### Looking to make some money?          <- sign-up promo
### Benefits of bidding on Freelancer    <- promo
4 benefit lines                          <- promo
```

- Markdown validity now: markdown-it CommonMark parse finds no code block, HTML block, empty heading, `[#`/`](` line or literal markup not in the source. Description lines that start with `-` / `1.` come out as `\-` / `1\.` with `\` hard breaks: the site's description is plain text in `p.Project-description.whitespace-pre-line`, the converter escapes line-start markers so they render as written. `\[login to view URL\]` is the site's own placeholder text. Valid; the defects are the duplicate budget H2 and the promo.
- Not in the output now: the bid list (`app-project-view-logged-out-bid-list`, 15-20 proposals each with `@username`, text, price, rating, preceded by `<n> freelancers are bidding on average …`), and the right column `app-project-view-logged-out-side` (Post a project CTA, About the client `app-project-view-logged-out-client-info`, Client Verification icons, Other jobs from this client, Previous/Next job, Similar jobs).
- DOM of the main column `app-project-view-logged-out-main`: breadcrumbs; `div.ContentContainer` = job post: `.Project-heading` > (`.Project-heading-title` > h1, budget h2, status tag, posted) + (`div` > budget h2, `Paid on delivery`); `p.Project-description`; `fl-tag` skill links to `/jobs/…`; `p` `Project ID: n`; `app-project-view-logged-out-about`; `fl-grid` > (`fl-col` > `app-project-view-logged-out-signup-bid-form`) + (`fl-col` benefits). Second `div.ContentContainer` = bid-average line + bid list. The same component names on all five pages.

Offline candidates (cheerio applies the rule to the saved HTML, then the extractor harness, which reproduces live output byte for byte):

1. Removals only (second-column budget h2, promo `fl-grid`): clean on 4 pages, but Excel-Import flips to 19606 chars: with the promo gone rs-trafilatura takes the whole main column and keeps all 20 bids. The bid list competes with the post for the extractor's main-content choice.
2. Plus removal of the bid container: no flip (1258 chars), but without `content` the classifier guesses `service` / `documentation` / `forum` per page and quality is 0.5-0.75.
3. Candidate: `content: app-project-view-logged-out-main` plus the three removals: Markdown byte-identical to (2) on all five pages, `page_type=article`, quality 0.8-1.0. Sizes 2230 / 1402 / 1587 / 1258 / 1751 bytes. Output: H1, budget H2 once, status, posted, `Paid on delivery`, description, tag links, Project ID, `### About the project` with its three facts. No promo, no bids.
4. About the client cannot be reached by a rule: with `content` on the common ancestor `fl-container.Content` (main + right column) and the other right-column sections removed, rs-trafilatura still keeps only the main column; extracted alone the client block gives three lines without heading or rating.

## Part 2. Plan

A. `rules.json`, one new rule (no engine change):

```json
{
  "host": "freelancer.com",
  "path": "/projects/*/*/",
  "content": "app-project-view-logged-out-main",
  "remove": [
    ".Project-heading > div:not(.Project-heading-title) > h2",
    "fl-grid:has(app-project-view-logged-out-signup-bid-form)",
    ".ContentContainer:has(app-project-view-logged-out-bid-list)"
  ]
}
```

Anchors are Freelancer's Angular component names and its BEM-style component classes, not utility classes or text. No `:has(> …)`.

B. Tests:
- Fixture `3rdparty/lightpanda/src/browser/tests/snitchmd/freelancer_project.html`: real structure and class tokens, invented text: nav, breadcrumbs, both heading columns, a pre-line description with `-` lines and `<br>`, tag links, Project ID, About the project, the promo grid, a bid list long enough that the extractor picks the bids without the bid-container removal (as on Excel-Import), the right column, footer.
- Zig test `fetch: the shipped freelancer rule keeps only the project post` in `src/lightpanda.zig` with the full expected Markdown. Control: with the rule's removals replaced by a non-matching selector the test must fail; `rules.json` restored from a copy.
- A guard case in `fetch: shipped remove rules strip clutter …` is not planned: the selectors are scoped by component names that exist only on project pages.
- Live bats test `freelancer project page returns only the job post as clean Markdown` on one check URL; structure only: first line `# `, exactly one `## ` line, a `### About the project` line, a `Project ID: ` line, none of the promo lines as whole lines (`grep -cxF`), no line starting with `[@` (bid usernames render as `[@user](/u/user)`).
- `just patch`, `just test`, clean patch replay (`BUILD_DIR=<scratch>/replay scripts/build.sh prepare`).

C. Behaviour checks:
- Rebuild (`just dev`, re-copy `dist/snitchmd`) after the last source change; there is no engine source change, only the fixture and the Zig test.
- Live: Skilled-Trades and youtube-business-leads with `dist/snitchmd --no-cache --json --html-output` and repo rules (fetches 6-7), Set-Shopify-Bundles through the bats test with a scratch `SNITCHMD` wrapper that saves Markdown and HTML (fetch 8). Total freelancer requests 8.
- For each live output: the harness on the live HTML reproduces it; Markdown equals the offline candidate (or the differences are explained by changed live data such as `Active … ago` or proposal counts).
- Validity: markdown-it CommonMark parse: one H1, headings exactly H1 / budget H2 / `About the project`, no code block, HTML block, empty heading, `[#`/`](` line or literal markup absent from the source.
- Retention (`flcheck.ts`, HTML saved without the rule in step 1, roots chosen by component, not by the rule): every text node of `.Project-heading`, `p.Project-description`, `app-project-view-logged-out-about`, the skill tag links and the `Project ID` p must be in the output; tag link destinations kept. Absence: no bid text (bid cards by component), no promo line (texts of the sign-up form's `fl-grid`), budget H2 exactly once. Already measured offline on the five pages: 0 missing, 0 leaked. Negative controls: the removals-only Excel output reports 13 leaked bids; an output without one description line reports it missing.
- No engine change, so no engine A/B on GitHub / MDN / Wikipedia / Stack Overflow / paulgraham.

D. Not covered (to be written in `docs/sites.md`):
- About the client (right column): rs-trafilatura keeps only the main column and a rule picks one subtree.
- Country subdomains (`www.vn.freelancer.com`, …): rule host match is exact.
- Description lines starting with `-` / `1.` stay escaped text lines, not Markdown lists: the site sends plain text.

## Part 3. Assumptions (mine, not verified facts)

- The two budget h2 are a responsive pair (one hidden per breakpoint by variant classes that are no longer visible in the saved HTML). Their text is identical on all five pages.
- The bid list, the bid-average line and the sign-up promo are not part of "the job post"; About the project (proposals, remote, last active) and Project ID are.
- The component names are stable across Freelancer project pages because they are Angular component selectors of one page template; five pages with three statuses (Closed, In Progress, Cancelled) and both budget types share them.
- A logged-in view or a project with attachments may add blocks I have not seen; those would pass through untouched or be dropped by the extractor, not break the rule.

## Product questions for the supervisor

1. About the client (location, rating, member since, payment verified) is not in the output now and a rule cannot add it. Upwork's rule keeps its client block. Recommendation: leave it out in this task, note it as not covered.
2. Country subdomains are outside the rule. Recommendation: cover only `freelancer.com` as the task's URL pattern says; note the rest.
3. Escaped `\-` / `1\.` description lines: valid and faithful to the plain-text source. Recommendation: keep; turning them into lists would guess structure in the converter for every site.
