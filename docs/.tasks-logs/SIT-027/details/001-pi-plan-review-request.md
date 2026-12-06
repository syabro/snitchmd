# Plan review request: SIT-027 (snitchmd)

You are a read-only reviewer. Project root: `/Users/syabro/code/labs/snitchmd`. Lightpanda sources with the snitchmd edits applied: `3rdparty/lightpanda` (source of truth for engine edits: `patches/lightpanda.patch`). Do not modify any file.

Review the plan below for correctness, gaps, regressions risk, overfitting to one page, and anything that is not needed for the task. Answer with a numbered list of remarks, each marked P0 (plan is wrong / will not meet DoD), P1 (serious gap or risk), P2 (improvement) or P3 (nit), with the reason and a concrete fix. End with a verdict line: `VERDICT: approve` or `VERDICT: revise`.

## Task (verbatim)

> - [ ] SIT-027 Return clean valid Markdown for Upwork job pages		#extraction
>   Upwork job pages (`upwork.com/freelance-jobs/apply/<slug>`) return only the job post as clean valid Markdown.
>
>   DoD: `snitchmd <url>` on these pages returns only the main content as valid Markdown. Check on:
>   - `https://www.upwork.com/freelance-jobs/apply/TikTok-LIVE-Data-Extraction-Automation-Developer-High-Volume-Data-Collection_~022121010459252528634`

Supervisor constraints: fix must hold for the page class, not one page; no per-page hacks; if the right fix is engine level, say so. Live fetches per domain stay under ~10 per task (anti-bot). Dependency files are changed only through package manager CLIs.

## Part 1. Existing code facts (verified)

1. Default mode sends `Accept: text/markdown,...` only when `acceptsMarkdown()` holds (`3rdparty/lightpanda/src/lightpanda.zig`): `dump_mode == .markdown`, no `--dump-selector`, no wait/script options, and `!opts.rule.any()`. So any matching `rules.json` rule (content, remove or waitFor) turns off the Markdown request and the page goes through HTML extraction.
2. Upwork answers the Markdown request with its own Markdown (stderr `title="" quality=null chars=21587` on the check URL). That text has: YAML frontmatter repeating the full description and the site logo; a `**Summary**` paragraph where Upwork flattened the description into one line (line breaks are lost on the server side, not recoverable); job facts, skills, activity, client; then "Explore similar jobs on Upwork", "How it works", "About Upwork", "Find the best freelance jobs", "Trusted by", sign-up/log-in links; then a fenced JSON-LD block with ~240 country names. CSS `remove`/`content` rules cannot touch this text.
3. HTML path (`--wait-selector body` forces it) on the check URL: quality 0.85, 6948 chars. Output problems:
   - `nuxt-route-announcer` title text glued before the H1: `... - Upwork# TikTok LIVE ...`.
   - Block boundaries lost: `**Summary**Job Type: ...` (inline `<strong>` then `<p>`), `Scrapy##### Activity on this job` (heading after a `<section>` whose content ended inline), `Member since Mar 26, 2026- **USA**...` (`<ul>` after `<div><small>`), `Posted 4 weeks agoWorldwide`, `**Less than 30 hrs/week**Hourly` (`<li><strong/><div/></li>`), skill badges glued `Web Scraping SoftwareWeb Scraping Plugin`.
   - Hidden tooltip text kept: `Proposals:This range includes relevant proposals...` (popper with inline `display: none`). `+ 7 more` button text kept.
   - The description `<p class="multiline-text">` has CSS `white-space: pre-wrap`; its text contains real `\n`. Output keeps them as single `\n` (soft breaks), so rendered Markdown collapses the whole description into one paragraph; lines starting with `- ` are escaped `\- ` (valid, literal dash).
   - Promo blocks from item 2 (similar jobs, How it works, About Upwork, ...) are kept; relative links (`/freelance-jobs/apply/...`, `/nx/signup/`) stay relative.
4. Extraction chain: `trafilatura.zig` serializes the content root (rule `content` element or document) with `dump.render`, passes HTML to rs-trafilatura (git rev 2a4f56e, `src/rust/trafilatura`), which converts its `content_html` to Markdown with `quick_html2md` 0.2.1 (latest on crates.io, MIT OR Apache-2.0, same author).
5. `quick_html2md` 0.2.1 root causes (`~/.cargo/registry/src/*/quick_html2md-0.2.1/src`):
   - `converter.rs`: `h1..h6`, `p`, `ul/ol`, `table`, `blockquote`, `pre`, `hr` write their prefix/content without making sure the output is at a line start; unknown elements (`div`, `section`, `header`, `li` children, ...) just recurse with no separator. Hence heading/list/paragraph glued to the previous inline text.
   - `blocks.rs` `convert_br` writes `"  \n"`, but `utils.rs` `normalize_output` trims trailing whitespace on every line, so every `<br>` hard break ends up a soft break.
6. Lightpanda's own converter (`--dump markdown_full`, `markdown.zig`) on the same card also collapses the pre-wrap description into one line and breaks list items (`- \n**Less than 30 hrs/week**`), so switching converters does not help.
7. `StyleManager.whiteSpace(el)` returns computed `white-space` with `.newlines = true` for `pre`, `pre-wrap`, `pre-line`, `break-spaces`.
8. Selectors: Lightpanda supports `:not()` and `:has()`.
9. Upwork job page DOM (check URL, saved rendered HTML): `main#main > .visitor-page-container > .job-details-content > div > .job-details-card` holds `.air3-card-sections.flex-1` (job post: `header` with H1 and posted/location, `section.air3-card-section` blocks for description `[data-test="Description"]`, job facts, skills, activity; `div.cfe-about-client-v2` client block; then one more `div.air3-card-section` that holds the "Explore similar jobs" `.job-tile` cards and `.mt-8x` blocks "How it works", "About Upwork", "Find the best freelance jobs", "Trusted by") and `.sidebar.air3-card-sections` (apply/sign-up box). Tooltips: `span.help-icon > ... span.air3-popper[style="display: none"]`. Skills: `.skills-list` badges; the extra 7 skills live in a hidden `.air3-popper` behind a `div.air3-popper-trigger` "+ 7 more" button.
10. Corpus `.local/motherlode/` has 39 Upwork job page snapshots (all from the server Markdown path) with the same promo/JSON-LD/frontmatter problems; they show the same page template across jobs.
11. Tests that exist: `tests/rules.bats` (live behaviour test per rule, temp `XDG_CONFIG_HOME` with repo `rules.json`), `tests/sites.bats` (smoke), Lightpanda zig tests (`just test <filter>`, e.g. `fetch: a site rule ...`, markdown tests), quick_html2md has its own unit tests in `src/lib.rs`.

## Part 2. The plan

Three parts. A alone removes the junk; B and C are engine-level and are what make the output valid, structured Markdown. B and C apply to every page on the HTML path, not only Upwork.

### A. Site rule (rules.json)

Add to `rules.json`:

```json
{
  "host": "upwork.com",
  "path": "/freelance-jobs/apply/",
  "content": ".job-details-card .air3-card-sections:not(.sidebar)",
  "remove": [
    ".air3-card-sections > .air3-card-section:has(.job-tile)",
    ".air3-popper:not(:has(.skills-list))",
    ".air3-popper-trigger"
  ]
}
```

- The rule turns off the Markdown request (fact 1), so frontmatter, the flattened Summary and the JSON-LD block are gone, and content comes from the job card.
- `content` keeps the job post: title, posted/location, description, job facts, skills, activity, client. Sidebar, route announcer, nav and footer are outside it.
- `remove`: the trailing promo section (identified by containing job tiles, not by build-hash attributes), tooltip poppers (but not the hidden popper that lists the remaining skills), and popper trigger buttons (`+ 7 more`, info icons).
- Exact selectors get confirmed on the saved HTML and on 2 more job URLs from the corpus before committing.

### B. quick_html2md block boundaries and hard breaks (engine)

Vendor quick_html2md 0.2.1 as `3rdparty/lightpanda/src/rust/quick_html2md/` (crate source + licenses) and point the workspace at it with `[patch.crates-io] quick_html2md = { path = "quick_html2md" }` in `src/rust/Cargo.toml`; `Cargo.lock` is updated by cargo. Edits in the vendored crate:

1. Before a heading, paragraph, list, table, blockquote, code block or hr: if output is non-empty and does not end with `\n`, write `\n\n` first (`converter.rs`, a small `ensure_block_start` helper).
2. Generic block containers (`div`, `section`, `header`, `footer`, `article`, `main`, `aside`, `nav`, `figure`, `dd`, `dt`, `address`, `details`, `summary`) end with a line break when their content ended inline (output does not end with `\n`), so sibling blocks and inline-only divs do not glue. Inside a list item (`convert_li_content` path) a nested block container separates with a space instead of a newline so the list item stays one line (`**Less than 30 hrs/week** Hourly`).
3. `convert_br` writes `\\\n` (CommonMark backslash hard break), which survives `normalize_output`'s trailing-space trim. Inside a list item or a table cell, `<br>` stays a space-like break.
4. Unit tests in the vendored crate for each case (inline then `<p>`, `<div>text</div><h5>`, `<div><small>x</small></div><ul>`, `<li><strong>a</strong><div>b</div></li>`, `<br>`), plus run the crate's existing tests.

### C. Preserved newlines to `<br>` before extraction (engine)

In `dump.zig`, behind a new `dump.Opts` flag set only by `trafilatura.render`: when writing a text node whose parent element's computed white-space keeps newlines (`StyleManager.whiteSpace(el).newlines`) and the parent is not inside `<pre>`/`<textarea>`, write each `\n` as `<br>`. With B.3 this turns pre-wrap text such as the Upwork description into Markdown lines with hard breaks. Zig test: a `<p style="white-space: pre-wrap">a\nb</p>` dumps with `<br>` for the trafilatura path and unchanged for `--dump html`.

### D. Tests and docs

- `tests/rules.bats`: one live test for the Upwork rule on the check URL: exit 0, no missing-content warning; contains the title as an H1 line, `Skills and Expertise`, `About the client`; does not contain `Explore similar jobs`, `About Upwork`, `How it works`, `Trusted by`, `This range includes`, `+ 7 more`, `@context`; no line matching a glued heading (`[^\n#]#{1,6} [A-Z]` mid-line).
- Lightpanda tests: the new dump test; `just test trafilatura` / markdown-related filters; quick_html2md `cargo test` in the vendored crate.
- `docs/sites.md`: close SIT-027 with an `**Implemented:**` block; `docs/design.md` gets one line that snitchmd ships a patched quick_html2md (block boundaries, hard breaks) if the supervisor accepts B.

### E. Behaviour checks (step 3)

- Build `dist/snitchmd` (`just patch`, `just dev`).
- Check URL plus 2 other job URLs from the corpus (class coverage), with a temp `XDG_CONFIG_HOME` holding the repo `rules.json`, `--no-cache`. Live Upwork fetches in step 3: about 4 (budget used so far in planning: 3).
- Validity judged with a CommonMark parser (markdown-it via `bunx` in the session scratch dir), not by eye: the H1 parses as a heading token with the job title; `Skills and Expertise`, `Activity on this job`, `About the client` parse as heading tokens; job facts and client facts parse as list items; the description paragraph contains hardbreak tokens and its requirement lines render on separate lines; no text token contains unparsed `#####`, `**` or `- **`; no frontmatter, no fenced JSON. Main-content check: all 8 skills present, description first and last sentence present, promo strings from D absent.
- Regression for B/C: compare old binary (`~/.local/bin/snitchmd`) vs new `dist/snitchmd` on 5 HTML-path pages (Wikipedia Web_scraping, Stack Overflow 11227809, GitHub lightpanda-io/browser, paulgraham greatwork, MDN User-Agent): diff reviewed for only boundary/linebreak changes; `just test-rules` (live rules suite).

## Part 3. Author assumptions (not verified yet)

1. rs-trafilatura keeps `<br>` elements in `content_html` that it hands to quick_html2md (to be checked in step 3; if it drops them, C needs a different carrier).
2. rs-trafilatura with a rule `content` root still keeps the whole job card (score 0.85 on the full page suggests it does), and does not drop the skills/activity/client sections as boilerplate.
3. The supervisor accepts a hand-written `[patch.crates-io]` entry in `src/rust/Cargo.toml` inside `patches/lightpanda.patch`. This conflicts with "dependency files are changed only through package manager CLIs": cargo has no CLI for `[patch]`. Alternative without it: none found that fixes the converter (rs-trafilatura calls quick_html2md internally; quick_html2md 0.2.1 is the latest release).
4. Upwork job pages share one template (corpus shows the same sections across 39 jobs), so class names `job-details-card`, `air3-card-sections`, `job-tile`, `air3-popper` are stable enough; build-hash attributes (`data-v-*`) are not used.
5. Keeping skills, activity and client blocks is right: they are part of the job post, not site chrome.
