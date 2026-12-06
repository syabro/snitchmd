# Ponytail request: SIT-032

Read-only. Compare the change with the requirements below and list what in the change nobody asked for: unrequested features, options, guards, rewrites, tests, comments, docs. Critical protection stays. For each item: file, what, why it is not required, delete or keep. End with `VERDICT: nothing to delete` or `VERDICT: delete <list>`.

## Requirements (verbatim)

> - [ ] SIT-032 Return clean valid Markdown for n8n integration and workflow pages
> n8n integration (`n8n.io/integrations/...`) and workflow template (`n8n.io/workflows/<id>-<slug>/`) pages return only their own content as clean valid Markdown.
> DoD: `snitchmd <url>` on these pages returns only the main content as valid Markdown. Check on:
> - `https://n8n.io/integrations/shopify/and/whatsapp-business-cloud/`
> - `https://n8n.io/workflows/8225-track-weekly-keyword-rankings-with-google-serp-serper-api-and-google-sheets/`
> - `https://n8n.io/workflows/5831-automate-support-qa-reviews-with-intercom-gpt-and-google-sheets/`

Brief step 3: implement, add or extend the tests the project already has for this kind of change (`tests/rules.bats`, engine tests), run the checks.

Supervisor decisions: pair pages `/integrations/<a>/and/<b>/` only; content lost to rs-trafilatura's `widget` substring discard accepted, how-to-connect section removed, the defect recorded in `docs/design.md` next to the `NAVIGATION_CLASS` note; engine change in `dump.zig` approved (section `<header>` as `<div>`, whole-heading `<button>` as `<span>`, extractor input only) with negative tests; truncated node list removed; pair page own content = intro, supported actions, FAQ; the `/workflows/*/` rule must leave `/workflows/categories/…` listings untouched, covered by a fixture.

Review remarks already applied: plan review asked for component-anchored selectors instead of "section without heading", a whole-heading-only button rule with negative tests, negative extraction tests for page/aside/nav headers; diff review asked to guard all workflow removals with `n8n-demo` and to make the live workflow test require the description.

## Diff

- Repo: `docs/.tasks-logs/SIT-032/details/003-repo.diff` (`rules.json`, `tests/rules.bats`, `docs/design.md`).
- Engine (content of `patches/lightpanda.patch`): `docs/.tasks-logs/SIT-032/details/003-patch.diff` (`dump.zig`, `trafilatura.zig`, `lightpanda.zig`, fixtures `content_tags.html`, `n8n_integration.html`, `n8n_workflow.html`).
