# SIT-027 worker log

## TLDR

- Upwork job pages now go through HTML extraction via a new `rules.json` rule (`main` plus five removals). Output: the job post only (title, description, facts, skills, activity, client), no frontmatter, JSON-LD or promo.
- The engine fix that makes the Markdown valid: quick_html2md 0.2.1 vendored into `src/rust/html2md` and added with `cargo add --path`. The wrapper converts rs-trafilatura's `content_html` with it. Blocks no longer glue to inline text, and `<br>` is a hard break. The dump writes pre-wrap newlines as `<br>` for the extractor. This applies to all HTML-path pages.
- Checks: markdown-it parses the check URL and two more jobs into H1 + three H5, lists and hard breaks. `just test` 2464/2464, converter tests 91 + 4, `just test-rules` 11 pass / 4 skipped. On 5 regression pages only boundary and line-break changes. Pi diff review: no P0/P1, two P2 fixed. Ponytail: nothing to delete.
- Upwork fetches: 7.

## Step 1. Plan

- Read the worker brief, `AGENTS.md`, `docs/sites.md`, `docs/design.md`, `rules.json`, `tests/rules.bats`, `Justfile`. Took the task with `mdtask view SIT-027` (docs/sites.md:229).
- Corpus: `.local/motherlode/issues.json` has 39 Upwork job pages, all from the server Markdown path; notes list frontmatter duplicate, flattened Summary, promo blocks, JSON-LD block.
- Live fetch 1 (default mode, check URL): `title="" quality=null chars=21587`, Upwork's own Markdown with frontmatter, flattened Summary, promo blocks, JSON-LD.
- Live fetch 2 (`--wait-selector body --html-output`, check URL): `quality=0.85 chars=6948`; saved rendered HTML (1.1 MB) to the session scratch dir. Output has glued blocks (`Scrapy##### Activity`, `2026- **USA**`, `**Summary**Job Type`), tooltip text, promo blocks.
- `file://` loading of the saved HTML does not work (380 chars of output); DOM analysed with a Python HTML parser instead.
- Live fetch 3 (`--dump markdown_full --dump-selector '.job-details-card .air3-card-sections'`): Lightpanda's converter also collapses the pre-wrap description and breaks list items, so it is no alternative.
- Read `acceptsMarkdown()` in `3rdparty/lightpanda/src/lightpanda.zig`: any matching rule turns off the Markdown request. Decision: a rule is the way to leave the server Markdown path.
- Traced the glue to quick_html2md 0.2.1 (`converter.rs`, `blocks.rs`, `utils.rs normalize_output`), called by rs-trafilatura. `cargo info` confirms 0.2.1 is the latest release. Decision: the fix for valid structure is engine level (patched quick_html2md), and it applies to every HTML-path page.
- Found `StyleManager.whiteSpace(el).newlines` for pre-wrap text; plan uses it to carry description line breaks.
- Conflict recorded: the brief says dependency files change only through package manager CLIs; vendoring quick_html2md needs a hand-written `[patch.crates-io]` entry in `src/rust/Cargo.toml` (no cargo CLI for it). Raised to the supervisor as an open question.
- Wrote the plan review request: `details/001-pi-plan-review-request.md`.
- Ran Pi (`openai-codex/gpt-6.1-sol`, `--thinking xhigh`, read-only tools) in the foreground with a 600 s timeout. Deviation beyond the instruction: the Claude Code harness moved the call to the background after 180 s on its own; I waited for its completion notice and started nothing else meanwhile. Response: `details/001-pi-plan-review-response.md`, verdict `revise`, 1 P0, 5 P1, 2 P2.
- P0 (cropped content loses H1): confirmed in rs-trafilatura `extract.rs` (`if tag == "header" && !inside_article_or_main { continue; }`, root tag decides `inside_article_or_main`). Applied: rule `content` changed from `.job-details-card .air3-card-sections:not(.sidebar)` to `main`; the parts of `main` that are not the job post go to `remove` (route announcer, sidebar). Checked on the saved HTML: `main` holds only the announcer, the job card, and the sidebar (sign-up box).
- P1 (block separators insufficient): accepted. Block containers get a boundary before and after; outside lists a blank line, inside list items a hard break with list indentation. `<strong>a</strong><div>b</div>` and `<div>a</div><p>b</p>` become parser-checked tests.
- P1 (hard break context): accepted. Trailing `<br>` at block end emits nothing; `<br>` inside list items emits a hard break with list indentation instead of a space.
- P1 (promo removal depends on job tiles): accepted. Promo is now removed as any `div.air3-card-section` child of the job card sections that is not the client block (`:not([class*="about-client"])`); job post blocks are `header`/`section`. The offline fixture has marketing blocks without tiles.
- P1 (dependency-edit conflict): accepted as an open question to the supervisor, not as an assumption. Options recorded in the plan.
- P1 (persist full-pipeline tests): accepted. Offline Lightpanda fixture with a reduced Upwork job card through rule + rs-trafilatura + quick_html2md; live check on 3 jobs that differ in type (hourly / fixed price) and client history.
- P2 (reproducible baseline): accepted. Baseline is `dist/snitchmd` built from the current `patches/lightpanda.patch` before the edits, same rules dir, same flags for both binaries.
- P2 (blanket bans on Markdown-looking text): accepted. Negative checks only for known unwanted content; structure checked through positive AST assertions.
- Returned the plan to the supervisor.

## Step 2. Supervisor decision

- Approved: parts B and C stay in SIT-027; regression on the 5 HTML-path pages with diff sizes.
- Not approved: a hand-written `[patch.crates-io]` (option a) and public forks (option b). The ban on hand-editing dependency files stands. Route given: vendor the patched converter, add it to the wrapper crate with `cargo add --path`, convert rs-trafilatura's extracted HTML in the wrapper; first check that rs-trafilatura exposes the HTML.

## Step 3. Code and behaviour check

- Checked: rs-trafilatura `ExtractResult` has `pub content_html: Option<String>` (`result.rs`), exported from the crate root; `content_markdown` is only filled from it with quick_html2md (`extract.rs`). The route works.
- `patches/lightpanda.patch` matched the 3rdparty/lightpanda tree (`cmp` of a fresh diff: same). Built the baseline with `just dev` (rc 0) and copied it to the scratch dir as `snitchmd-baseline`.
- Baseline outputs of the 5 regression pages saved (Wikipedia Web_scraping 46599 chars, Stack Overflow 11227809 100229, GitHub lightpanda-io/browser 20208, paulgraham greatwork 133088, MDN User-Agent 10220).
- Vendored quick_html2md 0.2.1 from the cargo registry into `3rdparty/lightpanda/src/rust/html2md/` (src, licenses, README; `Cargo.toml` is the crate's original `Cargo.toml.orig`, byte-identical, no rename needed). Added it with `cargo add quick_html2md --path ../html2md` in `src/rust/trafilatura`; cargo wrote `Cargo.toml` and `Cargo.lock`. No hand edit of a dependency file. Cargo made the path crate a workspace member on its own (path dependency inside the workspace dir).
- `src/rust/trafilatura/src/lib.rs`: dropped `output_markdown: true`; converts `result.content_html` with the vendored crate using the same options rs-trafilatura used (links, images, tables, escaping).
- Converter edits in the vendored crate: block start/end breaks by context (blank line between blocks; hard break with indent inside list items; a space before a block inside links, emphasis, headings and table cells, nothing after it); generic block containers (div, section, header, ...) separate their content; `<br>` is a backslash hard break, two in a row end the paragraph, a trailing one is dropped; line start detection sees past list indentation; leading whitespace of text at a line start is dropped.
- `dump.zig`: new `newlines_as_br` option; text whose element's computed white-space keeps newlines (not under pre/textarea) writes `\n` as `<br>`. `trafilatura.zig` sets it for the extractor input.
- Added the rule to `rules.json`: host upwork.com, path `/freelance-jobs/apply/`, content `main`, five removals.
- Offline iteration: built a scratch harness that calls `trafilatura_markdown` on saved HTML, and a cheerio script that applies the rule to the saved page. Verified offline that rs-trafilatura keeps `<br>` in content_html (plan assumption 1) and that `content: main` keeps the H1 (P0 from the review).
- First live run of the new binary died at start with rc 137: macOS killed the binary because `just dev` copies over an existing file that had run before (code signature cache). Fixed by `rm dist/snitchmd` and a fresh copy; no request was sent in that run. Every later build was followed by the same rm and copy.
- Live check URL (Upwork fetch 4): rc 0, quality 1.00, 5289 chars. markdown-it: H1 title, three H5 (Skills and Expertise, Activity on this job, About the client), 14 list items, 66 hardbreaks, no frontmatter, no code block; all promo/tooltip/JSON-LD strings absent; all 8 skills present.
- Two more jobs from the corpus (fetches 5 and 6): hourly job with client history (3636 chars, quality 1.00) and a fixed-price $20 job (1571 chars, quality 0.90). Both: H1 plus the same three H5, list items parsed, promo strings absent.
- Regression run 1: GitHub crashed (rc 134, debug assertion `assertOwns` in `StyleManager.whiteSpace` called from `keepsNewlines`): a text node inside template content belongs to another document. Fixed by skipping elements whose owner frame is not the dump frame; covered by the template case in the new dump test.
- Regression run 2 showed lines ending with a backslash and then a blank line on Stack Overflow (8) and GitHub (2): source text after `<br>` starts with a newline. Fixed by dropping leading whitespace of text at a line start; offline recheck: 0 such lines on the 4 pages, Upwork outputs unchanged.
- Tests added: 5 converter tests (vendored crate), `dump: newlines_as_br ...` (Zig), `fetch: a site rule and the extractor turn a job card into valid Markdown` (Zig, fixture `src/browser/tests/snitchmd/job_card.html`, promo blocks without job tiles), live `upwork job page ...` in `tests/rules.bats`.
- Results: `cargo test -p quick_html2md@0.2.1` 91 unit + 4 doc tests passed; `just test` 2464 of 2464 passed; `just test-rules` 11 passed, 4 skipped (RUN_PROTECTED); Upwork fetch 7 was the rules.bats run.
- `just patch` wrote the engine edits back to `patches/lightpanda.patch` (56 file diffs, includes the vendored crate and the fixture).
- Final regression run with the rebuilt binary, baseline -> new chars and changed diff lines: Wikipedia 46599 -> 46626 (94), Stack Overflow 100229 -> 100484 (618), GitHub 20208 -> 20261 (121), paulgraham 133088 -> 133088 (0), MDN 10220 -> 10127 (33). Reviewed diffs: glued blocks now separated (Wikipedia notices and `[edit]` links, MDN `Full support ## See also`), MDN code fences no longer indented 8 spaces, SO list item continuation kept in the item; no line ends in a lone hard break before a blank line on any page.

## Step 4. Pi diff review

- Request: `details/002-pi-diff-review-request.md` (scope: uncommitted changes on top of a325216; files listed; engine diff vs the previous patch state and vendored crate diff vs crates.io). Pi `--thinking xhigh`, read-only. The harness moved the call to the background after 180 s again; I waited for the completion notice. Response: `details/002-pi-diff-review-response.md`, verdict `revise`, no P0/P1, two P2.
- P2 1 (numeric item text taken for a list marker, `<li>Count<div>2</div><div>hours</div></li>` gave `2hours`): fixed. `push_hard_break` now matches only the prefix `convert_list` writes ("- " or "1. " with the trailing space). Two converter tests added (div and br variants).
- P2 2 (newline rewriting inside `<code>` and table cells loses the break, since the converter reads their text): fixed by exempting `code`, `td`, `th` in `keepsNewlines`; this keeps the previous behaviour there. Declined the suggested table-cell change in the converter: cells with newlines were already flattened before this task, outside the scope. The dump test covers both cases at the serializer level.
- After the fixes (no P0/P1 were open, so no second review round): converter tests 91 + 4 doc pass, `just test` 2464 of 2464 pass, `just patch` rerun. Offline recheck with the harness: regression pages unchanged; Upwork job 2 changed in one item (`$4.00`, `-`, `$5.00` now on separate hard-break lines; markdown-it renders it inside one list item).

## Step 5. Ponytail

- Request: `details/003-pi-ponytail-request.md` (task text and DoD verbatim, supervisor decisions, full diff). Pi `--thinking medium`, finished in the foreground. Response: `details/003-pi-ponytail-response.md`, `VERDICT: nothing to delete`. Nothing removed, tests not rerun (no change).

## Step 6. Close

- `docs/sites.md`: SIT-027 marked `[x]` with an `**Implemented:**` block.
- `docs/design.md`: pipeline step 4 now names the patched quick_html2md and the `<br>` carrier; the Markdown request note now says a matching site rule turns it off (existing behaviour that this task relies on).
