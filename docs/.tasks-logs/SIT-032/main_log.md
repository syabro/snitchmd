# SIT-032 main log (supervisor)

TLDR; n8n pair integration pages now return the H1, intro, supported actions as tables and the FAQ with its questions (3819 chars on the check URL, was 10588 of flat paragraphs with no headings), and workflow template pages return the title, metadata and description without the related cards that made the Markdown invalid. Done by two `rules.json` rules plus a general engine change in the extractor input (section headers and heading buttons retagged). Single-app integration pages are not covered. Accepted, commit 23c3387.

Status: done, accepted | last commit: 23c3387

## Task

> - [ ] SIT-032 Return clean valid Markdown for n8n integration and workflow pages
> n8n integration (`n8n.io/integrations/...`) and workflow template (`n8n.io/workflows/<id>-<slug>/`) pages return only their own content as clean valid Markdown.
> DoD: `snitchmd <url>` on these pages returns only the main content as valid Markdown. Check on the three URLs from the task.

## Log

- Created `docs/.tasks-logs/SIT-032/`.
- New worker launched for step 1 (plan and Pi plan review); launch confirmed by the harness.
- Worker returned the plan. Measured on the current build: pair integration page 10588 chars with no H1, no headings, no links, a glued description of another template, forum excerpts and testimonials, FAQ questions and action names missing; workflow pages 3056 and 3115 chars with a pointer line, a back link and a truncated node list before the H1 and related cards that render as headings inside links (invalid Markdown).
- Worker findings: on the pair page rs-trafilatura keeps 60 chars in its main pass and falls back to flat paragraphs. It drops a `<header>` outside `article`/`main` (n8n section headings), every `<button>` with its text (FAQ questions are `h3 > button`), and any element whose class contains `widget`.
- Plan: (A) engine change in `dump.zig`, extractor input only: a `<header>` inside a section written as `<div>`, a `<button>` that is the whole heading written as `<span>`; (B) two `rules.json` rules, `/integrations/*/and/*/` and `/workflows/*/`; (C) fixtures, Zig tests, two live bats tests; (D) markdown-it checks, retention against HTML saved without the rule, live A/B of old and new binary on reference pages.
- Pi verdict: revise, 2 P1 and 3 P2, no P0, all applied by the worker.
- Correction to the brief found by the worker: `--html-output` saves the extractor input, so it does show the retagged HTML and the dropped class tokens.
- Deviation recorded by the worker: the Pi call was moved to the background by the harness and waited out.
- Supervisor decision: plan approved. Integration scope is pair pages only; single-app pages `/integrations/<app>/` have a different layout and stay not covered, to be reported to Max. Content lost to the `widget` defect is accepted and the how-to-connect section removed. Engine change approved. Truncated node list removed. Conditions: no n8n logic in engine code, live A/B only on GitHub, MDN, Wikipedia, Stack Overflow and paulgraham, listing pages under `/workflows/` untouched, n8n fetches at 8.
- Decision sent to the worker with SendMessage; resume confirmed by the harness.
- Worker reported done, commit 23c3387. Engine option `content_tags` in `dump.zig` (extractor input only), two rules (14 and 4 removals, every workflow removal guarded by the workflow canvas so listing pages stay untouched). Pi diff review: revise, no P0/P1, two P2, one applied in full and one in part (no live test for a second workflow page, to keep the fetch budget). Ponytail: nothing to delete. n8n requests by the worker: 8.
- Live engine A/B by the worker, old vs new binary: GitHub, MDN, Wikipedia, paulgraham identical; Stack Overflow differed only in code-fence language tags, traced to page scripts not having finished in that run, identical offline on the saved copy.
- Deviations recorded by the worker: both xhigh Pi calls were moved to the background by the harness and waited out.
- Acceptance by supervisor. `dist/snitchmd` dated 16:25, commit at 16:26, built after the last source change per the worker log.
  - Pair integration check URL with the repository `rules.json`: `title="Shopify and WhatsApp Business Cloud: Automate Workflows with n8n" quality=0.85 chars=3819` (was 10588). Output read in full: H1, intro, `Build your own`, two supported-actions sections with four tables, FAQ with five H3 questions and their links. No testimonials, forum excerpts, template teaser or CTA blocks.
  - `bats tests/rules.bats -f 'n8n'`: 2 ok (pair page and a workflow page).
  - `just test`: 2476 of 2476 passed.
- Accepted.

## Open risks (kept for the retrospective)

- Single-app integration pages `/integrations/<app>/` are not covered. The task text `n8n.io/integrations/...` can be read to include them. To be reported to Max.
- Action tables use their first row as the header, because the tab labels (Order, Product) are buttons and get dropped. The WhatsApp tables have an empty second column.
- The how-to-connect step and the integration details are lost to the extractor's `widget` class discard.
- The `content_tags` change affects the extractor input on every site; the live A/B covered five reference domains.
- Selectors depend on n8n component classes.
- n8n requests today: 11 in total with the three acceptance fetches.
