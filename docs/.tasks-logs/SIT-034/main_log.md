# SIT-034 main log (supervisor)

TLDR; Clay integration action pages now return the H1, intro and overview, and template pages return the H1 and description (979 / 605 / 488 chars on the check URLs, were 5874 / 4493 / 4348 of the site's own Markdown with frontmatter, breadcrumbs, cards, sidebar and JSON-LD). Done by two `rules.json` rules that move these pages to HTML extraction, no engine change. Other integration layouts (provider, data-point, index) are not covered. Accepted, commit bae8cad.

Status: done, accepted | last commit: bae8cad

## Task

> - [ ] SIT-034 Return clean valid Markdown for Clay integration and template pages
> Clay integration (`clay.com/integrations/...`) and template (`clay.com/templates/<slug>`) pages return only their own content as clean valid Markdown.
> DoD: `snitchmd <url>` on these pages returns only the main content as valid Markdown. Check on the three URLs from the task.

## Log

- Created `docs/.tasks-logs/SIT-034/`.
- New worker launched for step 1 (plan and Pi plan review); launch confirmed by the harness.
- Worker returned the plan. Measured on the current build: clay.com answers with its own Markdown, 5874 / 4493 / 4348 chars. Junk: YAML frontmatter that parses as a stray H2, a banner link, breadcrumbs, a JSON-LD code block, six resource cards with doubled links; on the integration page also a hidden `Data strength` block, other actions, support docs and a help block; on templates the sidebar printed twice and placeholder chips. On the HTML path without a rule the integration page loses its H1, intro and overview. Six clay.com fetches, no block.
- Plan: two `rules.json` rules, no engine change. `/integrations/action/*` with `content` set to the hero section and removal of Webflow's hidden-condition class; `/templates/*` with `content` set to the centre column and a guarded removal of the resources slider. Fixtures, two Zig tests with per-selector controls, two live bats tests, markdown-it validity and retention against HTML saved without a rule. Offline result: 979 / 608 / 488 bytes.
- Pi verdict: revise, 1 P1 and 3 P2, no P0. All handled; for one P2 the worker kept the problem and replaced Pi's fix, which gave 0 bytes on a wrapped page, with the SIT-033 guard form.
- Supervisor decision: plan approved with a scope probe. The task pattern `clay.com/integrations/...` also covers provider and data-point pages that nobody has looked at. The worker fetches one such page taken from links in the saved HTML; if the layout matches, the rule path is widened, otherwise those layouts stay not covered and are reported to Max. Template sidebar and `Other actions` dropped. Conditions: rules only, clay.com fetches at 10.
- Decision sent to the worker with SendMessage; resume confirmed by the harness.
- Worker reported done, commit bae8cad. Two rules, no engine change. Scope probe: `/integrations/data-provider/prismic` has a different layout (hero inside `main`, an `Actions` list below it), so the rule path stays `/integrations/action/*`; provider pages, data-point pages and the index stay on Clay's own Markdown and are named as not covered. Pi diff review: approve, no findings. Ponytail: nothing to delete. clay.com requests by the worker: 10.
- Acceptance by supervisor. `dist/snitchmd` dated 17:07, commit at 17:12, built after the last source change per the worker log.
  - Template check URL with the repository `rules.json`: `title="Auto-generate personalized landing pages for all prospects" quality=0.80 chars=605` (was 4493). Output read in full: H1, lead line, ordered list of three items, closing paragraph with the Claybook link. No frontmatter, banner, breadcrumbs, sidebar, cards or JSON-LD.
  - `bats tests/rules.bats -f 'clay'`: 2 ok (action page and a template page).
  - `just test`: 2479 of 2479 passed.
- Accepted.

## Open risks (kept for the retrospective)

- Integration provider pages (`/integrations/data-provider/<slug>`), data-point pages and the index are not covered and still return Clay's own Markdown with frontmatter and JSON-LD. To be reported to Max.
- Template sidebar metadata (use cases, roles, author) is not in the output.
- Only one action page was seen; the rule assumes one shared Webflow template.
- The extractor dropped the H1 and the list on a fixture with a very short description; the shortest real pages checked (149 and 199 chars) kept them.
- The overview is flat label and value lines; links are relative.
- clay.com requests today: 13 in total with the three acceptance fetches.
