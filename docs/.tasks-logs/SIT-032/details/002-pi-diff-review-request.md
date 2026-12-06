# Diff review request: SIT-032

Read-only code review. Project root: the current directory (snitchmd).

Task:

> - [ ] SIT-032 Return clean valid Markdown for n8n integration and workflow pages
> n8n integration (`n8n.io/integrations/...`) and workflow template (`n8n.io/workflows/<id>-<slug>/`) pages return only their own content as clean valid Markdown.
> DoD: `snitchmd <url>` on these pages returns only the main content as valid Markdown. Check on the three URLs (pair integration page shopify/and/whatsapp-business-cloud, workflows 8225 and 5831).

Supervisor decisions: scope is pair pages `/integrations/<a>/and/<b>/` only (single-app pages are a different layout, named as not covered); the content lost to rs-trafilatura's `widget` substring discard (how-to-connect step, integration details) is accepted and the how-to-connect section is removed; the engine change in `dump.zig` is approved (section `<header>` written as `<div>`, a `<button>` that is a heading's whole content as `<span>`, extractor input only) with negative tests; the truncated node list above a workflow H1 is removed; pair page own content = intro, supported actions, FAQ. No n8n-specific logic in engine code. The `/workflows/*/` rule must leave `/workflows/categories/…` listings untouched.

## Scope

Uncommitted changes on top of HEAD (f61fd4c).

- Repo files: `rules.json`, `tests/rules.bats`, `docs/design.md`, `patches/lightpanda.patch`. Diff without the patch: `docs/.tasks-logs/SIT-032/details/002-repo.diff`.
- Engine files (the patch's content; diff against the HEAD patch state): `3rdparty/lightpanda/src/browser/dump.zig`, `3rdparty/lightpanda/src/browser/trafilatura.zig`, `3rdparty/lightpanda/src/lightpanda.zig`, new fixtures `3rdparty/lightpanda/src/browser/tests/snitchmd/content_tags.html`, `n8n_integration.html`, `n8n_workflow.html`. Diff: `docs/.tasks-logs/SIT-032/details/002-patch.diff`.

Read the diffs and the full files where needed.

## Verification already done

- `just test`: 2476 of 2476. Controls: with the n8n removals replaced by a no-op selector both n8n rule tests fail; with `content_tags = false` the integration test and the content-tags extraction test fail.
- `just patch` + clean replay of the patch: the six engine files byte-identical.
- `just dev`, then live: `bats tests/rules.bats -f 'n8n'` ok 2/2; check URLs 3831 / 1274 / 2011 chars; harness on the saved extractor input reproduces each; markdown-it check: one H1, expected heading lists, no broken link lines; retention from pre-rule HTML 0 missing, negative controls fire.
- Engine A/B live (old vs new binary): GitHub, MDN, Wikipedia, paulgraham identical; Stack Overflow differs only in code fence languages because that run's DOM was not hydrated (no `hljs` classes in its HTML).

## Questions

Verdict (approve / revise) and findings with priority P0-P3: correctness of `contentTagName` / `isWholeHeading` / `writeStartTag` (start and end tags, attribute escaping, the `el.format` path when neither option is set), risk for other sites, selector robustness and overfit in the two rules, the `body:has(n8n-demo)` guard, test quality (fixtures, negative cases, bats assertions), docs accuracy.
