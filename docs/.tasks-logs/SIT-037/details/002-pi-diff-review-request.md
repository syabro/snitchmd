# Diff review request: SIT-037

You are a read-only code reviewer. Do not edit files. Review the change below for correctness, regressions and missing tests. Label findings P0 (blocks), P1 (must fix), P2 (should consider), each with the reason and a concrete fix. Start with a verdict (`approve` / `revise`).

## Scope

Uncommitted changes on top of commit a9a8ddb in `/Users/syabro/code/labs/snitchmd`.

- Engine (Lightpanda fork in `3rdparty/lightpanda`, recorded in `patches/lightpanda.patch`): diff against the state of the HEAD patch is in `docs/.tasks-logs/SIT-037/details/002-engine.diff`. Files: `src/lightpanda.zig`, `src/site_rules.zig`, `src/browser/markdown.zig`, `src/browser/trafilatura.zig`, `src/test_routes.zig`; new fixtures `src/browser/tests/snitchmd/document360_article.md`, `document360_home.md`, `document360_bare.md`, `document360_untitled.md` (read them in the fork).
- Repository: `docs/.tasks-logs/SIT-037/details/002-repo.diff`. Files: `rules.json`, `tests/rules.bats`, `docs/design.md`.

Read the full current files where the diff is not enough.

## Task and approved decisions

> - [ ] SIT-037 Return clean valid Markdown for G2 documentation pages
>   G2 documentation pages (`documentation.g2.com/docs/<slug>`) return only the article as clean valid Markdown.
>
>   DoD: `snitchmd <url>` on these pages returns only the main content as valid Markdown. Check on:
>   - `https://documentation.g2.com/docs/buyer-intent-data-reference`
>   - `https://documentation.g2.com/`

Facts: documentation.g2.com (Document360) answers the request for Markdown (`Accept: text/markdown,…`) with its own Markdown labelled `content-type: text/plain; charset=utf-8`. Today snitchmd takes only `text/markdown` as served Markdown, so the text reaches rs-trafilatura as one `<pre>` and comes back as a single code fence. The served text starts with YAML frontmatter and an llms.txt pointer blockquote before the H1; the site root additionally has a malformed tile grid (images with signed URLs, `### ` inside link text, two tiles as an indented code block) before `### Recently Created Articles`.

Approved by the supervisor:
- New per-rule boolean field `plainMarkdown`: with the Markdown request on, a `text/plain` main document counts as served Markdown (as-is output, `quality = null`, the rule's `removeSections`/`removeRanges`/`unwrap`). No global heuristic; no G2/Document360 code in the engine. Without a matching `plainMarkdown` rule, or with a DOM option on the command line, a `text/plain` answer behaves exactly as today.
- Rules: root rule (`/`, `exactPath`) first with two ranges (frontmatter+pointer, tile grid), then a general rule on `/` with the frontmatter range.
- A page without frontmatter or without an H1 comes out byte-identical; a `---` thematic break after the H1 must not trigger the cut.
- Older binaries must keep today's output on this host. Apify and Shopify Community behaviour unchanged.

## Checks run

- `just test` 2485 of 2485; `cargo test -p lightpanda-trafilatura` 16 of 16; new test plus three controls (rule flag off, root rule removed, DOM-option guard removed) each fail it.
- Clean replay of the patch, byte-identical files.
- Live: `bats tests/rules.bats -f 'g2'` 2 of 2; outputs (7745 and 557 bytes) byte-identical to an offline `cut_blocks` cut of the served text; markdown-it CommonMark check OK on both.

## Questions for the reviewer

1. Any path where a `text/plain` answer without `plainMarkdown` (or with a DOM option) now behaves differently from before?
2. Is the switch in `trafilatura.render` from `markdown.dump` to `markdown.writeSource` output-identical for `text/markdown` documents (apify, community, the existing negotiated test), including `--dump-max-bytes` and the result/`--json` path?
3. Are the rules and the tests sufficient for the conditions above?
