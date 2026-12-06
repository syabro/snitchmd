# Ponytail request: SIT-037

You are a read-only reviewer. Do not edit files. Compare the change with the requirements below and list what in the change nobody asked for: features, options, guards, rewrites, tests, comments, docs. Protection that the requirements or decisions need stays. For each item: file, what to delete, why it is not required. End with `VERDICT: nothing to delete` or `VERDICT: delete N items`.

## Requirements (verbatim)

> - [ ] SIT-037 Return clean valid Markdown for G2 documentation pages
>   G2 documentation pages (`documentation.g2.com/docs/<slug>`) return only the article as clean valid Markdown.
>
>   DoD: `snitchmd <url>` on these pages returns only the main content as valid Markdown. Check on:
>   - `https://documentation.g2.com/docs/buyer-intent-data-reference`
>   - `https://documentation.g2.com/`

Worker brief, step 3: "Implement, add or extend tests the project already has for this kind of change (`tests/rules.bats`, `tests/sites.bats`, engine tests), run the checks from the plan, run the project's test commands that cover your change."

## Supervisor decisions

1. The site root drops its tile grid (served Markdown with images, `### ` inside link text, two tiles as an indented code block).
2. The consulting paragraph inside the article stays.
3. Per-rule field `plainMarkdown` (approved as a new field): a `text/plain` answer to the Markdown request counts as served Markdown. No global heuristic for `text/plain`; no G2/Document360 code in the engine. Documented in `docs/design.md` next to the other served-Markdown fields.
4. General rule on path `/`, root rule with `exactPath` placed first.

Conditions: without a matching `plainMarkdown` rule a `text/plain` answer behaves exactly as today (negative fixture kept); a page without frontmatter or without an H1 comes out byte-identical, and a `---` after the H1 must not trigger the cut (tested); with a DOM option the old path stays; old binaries keep today's output; apify and Shopify Community unchanged.

## Applied review remarks

- Diff review P1: the result path (always taken by the single-URL CLI) trimmed the first line's indentation from served Markdown, breaking the byte-identical condition; fixed with `withoutOuterBlankLines` in `trafilatura.zig` and tested with an indented fixture on both the direct and result paths.

## Change

- Engine diff (Lightpanda fork `3rdparty/lightpanda`): `docs/.tasks-logs/SIT-037/details/003-engine.diff`. New fixtures in the fork: `src/browser/tests/snitchmd/document360_article.md`, `document360_home.md`, `document360_bare.md`, `document360_untitled.md`, `document360_indented.md`.
- Repository diff: `docs/.tasks-logs/SIT-037/details/003-repo.diff` (`rules.json`, `tests/rules.bats`, `docs/design.md`).
