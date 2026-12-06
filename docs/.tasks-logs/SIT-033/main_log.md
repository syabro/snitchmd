# SIT-033 main log (supervisor)

TLDR; Freelancer project pages now return the title, budget once, status, description, skill links, project ID and project facts, without the duplicate budget heading, the sign-up promo and the bid list (1569 chars on the check URL, was 1778). The rule also stops the extractor from taking the bids as the main content on some pages. Done by one `rules.json` rule, no engine change. The client block is not in the output. Accepted, commit 0ca9b96.

Status: done, accepted | last commit: 0ca9b96

## Task

> - [ ] SIT-033 Return clean valid Markdown for Freelancer project pages
> Freelancer project pages (`freelancer.com/projects/<category>/<slug>`) return only the job post as clean valid Markdown.
> DoD: `snitchmd <url>` on these pages returns only the main content as valid Markdown. Check on the three project URLs from the task.

## Log

- Created `docs/.tasks-logs/SIT-033/`.
- New worker launched for step 1 (plan and Pi plan review); launch confirmed by the harness.
- Worker returned the plan. Measured on the current build: 2438 / 1592 / 1778 chars on the three check URLs, Markdown valid. Junk: the budget H2 twice and a sign-up promo block at the end. Five Freelancer fetches, no block.
- Worker finding: the output is fragile. The bid list competes with the post for the extractor's main content; a rule that removes only the promo makes one corpus page flip to 19606 chars with 20 bids.
- Plan: one `rules.json` rule for `freelancer.com` `/projects/*/*/` with `content` set to the main project component and three removals (duplicate budget heading, sign-up form, bid list), no engine change; a fixture with a long bid list, a Zig test with two controls, a live bats test; markdown-it validity check and retention by component name. Offline result on five pages: 1258 to 2230 bytes, nothing lost, no bids.
- Pi verdict: approve, no P0/P1, three P2, all applied. One of them showed that an unguarded `:has` removal deletes the whole post when a wrapper is added; guards were added.
- Supervisor decision: plan approved. About the client: one offline attempt to keep it with existing rule fields, shipped only if stable on all five saved pages, otherwise named as not covered. Country subdomains not covered. Escaped dash and number lines kept. The `Awarded to` card dropped with the bids. Conditions: rule only, Freelancer fetches at 8.
- Decision sent to the worker with SendMessage; resume confirmed by the harness.
- Worker reported done, commit 0ca9b96. One rule, no engine change; the patch adds only a fixture and tests. About the client: the offline attempt gave no client text on any of the five saved pages for any `content` selector or `pageType`, so it is left out. Pi diff review: approve, one P2 applied. Ponytail: nothing to delete. Freelancer requests by the worker: 8.
- Acceptance by supervisor. `dist/snitchmd` dated 16:45, commit at 16:50; the change after the build touched only the bats assertions per the worker log.
  - `youtube-business-leads-scrape` with the repository `rules.json`: `title="US YouTube Business Leads Scrape" quality=0.90 chars=1569` (was 1778). Output read in full: H1, budget H2 once, status, posted time, `Paid on delivery`, description with its bullet lines as hard breaks, eight skill links, project ID, `About the project`. No promo, no bids.
  - `bats tests/rules.bats -f 'freelancer'`: 1 ok.
  - `just test`: 2477 of 2477 passed.
- Accepted.

## Open risks (kept for the retrospective)

- About the client (location, rating, payment verified) is not in the output. Upwork pages keep their client block, Freelancer pages do not.
- Country subdomains such as `www.vn.freelancer.com` are not covered.
- The live bats test asserts two literal paragraphs of one job post; it breaks if the post is edited or deleted.
- The rule depends on Freelancer's Angular component names.
- Freelancer requests today: 10 in total with the two acceptance fetches.
