# SIT-035 main log (supervisor)

TLDR; Apify actor pages now return Apify's own Markdown without the four platform sections around the actor's content (32161 chars on the check URL, was 36853); name, metadata, pricing, README and schemas stay word for word. Done by two new generic rule fields in the engine, `removeSections` (cuts sections from Markdown the server sent) and `exactPath`, plus one `rules.json` rule. Sub-pages are not covered. Accepted, commit 31a89ae.

Status: done, accepted | last commit: 31a89ae

## Task

> - [ ] SIT-035 Return clean valid Markdown for Apify actor pages
> Apify actor pages (`apify.com/<author>/<actor>`) return only the actor's own content as clean valid Markdown.
> DoD: `snitchmd <url>` on these pages returns only the main content as valid Markdown. Check on the two actor URLs from the task.

## Log

- Created `docs/.tasks-logs/SIT-035/`.
- New worker launched for step 1 (plan and Pi plan review); launch confirmed by the harness.
- Worker returned the plan. Measured on the current build: Apify answers with its own Markdown, 36853 and 25442 chars. The author's README is intact; junk is four platform sections around it (`What's an Apify Actor?`, `How to integrate an Actor?`, `Changelog`, `API` with generated client examples). The HTML path is worse: H1 lost, every README code block empty (nested `<pre>`), three headings dropped by rs-trafilatura because of their `id`. Six apify.com fetches, no block.
- Plan: keep Apify's own Markdown and cut the platform sections from it. Engine change: new rule field `removeSections` (exact heading lines, applied only to Markdown the server sent, parsed with pulldown-cmark, kept text not re-serialized) and new rule field `exactPath`; one `rules.json` rule for `apify.com` `/*/*/`. Unit tests, a fixture fetch test through a test-server route, a live bats test; checks on the 36 corpus snapshots; retention as a line diff that shows only the removed ranges.
- Pi verdict: revise, 3 P1 and 3 P2, no P0, all applied by the worker.
- Deviation recorded by the worker: the Pi call was moved to the background by the harness and waited out.
- Supervisor decision: plan approved. Input and output schema sections kept. Rule restricted to the actor page itself; sub-pages keep today's Markdown and are named as not covered. Raw README HTML left as is. pulldown-cmark approved through `cargo add`. Conditions: no Apify logic in engine code, byte-identical output when nothing matches, old binaries must not change behaviour on the new rule, other own-Markdown sites untouched, apify.com fetches at 9.
- Decision sent to the worker with SendMessage; resume confirmed by the harness.
- Worker reported done, commit 31a89ae. Generic rule fields `removeSections` and `exactPath`, pulldown-cmark 0.13.6 added with `cargo add --no-default-features`, one rule for `apify.com` `/*/*/`. Old binaries ignore the new fields and keep today's behaviour on Apify (confirmed by the worker from the code). The production cut on 37 corpus pages equals the step-1 prototype. Pi diff review: revise, three P2 fixed, one declined (trimming of result-path output is existing behaviour for every site). Ponytail: one item declined (the `docs/design.md` note on HTML-path defects was part of the approved plan). apify.com requests by the worker: 9.
- Deviation recorded by the worker: Pi calls were moved to the background by the harness and waited out.
- Acceptance by supervisor. `dist/snitchmd` dated 17:49, commit at 17:51, built after the last source change per the worker log.
  - `https://apify.com/foxlabs/company-enrichment` with the repository `rules.json`: `title="" quality=null chars=32161` (was 36853). Heading list, start and end read: actor name H1 with metadata and pricing, `README` with the author's text, `Actor input Schema`, `Actor output Schema`. No `What's an Apify Actor?`, `How to integrate an Actor?`, `Changelog` or `API` sections.
  - `bats tests/rules.bats -f 'apify'`: 1 ok.
  - `just test`: 2482 of 2482 passed.
- Accepted.

## Open risks (kept for the retrospective)

- The output has four H1 headings (name, `README`, input schema, output schema) and the README's raw HTML banner, as the site sends them.
- Actor sub-pages (`/api`, `/input-schema`, `/changelog`, `/examples/<slug>`) are not covered.
- A README whose own H1 is exactly `# Changelog` or `# API` would lose that section instead of the platform one.
- If Apify stops serving Markdown, the pages fall back to the HTML path, where nested `<pre>` code comes out empty and some headings are dropped. Both defects are recorded in `docs/design.md`, not fixed.
- New Rust dependency pulldown-cmark in the wrapper crate.
- apify.com requests today: 11 in total with the two acceptance fetches.
