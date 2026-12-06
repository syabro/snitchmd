# Ponytail request: SIT-033

You are a read-only reviewer. Do not edit files. Project root: `/Users/syabro/code/labs/snitchmd`. Compare the change with the requirements below and list what in it nobody asked for: unrequested features, options, guards, rewrites, tests, comments. Protection the requirements or the decisions call for stays. End with `VERDICT: nothing to delete` or `VERDICT: delete` followed by the exact items.

## Requirements (task text and DoD, verbatim)

> - [ ] SIT-033 Return clean valid Markdown for Freelancer project pages
> Freelancer project pages (`freelancer.com/projects/<category>/<slug>`) return only the job post as clean valid Markdown.
> DoD: `snitchmd <url>` on these pages returns only the main content as valid Markdown. Check on:
> - `https://www.freelancer.com/projects/project-management/Skilled-Trades-Candidate-Sourcing`
> - `https://www.freelancer.com/projects/shopify-development/Set-Shopify-Bundles`
> - `https://www.freelancer.com/projects/data-scraping/youtube-business-leads-scrape`

Worker brief step 3: "Implement, add or extend tests the project already has for this kind of change (`tests/rules.bats`, `tests/sites.bats`, engine tests), run the checks from the plan, run the project's test commands that cover your change."

## Supervisor decisions (binding)

- Rule only, no engine change. Keep the `:not(:has(.Project-description))` guards and the wrapper test case (a nested wrapper around the post must not be removed).
- About the client stays out. Country subdomains not covered. Escaped `\-` / `1\.` description lines kept. The `Awarded to` card goes with the bids.

## Applied review remarks

- Plan review P2: a control with only the bid-list removal disabled (the fixture's bid list is long enough to flip extraction without it); guards on both `:has` removals plus a wrapper case in `fetch: shipped remove rules strip clutter without dropping article links`.
- Diff review P2: the live bats test checks the first and last description paragraph.

## Change

Diffs: `docs/.tasks-logs/SIT-033/details/003-repo.diff` (`rules.json`, `tests/rules.bats`) and `docs/.tasks-logs/SIT-033/details/003-patch.diff` (`3rdparty/lightpanda/src/lightpanda.zig` tests and the new fixture `3rdparty/lightpanda/src/browser/tests/snitchmd/freelancer_project.html`). `patches/lightpanda.patch` only carries these two Lightpanda-tree changes.
