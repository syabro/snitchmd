# SIT-033 main log (supervisor)

TLDR;

Status: step 3 (code, worker running after plan approval) | last commit: 3b61e7e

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
