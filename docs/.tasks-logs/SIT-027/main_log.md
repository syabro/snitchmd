# SIT-027 main log (supervisor)

TLDR; Upwork job pages now return only the job post as valid Markdown (5289 chars on the check URL instead of 21586). Done by a `rules.json` rule plus an engine fix of the HTML-to-Markdown converter, which changes output on every HTML-path page. Accepted, commit 5560810.

Status: done, accepted | last commit: 5560810

## Task

> - [ ] SIT-027 Return clean valid Markdown for Upwork job pages
> Upwork job pages (`upwork.com/freelance-jobs/apply/<slug>`) return only the job post as clean valid Markdown.
> DoD: `snitchmd <url>` on these pages returns only the main content as valid Markdown. Check on the TikTok LIVE job URL from the task.

## Log

- Batch run of SIT-027..038 requested by Max, autonomous mode, worker is an Opus subagent at medium effort.
- Wrote the shared worker brief `docs/.tasks-logs/claude-do-brief.md`.
- Created `docs/.tasks-logs/SIT-027/`.
- Worker launched for step 1 (plan and Pi plan review); launch confirmed by the harness.
- Worker returned the plan. Pi verdict: revise, 1 P0 and 5 P1, all applied by the worker. Plan: (A) `rules.json` rule for `upwork.com/freelance-jobs/apply/` with `content: main` and removals, which also moves the page off Upwork's own Markdown onto HTML extraction; (B) patched `quick_html2md` so block elements, containers and `<br>` produce valid Markdown; (C) `pre-wrap` newlines kept as hard breaks; (D) offline fixture, live rule test, docs.
- Worker finding: the glued headings and lists come from `quick_html2md` 0.2.1, so the fix is engine level and changes output on every HTML-path site.
- Conflict of instructions recorded. Part B needs a `[patch.crates-io]` entry, cargo has no CLI for it, and Max's rule bans hand edits of dependency files without his explicit permission. Max asked not to be contacted.
- Supervisor decision: plan approved. Parts B and C stay in SIT-027 because the DoD asks for valid Markdown. The hand-written `[patch.crates-io]` is not approved, and public forks are not approved. Approved route: vendored converter added to the project's own wrapper crate with `cargo add --path`, wrapper converts rs-trafilatura's extracted HTML itself, if rs-trafilatura exposes that HTML. If that route is impossible and the output is not valid without B, the worker stops and the task gets parked.
- Decision sent to the worker with SendMessage; resume confirmed by the harness.
- Worker reported done, commit 5560810. The approved route worked: rs-trafilatura exposes `content_html`, the converter copy lives in `src/rust/html2md`, added with `cargo add quick_html2md --path ../html2md`. Pi diff review: no P0/P1, two P2 fixed. Ponytail: nothing to delete.
- Deviation recorded: the harness moved the worker's Pi calls to the background after about 180 s despite the 600000 timeout; the worker waited for them. `just dev` left a binary that macOS killed at start (rc 137) until the worker removed and re-copied `dist/snitchmd`.
- Acceptance by supervisor:
  - `dist/snitchmd --no-cache` on the check URL with the repository `rules.json` (`XDG_CONFIG_HOME` in scratch): `title="TikTok LIVE Data Extraction & Automation Developer" quality=1.00 chars=5289`. Output read: H1 title, description with line breaks, job facts as a list, skills, activity, client. No frontmatter, JSON-LD, promo or sign-up blocks.
  - `just test-rules`: 11 ok, 4 skipped (RUN_PROTECTED), including the new Upwork test.
  - `just test`: 2464 of 2464 passed.
  - `cargo test -p quick_html2md@0.2.1`: 91 unit and 4 doc tests passed.
- Accepted.

## Open risks (from the worker, kept for the retrospective)

- The converter fix changes output for every page extracted from HTML; five reference pages were compared, not the whole site list.
- Inline spans separated only by CSS still glue on Upwork (`Proposals:20 to 50`, `Orlando11:13 PM`). The Markdown stays valid.
- `--html-output` now saves `<br>` where pre-wrap text had newlines.
- The rule depends on Upwork class names.
- The rule takes effect for installed binaries only after `rules.json` reaches GitHub master, and the converter fix only after a release build.
