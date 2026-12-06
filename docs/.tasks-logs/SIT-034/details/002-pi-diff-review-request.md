# Diff review request: SIT-034

You are a read-only reviewer. Review the change below in the snitchmd repo (current directory). Read any file you need. Do not change files.

Answer with: verdict (`approve` / `revise`), then findings P0 / P1 / P2, each with file, reason and the concrete fix.

## Scope

Uncommitted changes on top of commit dc0941d. Files:
- `rules.json` (two new `clay.com` rules)
- `tests/rules.bats` (two new live tests, `clay …`)
- `patches/lightpanda.patch` (written by `just patch` from the Lightpanda tree), which carries:
  - `3rdparty/lightpanda/src/lightpanda.zig`: two new tests `fetch: the shipped clay rule …` and a clay wrapper case at the end of `fetch: shipped remove rules strip clutter without dropping article links`
  - new fixtures `3rdparty/lightpanda/src/browser/tests/snitchmd/clay_integration.html` and `clay_template.html`

Full diff: `docs/.tasks-logs/SIT-034/details/002-repo.diff`. The Lightpanda tree files can be read directly at the paths above.

## Task

> - [ ] SIT-034 Return clean valid Markdown for Clay integration and template pages
> Clay integration (`clay.com/integrations/...`) and template (`clay.com/templates/<slug>`) pages return only their own content as clean valid Markdown.
> DoD: `snitchmd <url>` on these pages returns only the main content as valid Markdown. Check on:
> - `https://www.clay.com/integrations/action/create-personalized-landing-page-prismic`
> - `https://www.clay.com/templates/auto-generate-personalized-landing-pages-for-all-prospects`
> - `https://www.clay.com/templates/automate-pre-meeting-notes-in-notion`

## Approved plan and supervisor decisions

- Rules only, no engine change. A matching rule turns the `Accept: text/markdown` request off (`acceptsMarkdown()` in `src/lightpanda.zig`), so clay's own whole-page Markdown is replaced by HTML extraction.
- Integration scope: `/integrations/action/*` only. A probe of `/integrations/data-provider/prismic` showed a different layout (hero inside `main`, an `## Actions` list that the action-page content selector would drop); provider, data point and index pages are named as not covered.
- Template sidebar (providers, use cases, roles, author) dropped; "Other actions with <provider>" dropped; flat label/value overview lines and relative links accepted.
- The resources removal keeps the guard `:not(:has(.w-richtext))` so an enclosing section with the description is never removed. Each removal and each `content` selector has a control that makes a test fail.

## Checks done

- `just test` 2479 / 2479; controls c1-c5 each fail the expected test (log `docs/.tasks-logs/SIT-034/subagent_log.md`, step 3).
- Clean patch replay: the three Lightpanda files byte-identical.
- Live, rebuilt `dist/snitchmd`: integration 979 bytes, templates 605 chars / 488 bytes; each equals the offline candidate. `bats tests/rules.bats -f 'clay'`: 2 ok. markdown-it: H1 only heading, no code/HTML block, thematic break, empty heading or literal markup; 0 own texts and links missing; 0 chrome lines leaked.

Focus: correctness of the selectors on the page class (not only the samples), test strength (would a regression pass unnoticed?), and anything in the change that breaks other rules or tests.
