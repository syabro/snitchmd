# Worker brief for the SIT-027..038 batch

You are the worker in a supervisor/worker run. The supervisor is another Claude session. The user (Max) must not be contacted. Never use AskUserQuestion. A product or business-logic question you cannot resolve goes to the supervisor in your report, with the reason; the task then gets parked.

Project root: `/Users/syabro/code/labs/snitchmd`. Read `AGENTS.md` there first, then the docs your task needs (`docs/sites.md` holds the tasks, `docs/design.md` describes behaviour, `rules.json`, `tests/`, `Justfile`).

## Requirement shape

Each task is a business requirement: `snitchmd <url>` on a class of pages returns only the main content as clean valid Markdown. The way to get there is yours to choose. Do not overfit: no solution keyed to literal strings of one page, no per-page hacks. A fix must hold for the page class (the URL pattern in the task), and the check URLs are samples of that class, not the whole target. If the right fix is general (engine level) rather than per-site, say so in the plan.

## Facts already established (verified in the supervisor session on 2026-12-06)

- In default mode snitchmd sends `Accept: text/markdown,...`. If the server answers with Markdown, snitchmd passes it through as is (see `docs/design.md`, `patches/lightpanda.patch`). Such output shows `title="" quality=null` on stderr. CSS-based `remove` / `content` rules do not touch that text.
- Sites that answered with their own Markdown: upwork.com, clay.com, apify.com, community.shopify.com, shopify.dev. documentation.g2.com showed `title="" quality=0.75`.
- Sites that went through HTML extraction: apps.shopify.com, datarade.ai, capterra.com, n8n.io, freelancer.com, reddit.com.
- `snitchmd --no-cache --wait-selector body <url>` forces the HTML path. Sizes seen, default vs HTML path: upwork 21586 vs 6947 chars, clay 5874 vs 2039, apify 36853 vs 31125, community.shopify 19400 vs 1132 (posts lost), g2 8045 vs 13281, shopify.dev 52651 vs 3531 (content lost).
- A snapshot corpus with per-file problem notes lives in `.local/motherlode/` (gitignored): `REPORT.md` (grouped by domain and problem type), `issues.json`, `snapshots/<file>.md`. Use it as extra samples of each page class. Notes there were written by a small model; treat them as hints.
- Rules are read from `$XDG_CONFIG_HOME/snitchmd/rules.json` (default `~/.config/snitchmd/`), downloaded from GitHub master. To test a local `rules.json`, point `XDG_CONFIG_HOME` at a temp dir inside the session scratch area. Do not write into `~/.config`.
- Installed binary: `/Users/syabro/.local/bin/snitchmd`. `just dev` builds `dist/snitchmd` from `3rdparty/lightpanda` (minutes). `patches/lightpanda.patch` is the source of truth for engine edits (`just patch`).

## Facts added after SIT-027 (commit 5560810)

- A matching `rules.json` rule turns the `Accept: text/markdown` request off for that page, so a rule alone moves a site from its own Markdown to HTML extraction.
- The HTML-to-Markdown converter is now the project's patched copy of quick_html2md in `3rdparty/lightpanda/src/rust/html2md` (blocks start on their own line, containers separate content, `<br>` is a hard break, pre-wrap newlines survive). The wrapper `src/rust/trafilatura/src/lib.rs` converts rs-trafilatura's `content_html` with it. Engine-level Markdown defects are fixed there, with unit tests, and the change must be written back with `just patch`.
- Use `dist/snitchmd` (built by `just dev`) for checks, not the installed binary. After `just dev`, macOS may kill the copied binary at start (rc 137); remove `dist/snitchmd` and copy it again.
- `docs/.tasks-logs/SIT-027/subagent_log.md` shows how the previous task was planned, checked (CommonMark parser via markdown-it, regression comparison on five reference pages) and closed. Reuse what fits.
- The harness moves a Pi call to the background after about 180 s even with the timeout set. If that happens, wait for it, do nothing else meanwhile, and log it.
- Dependency manifests: `cargo add` and other package-manager CLIs only. Hand edits of `Cargo.toml` are not allowed.

## Facts added after SIT-028 (commit 857c15f)

- The converter now also collapses source whitespace inside text, moves spaces outside link and emphasis markers, and drops links with no text. Measure each page with the current `dist/snitchmd` before planning; earlier symptom lists may be stale.
- `rules.json` `remove` selectors reach into shadow roots only by simple selectors; a selector scoped through a light-DOM ancestor does not match inside a shadow root.
- The scratch directory can be emptied by something outside the run. Keep saved pages and harnesses you still need until the task is closed in a per-task subfolder, and re-create them rather than skipping a check if they vanish.
- `tests/rules.bats` now has live tests for the Upwork and Reddit rules; they must keep passing.
- Before the final live check, make sure `dist/snitchmd` was rebuilt after the last source change.

## Decisions added during SIT-029

- Live test budget: do not run the full `just test-rules`. Run only your own new test with `bats tests/rules.bats -f '<name fragment>'`. The supervisor runs the full live suite once at the end of the batch.
- Do not vendor third-party crates wholesale to change a few lines (rs-trafilatura is about 23k lines). Defects of the extractor are worked around in the project's own code that prepares the extractor input (`dump.zig`, extractor path only) or in the wrapper, and noted as an upstream defect in the docs. The small converter copy in `src/rust/html2md` is the one existing exception.
- Known extractor defect: rs-trafilatura's `NAVIGATION_CLASS` pattern (`top[-_]?nav` and similar) matches utility class tokens and drops real content as navigation.

## Facts added after SIT-029 (commit 44e9860)

- The extractor input now leaves out class tokens containing `:` (`drop_variant_classes` in `dump.zig`), which works around the `NAVIGATION_CLASS` defect. `--dump html` is unchanged. `--html-output` saves the extractor input, so it does show these changes (corrected during SIT-032).
- The converter keeps a heading and a fenced code block inside their list item.
- Lightpanda does not match `:has(> …)` selectors correctly. Do not build a rule on that form without checking it on the real binary.
- `--html-output` saves the HTML after rule removals. To judge whether a rule removes real content, compare against HTML saved without the rule.
- `tests/rules.bats` now also has a live test for Shopify App Store listings.

## Facts added after SIT-030 (commit 12256a7)

- Two generic rule fields exist now (see `docs/design.md`). `stylesheets: true` loads the page's CSS for matching pages; without it `fetch` loads no external stylesheets, so CSS-driven behaviour such as `white-space: pre-line` line breaks is lost. `pageType` overrides the extractor's page type guess; rs-trafilatura's `product` profile can pick a column without the H1.
- Changing a `fetch` default for all sites (for example loading stylesheets everywhere) is Max's call and is not approved in this batch. Use per-rule fields.
- Known converter defect, not fixed: a link that wraps a heading gives invalid Markdown.
- Log entries are written with Edit. Shell heredocs into the log were a repeated deviation.

## Facts added after SIT-032 (commit 23c3387)

- The extractor input now writes a `<header>` inside a section as `<div>` and a `<button>` that is a heading's whole content as `<span>` (`content_tags` in `dump.zig`).
- More rs-trafilatura defects, not worked around (see `docs/design.md`): any element whose class contains `widget` is discarded; every other `<button>` is deleted with its text; a one-row table is flattened to text.
- If the task's URL pattern covers page layouts that differ (as n8n pair pages and single-app pages did), say so in the plan as a product question instead of silently narrowing the scope.
- For live regression A/B of an engine change use only GitHub, MDN, Wikipedia, Stack Overflow and paulgraham. Sites already handled in this batch (Upwork, Reddit, Shopify, Datarade, Capterra, n8n) are checked through their fixture tests, not refetched.

## Facts added after SIT-033..035 (commit 31a89ae)

- A `:has(...)` removal matches every ancestor that contains the target, so it can delete the whole post. Guard it with `:not(:has(<own-content selector>))` and test it with a wrapper case (see the Freelancer and Clay rules).
- For sites that answer with their own Markdown there are now two routes. Route 1: a rule with `content` / `remove` moves the page to HTML extraction (Clay). Route 2: the rule field `removeSections` cuts whole sections, named by their exact heading line, from the Markdown the server sent and keeps the Markdown request on (Apify). `exactPath: true` limits a rule to paths with exactly the pattern's segments. Both fields are in `docs/design.md`. Measure both routes and pick the one that keeps more of the page's own content.
- `removeSections` works on sections with headings only. Frontmatter, trailing JSON-LD fences or other heading-less junk in served Markdown are not covered by it.
- More HTML-path defects, not fixed: nested `<pre>` code comes out empty; rs-trafilatura drops headings whose `id` contains words like legal or login.
- Do not touch or commit `main_log.md`; it belongs to the supervisor.

## Facts added after SIT-036 (commit 930cb75)

- Two more generic rule fields for Markdown the server sent (see `docs/design.md`): `removeRanges` cuts one run of top-level blocks from a block starting with `from` up to a block starting with `to`; `unwrap` removes a pair of wrapper HTML blocks, keeps what is between them and can cut images there. Code blocks never match. With these and `removeSections`, heading-less junk in served Markdown can be cut too.
- Before proposing another new rule field, check whether the existing ones (`content`, `remove`, `waitFor`, `stylesheets`, `pageType`, `exactPath`, `removeSections`, `removeRanges`, `unwrap`) already do the job. Six fields were added in this batch; a seventh needs a clear reason in the plan.
- A rule that uses a field old binaries know (for example `removeSections`) together with new ones can damage output on those binaries. Check each new rule against binaries that know only part of its fields.

## Facts added after SIT-037 (commit 19dea95)

- Rule field `plainMarkdown: true`: for matching pages a `text/plain` answer to the Markdown request is treated as served Markdown. Without it such an answer is loaded as `<pre>` and comes out as one fenced code block (symptom: whole page inside a fence, `title=""`, a non-null quality). Check the response content type before deciding which path a page takes.
- Served Markdown now keeps the leading spaces of its first line; only blank lines around the text are removed.
- When a live bats run goes through a wrapper that saves output, the wrapper must return snitchmd's exit code, not `tee`'s.
- Write logs, docs, commit messages and the final report in English.

## Hard rules

- Fetch pages only with snitchmd (`dist/snitchmd`). No `curl`, `wget` or other fetchers against target sites, including their CDN assets.
- Network: anti-bot systems flag an IP after about 25 requests a day to one domain. Keep live fetches per domain low (aim under 10 per task). Save a page once (`--html-output FILE`, or the Markdown output) and iterate on the saved copy when possible.
- No background processes: no `nohup`, `&`, `setsid`, `run_in_background`. Every command runs in the foreground with a timeout. Long commands (builds, Pi reviews) get `timeout: 600000` in the Bash call.
- Stay inside the project root. Temp files go to `/private/tmp/claude-501/-Users-syabro-code-labs-snitchmd/7bf5df29-e388-456f-a026-76e0cf5f8a63/scratchpad/`. Never write into `$HOME`.
- Git: never chain `git` with `&&`. Stage only files you changed for this task, by path. Other sessions may edit `website/`; leave it alone. No push. Commit format `<TYPE>: <description>` (FEAT, FIX, REFACTOR, CHORE, DOCS, STYLE, PERF, TEST), body says what and why. No AI attribution lines.
- Dependency files are changed only through package manager CLIs.
- If a standard project command fails (tests, build), fix the cause and rerun. Do not route around it with a skip flag. After five failed attempts stop and report.
- Smallest complete change. No refactors, no helpers for hypothetical cases.
- Do not edit markdown files with scripts; use Edit. Do not grep markdown for meaning; read the file.

## Log

Directory: `docs/.tasks-logs/<TASK-ID>/` (the supervisor creates it).
- `subagent_log.md`: every step, decision and reason. Write a line only after the action happened and a tool confirmed it. No lines about future actions.
- `details/NNN-<agent>-<skill>-request.md` and `-response.md`: full reviewer requests and answers.
- In request files quote the task header line as `> - [ ] ID ...` so mdtask does not see a duplicate ID.
- Always record: any conflict between instructions, and any place where you or a reviewer went beyond the instruction.

## Steps

1. Plan. Take the task with `mdtask view <ID>`. Write the plan: files, changes, behaviour checks (which URLs, what is verified, how validity of Markdown is judged). Send the plan for review to Pi (command below, `--thinking xhigh`). The request has three labelled parts: existing code facts, the plan, your assumptions. Apply the remarks. Then STOP and return the plan plus the review outcome to the supervisor as your final message. Do not write code before the supervisor approves.
2. (Supervisor approves or returns the plan.)
3. Code and behaviour check. Implement, add or extend tests the project already has for this kind of change (`tests/rules.bats`, `tests/sites.bats`, engine tests), run the checks from the plan, run the project's test commands that cover your change.
4. Diff review by Pi (`--thinking xhigh`, read-only). State the exact scope (commit range or uncommitted changes) and the list of files. Fix every P0/P1. For the rest decide; if you decline, log the reason. Go on only with no open P0/P1.
5. Ponytail by Pi (`--thinking medium`): send the task text and DoD verbatim as the requirements plus the diff, ask what in the change nobody asked for. Delete what is not required, rerun tests.
6. Close. In `docs/sites.md`: mark the task `[x]`, add an `**Implemented:**` block inside the task body, update the description above `# Tasks` if the behaviour described there changed. Commit code, tests, docs and your log files together. Write a `TLDR` section at the top of `subagent_log.md` (before committing). Final message to the supervisor: TLDR, commit hash, how each check URL behaved (chars, what was verified), test commands run with results, open risks.

## Pi review command

```bash
set -o pipefail
SESSION_ID=$(uuidgen)
pi -p --mode json --session-id "$SESSION_ID" --model openai-codex/gpt-6.1-sol --thinking xhigh --tools read,grep,find,ls @<request.md> < /dev/null \
  | jq --unbuffered -rj 'select(.type=="message_update") | .assistantMessageEvent | select(.type=="text_delta") | .delta' \
  | tee <response.md>
```

Run it from the project root, in the foreground, with `timeout: 600000` on the Bash call. For ponytail use `--thinking medium`. If Pi fails to start or returns nothing, record the exact error in the log and report it; do not substitute another reviewer.
