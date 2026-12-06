# Diff review request: SIT-031

Read-only code review of an implemented change. Project root: the current directory (snitchmd).

Task (from `docs/sites.md`):

> - [ ] SIT-031 Return clean valid Markdown for Capterra review pages
>   Capterra review pages (`capterra.com/p/<id>/<product>/reviews/`) return only the product reviews as clean valid Markdown.
>
>   DoD: `snitchmd <url>` on these pages returns only the main content as valid Markdown. Check on:
>   - `https://www.capterra.com/p/150854/Apify/reviews/`
>   - `https://www.capterra.com/p/202311/Coupler-io/reviews/`
>   - `https://www.capterra.com/p/166110/Iconosquare/reviews/`

Approved plan and decisions: `docs/.tasks-logs/SIT-031/details/001-pi-plan-review-request.md` (plan), `001-pi-plan-review-response.md` (your earlier review), `docs/.tasks-logs/SIT-031/subagent_log.md` (steps 1-3, remark handling, supervisor decisions: pros/cons section removed, hero removed with the overall rating, rule only and no engine change, prefer `data-testid` / id / aria anchors, keep the guard against matching review cards).

## Scope

Uncommitted changes on top of commit e6d86d0. Files:
- `rules.json` (new `capterra.com` rule)
- `tests/rules.bats` (new live test)
- `patches/lightpanda.patch` (adds the fixture and the Zig test; the source of truth for `3rdparty/lightpanda`)
- In the working tree `3rdparty/lightpanda` (written into the patch by `just patch`): new `src/browser/tests/snitchmd/capterra_reviews.html`, new test `fetch: the shipped capterra rule keeps only the reviews` at `src/lightpanda.zig:1420`.

Diffs: `docs/.tasks-logs/SIT-031/details/002-repo.diff` (rules.json, tests/rules.bats), `docs/.tasks-logs/SIT-031/details/002-patch.diff` (the patch file change). Read the two lightpanda files directly as well.

## Results already obtained

- `just test`: 2472 of 2472. With the rule's removals replaced by a no-op selector, the new Zig test fails (junk present).
- Clean replay of the patch: the two files are byte-identical to the working tree.
- Live (rebuilt binary): Apify 14821 chars, Iconosquare 26948, Coupler.io (through `bats tests/rules.bats -f 'capterra'`, ok) 29744; all byte-identical to the offline candidates of the plan; one H1, no markdown-it issues, no chrome strings, removal-independent retention 0 unexpected missing texts, title and AI-summary counts equal the DOM counts.

## Questions

Review for correctness, selector robustness on the page class (other products, `?page=N`, products with few reviews or no gated reviews), risk of removing real review content, test quality (does the fixture test prove what it claims; is the live test stable as reviews change), consistency with neighbouring rules and tests. Answer format: verdict (`approve` / `revise`), then numbered findings with severity P0 / P1 / P2 / P3, each with file/line evidence and a concrete fix.
