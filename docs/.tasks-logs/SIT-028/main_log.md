# SIT-028 main log (supervisor)

TLDR; Reddit post pages now return the title as one H1, the post text and each comment as author plus text, with no ad, vote bars, sort control or UI labels (2343 chars on the check URL, was 2884 with broken Markdown). Done by more `remove` selectors in the Reddit post rule plus a second converter fix (whitespace collapsing, spaces moved outside inline markers, empty links dropped), which again changes every HTML-path page. Accepted, commit 857c15f.

Status: done, accepted | last commit: 857c15f

## Task

> - [ ] SIT-028 Return clean valid Markdown for Reddit post pages
> Reddit post pages (`reddit.com/r/<sub>/comments/<id>/<slug>/`) return only the post and its comments as clean valid Markdown.
> DoD: `snitchmd <url>` on these pages returns only the main content as valid Markdown. Check on the r/DigitalMarketing post URL from the task.

## Log

- Created `docs/.tasks-logs/SIT-028/`.
- New worker launched for step 1 (plan and Pi plan review); launch confirmed by the harness.
- Worker returned the plan. Measured on the current build: the check URL gives 2884 chars with a split heading, multi-line and empty links, a promoted video ad, comment UI labels and broken emphasis. Causes found: the vendored converter does not collapse whitespace inside text nodes and leaves spaces inside link and emphasis markers; rs-trafilatura deletes `<time>` so comment permalinks become empty links; no rule removes Reddit page controls.
- Plan: (A) engine fix in the vendored converter: whitespace runs collapse to one space, whitespace moves outside inline markers, links with empty text are dropped; (B) more `remove` selectors in the existing `/r/*/comments/` rule; (C) converter tests, an offline Reddit fixture test, a live `tests/rules.bats` test; (D) CommonMark parser checks and a regression comparison.
- Pi verdict: revise, 3 P1 and 1 P2, no P0, all applied by the worker.
- Supervisor decision: plan approved as written. Empty links dropped: confirmed. `final_url` with the JS-challenge query, flat comment order, lost timestamps and lazily loaded comments: out of scope, since the task text asks only about the Markdown. `Comments Section` heading removed. Conditions: regression comparison on the reference pages and Upwork, the SIT-027 Upwork test must still pass, whitespace collapsing must not touch `pre`/`code` or the pre-wrap hard breaks, each comment keeps its author.
- Decision sent to the worker with SendMessage; resume confirmed by the harness.
- Worker reported done, commit 857c15f. Pi diff review found one P0 (a `1. ` or `+ ` before an inline element became a list marker after the whitespace change), fixed. Ponytail: nothing to delete.
- Deviations recorded by the worker: log entries for steps 2 and 3 appended with a shell heredoc instead of Edit; both xhigh Pi calls were moved to the background by the harness and waited out; the scratch directory was emptied by something outside the run at about 12:40, so the P0 fix was not re-checked live or against the reference pages by the worker.
- Acceptance by supervisor. `dist/snitchmd` was dated 12:38, before the commit at 12:50, so it was rebuilt with `just dev` first.
  - Check URL with the repository `rules.json`: `title="Breaking Down Tool for TikTok" quality=0.75 chars=2343`. Output read in full: one-line H1, flair link, six post paragraphs, AutoModerator comment with correct emphasis, OP comment. No ad, vote counts, sort control, `Comments Section`, empty links or code blocks.
  - `just test-rules`: 12 ok, 4 skipped (RUN_PROTECTED). Reddit feed, the SIT-025 post, the new post test and the Upwork test pass.
  - `just test`: 2465 of 2465 passed.
  - `cargo test -p quick_html2md@0.2.1`: 97 unit and 4 doc tests passed.
- Accepted. The worker's risk about the unchecked P0 fix is closed for the live rule pages by the rebuilt run above; the page-by-page comparison on the five reference pages was not repeated.

## Open risks (kept for the retrospective)

- The converter change alters every HTML-path page: empty links (heading anchors, avatars, permalinks) are gone, soft-wrapped source lines are joined.
- Reddit selectors were verified on four text posts; video, gallery and link posts were not checked.
- Comment permalinks and timestamps are absent from the output.
- `final_url` in `--json` still carries the JS-challenge query.
