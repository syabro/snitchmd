# SIT-031 main log (supervisor)

TLDR; Capterra review pages now start at the `Reviews of <product>` H1 and hold the two summary ratings, the review count and the reviews, without the hero, excerpt widget, controls, avatar initials, `Review Source` labels, login prompts and sidebar (14821 chars on the Apify check URL, was 19252). Done by one `rules.json` rule, no engine change. Accepted, commit ce0365b.

Status: done, accepted | last commit: ce0365b

## Task

> - [ ] SIT-031 Return clean valid Markdown for Capterra review pages
> Capterra review pages (`capterra.com/p/<id>/<product>/reviews/`) return only the product reviews as clean valid Markdown.
> DoD: `snitchmd <url>` on these pages returns only the main content as valid Markdown. Check on the three review URLs from the task.

## Log

- Created `docs/.tasks-logs/SIT-031/`.
- New worker launched for step 1 (plan and Pi plan review); launch confirmed by the harness.
- Worker returned the plan. Measured on the current build: 19252 / 33370 / 30230 chars on the three check URLs, Markdown already valid, 39 to 53 junk lines per page: hero with a trust note and an empty `Last updated`, a pros-and-cons excerpt widget with glued reviewer lines, sort and filter labels, avatar initials, `Review Source` after every review, a login prompt on gated reviews, a similar-products sidebar. Six Capterra fetches, no block.
- Plan: one `rules.json` rule for `capterra.com` `/p/*/*/reviews/` with eight `remove` selectors, no engine change; a fixture test in the engine tree, a live bats test; markdown-it validity check and retention counted from the DOM before removals. Offline result: 14871 / 29835 / 27056 bytes, nothing lost except the named chrome.
- Pi verdict: revise, 2 P1 and 1 P2, no P0, all applied by the worker.
- Deviation recorded by the worker: a shell loop overwrote two saved pages, so two fetches were repeated.
- Supervisor decision: plan approved as written. Excerpt widget removed. Hero removed, because rs-trafilatura keeps it only on one of three pages once the trust note is gone; the overall rating is lost and is named as not covered. Conditions: rule only, selectors anchored on `data-testid`, id or aria attributes where possible, Capterra fetches at 9.
- Decision sent to the worker with SendMessage; resume confirmed by the harness.
- Worker reported done, commit ce0365b. One rule with eight removals, no engine change; the patch adds only a fixture and tests. Pi diff review: approve, two P2 applied (a regression case for the review-card guard, live assertions that match whole lines). Ponytail: nothing to delete. Capterra requests by the worker: 9.
- Deviations recorded by the worker: the first diff-review call merged Pi's stderr into jq and was rerun with the brief's command.
- Acceptance by supervisor. `dist/snitchmd` dated 15:45, commit at 15:47; the change after the build touched only a Zig test and the bats assertions per the worker log, so no rebuild.
  - Apify check URL with the repository `rules.json`: `title="Apify Custom Web Scraping & RPA Solutions Reviews 2026. Verified Reviews, Pros & Cons" quality=1.00 chars=14821` (was 19252). Start and end of the output read: H1 `Reviews of …`, two ratings, review count, then reviews with reviewer, `###` title, date, rating and answers; gated reviews as role, rating, date and AI summary. No hero, excerpts, sort or filter labels, avatar initials, `Review Source`, login prompts or similar products.
  - `bats tests/rules.bats -f 'capterra'`: 1 ok.
  - `just test`: 2472 of 2472 passed.
- Accepted.

## Open risks (kept for the retrospective)

- The overall product rating from the hero is lost.
- `&amp;` shows in reviewer roles (`Director &amp; SysAdmin`); it comes from the site's double escaping.
- Inline dash lists inside review answers stay one paragraph; review text line breaks are joined.
- Several selectors rest on Tailwind utility classes (avatar, login prompt, sidebar), because those elements have no stable attribute.
- Only page 1 of three products was checked; `?page=N` is not.
- Capterra requests today: 11 in total with the two acceptance fetches.
