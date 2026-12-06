# SIT-037 main log (supervisor)

TLDR; G2 documentation pages now return the article as Markdown starting at its H1, with tables and inline code intact (7738 chars on the article check URL, was 8045 chars wrapped in one code block with no headings); the root returns the intro and the recent-articles list (556 chars). Cause: the site serves Markdown labelled `text/plain`. Done by a new per-rule engine field `plainMarkdown` plus two `rules.json` rules. Accepted, commit 19dea95.

Status: done, accepted | last commit: 19dea95

## Task

> - [ ] SIT-037 Return clean valid Markdown for G2 documentation pages
> G2 documentation pages (`documentation.g2.com/docs/<slug>`) return only the article as clean valid Markdown.
> DoD: `snitchmd <url>` on these pages returns only the main content as valid Markdown. Check on `https://documentation.g2.com/docs/buyer-intent-data-reference` and `https://documentation.g2.com/`.

## Log

- Created `docs/.tasks-logs/SIT-037/`.
- New worker launched for step 1 (plan and Pi plan review); launch confirmed by the harness.
- Worker returned the plan (report written in Russian, against the repository's English). Measured on the current build: both check URLs come out as one fenced code block, 8045 and 3675 chars, with no headings, so the Markdown is not usable. Four fetches, no block.
- Worker finding: the site (Document360) answers the Markdown request with Markdown but labels it `content-type: text/plain`. The engine treats only `text/markdown` as served Markdown, loads `text/plain` as `<pre>`, and the extractor returns it inside a fence. Inside the fence: YAML frontmatter, a pointer to llms.txt, then a clean article body with seven tables. The root is the docs home page with six tiles in broken Markdown and a list of recent articles. The HTML path loses inline code in tables and adds Prev/Next links.
- Plan: new per-rule boolean field `plainMarkdown` (a `text/plain` answer to the Markdown request is treated as served Markdown for matching pages) and two `rules.json` rules for `documentation.g2.com`: the root with `exactPath` and two `removeRanges` cuts (frontmatter block, tile grid), and a general `/` rule with the frontmatter cut. Zig tests through the fetch entry, fixtures, two live bats tests. Prototype: article 7745 bytes, root 557 bytes.
- Pi verdict: revise, 2 P1 and 2 P2, no P0, all applied. One P1 replaced a global `text/plain` plus `Vary: Accept` heuristic with the per-rule field. The revised plan was not reviewed a second time.
- Supervisor decision: plan approved. Root page drops the tile grid, the six section links are lost and named as not covered. The consulting paragraph inside the article stays. Per-rule field instead of a global heuristic, since a global one changes every site. General rule on path `/`. Conditions: no site-specific logic in engine code, `text/plain` without a matching rule behaves as today, a thematic break after the H1 must not trigger the cut, old binaries keep today's output, fetches at 6, everything written in English.
- Decision sent to the worker with SendMessage; resume confirmed by the harness.
- Worker reported done, commit 19dea95. Rule field `plainMarkdown`, two rules. Old binaries ignore the field and keep today's output. Pi diff review: one P1, fixed. Ponytail: nothing to delete. Requests by the worker: 6.
- Beyond the approved plan, from the diff review P1: the CLI and cache path trimmed leading spaces of the first line of served Markdown; it now removes only the blank lines around the text. This code is shared with every site that serves `text/markdown`. Accepted: it is a correctness fix with a test, and the Apify, Shopify Community and G2 pages do not start with indentation.
- Deviation recorded by the worker: the wrapper used for the live bats runs returned `tee`'s exit code, so those runs did not check snitchmd's own exit code.
- Acceptance by supervisor. No engine source is newer than `dist/snitchmd` (18:59, commit 19:01), so no rebuild.
  - `https://documentation.g2.com/` with the repository `rules.json`: `title="" quality=null chars=556`, rc 0 (was 3675 inside a code block). Output read in full: `# G2`, `## G2 Documentation`, intro, `### Recently Created Articles` with five links. No frontmatter, llms.txt pointer or tiles.
  - `https://documentation.g2.com/docs/buyer-intent-data-reference`: `title="" quality=null chars=7738`, rc 0 (was 8045 inside a code block). Start read: H1 first, paragraphs, headings, GFM tables with inline code.
  - `bats tests/rules.bats -f 'g2'`: 2 ok, run without a wrapper, so the exit code is checked.
  - `just test`: 2485 of 2485 passed.
- Accepted.

## Open risks (kept for the retrospective)

- The root page lost its six section links.
- The article keeps the server's whitespace-only lines around callout paragraphs. Valid Markdown.
- The first-line trim change applies to every site that serves its own Markdown.
- The root tile cut rests on two literal markers; if the heading is renamed the tiles come back.
- Images in articles would carry signed URLs that expire in 15 minutes; the samples have none.
- Other Document360 sites have no rule.
- documentation.g2.com requests today: 10 in total with the four acceptance fetches.
