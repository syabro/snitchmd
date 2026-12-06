# Ponytail request: SIT-031

Read-only. Compare the change with the requirements and find what nobody asked for: unrequested features, options, guards, rewrites, tests, comments. Critical protection stays. Answer: `VERDICT: nothing to delete` or a numbered list of deletions, each with file/line and the reason.

## Requirements (verbatim)

> - [ ] SIT-031 Return clean valid Markdown for Capterra review pages
>   Capterra review pages (`capterra.com/p/<id>/<product>/reviews/`) return only the product reviews as clean valid Markdown.
>
>   DoD: `snitchmd <url>` on these pages returns only the main content as valid Markdown. Check on:
>   - `https://www.capterra.com/p/150854/Apify/reviews/`
>   - `https://www.capterra.com/p/202311/Coupler-io/reviews/`
>   - `https://www.capterra.com/p/166110/Iconosquare/reviews/`

Batch brief (`docs/.tasks-logs/claude-do-brief.md`, step 3): add or extend the tests the project already has for this kind of change (`tests/rules.bats`, engine fixture tests). Supervisor decisions: rule only; remove the pros/cons excerpts and the hero; prefer `data-testid` / id / aria anchors; keep the guard that stops a removal from matching review cards. Diff review (`details/002-pi-diff-review-response.md`) asked for a guard regression case and whole-line live assertions; both were added.

## Change

Uncommitted on top of e6d86d0: `docs/.tasks-logs/SIT-031/details/003-repo.diff` (`rules.json`, `tests/rules.bats`), `docs/.tasks-logs/SIT-031/details/003-patch.diff` (`patches/lightpanda.patch`: new fixture `src/browser/tests/snitchmd/capterra_reviews.html`, new test `fetch: the shipped capterra rule keeps only the reviews`, a capterra case in `fetch: shipped remove rules strip clutter without dropping article links`). The lightpanda files can be read in `3rdparty/lightpanda`.
