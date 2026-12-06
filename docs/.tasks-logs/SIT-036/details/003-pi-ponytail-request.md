# Ponytail request: SIT-036 (Shopify Community threads)

Read-only. Project root: the current directory (snitchmd). Compare the change with the requirements below and list what in it nobody asked for: unrequested features, options, guards, rewrites, tests, comments, docs. Protection that keeps the requirement or an approved condition true is required, not extra. For each item: file, what, why it is not required. End with `VERDICT: nothing to delete` or `VERDICT: delete N items`.

## Requirements (verbatim)

> - [ ] SIT-036 Return clean valid Markdown for Shopify Community threads
> Shopify Community threads (`community.shopify.com/t/<slug>/<id>`) return only the discussion as clean valid Markdown.
> DoD: `snitchmd <url>` on these pages returns only the main content as valid Markdown. Check on:
> - `https://community.shopify.com/t/image-alt-text-bulk-editing/416660`
> - `https://community.shopify.com/t/best-app-for-bulk-uploading-resizing-images/54918`

Worker brief step 3 (`docs/.tasks-logs/claude-do-brief.md`): implement, add or extend tests the project already has for this kind of change (`tests/rules.bats`, engine tests), run the checks from the plan. Engine changes are written back with `just patch`; the fix must hold for the URL class, no per-page hacks.

Supervisor decisions (approved plan, `docs/.tasks-logs/SIT-036/subagent_log.md` step 2):
- Keep Discourse's served Markdown. Topic metadata paragraph and AI-generated summary dropped, before the first post only. Only avatars inside the metadata wrappers cut; post images and image links stay; `--include-images` does not restore avatars.
- New generic rule fields `removeRanges` and `unwrap` approved, no Discourse/Shopify-specific engine code, documented in `docs/design.md` next to `removeSections`.
- Conditions: `removeSections` and the apify output byte-for-byte unchanged; no match → output byte-identical to what the server sent; each post keeps its author and date line in source order; `apps.shopify.com` rule and test unaffected; single-post URLs `/t/<slug>/<id>/<n>` not covered (`exactPath`); live test only `bats tests/rules.bats -f 'shopify community'`.
- Applied review remarks: plan review (rule must not use `removeSections`; template matching limited to the preamble and to wrapper regions; fixtures for collision cases); diff review P1 (code blocks never match, wrappers only HTML blocks).

## Change

Diffs: `docs/.tasks-logs/SIT-036/details/003-engine.diff` (Lightpanda tree: `sections.rs`, `lib.rs`, `site_rules.zig`, `lightpanda.zig`, `browser/trafilatura.zig`, `test_routes.zig`, fixture `discourse_thread.md`) and `docs/.tasks-logs/SIT-036/details/003-repo.diff` (`rules.json`, `tests/rules.bats`, `docs/design.md`). `patches/lightpanda.patch` carries the engine diff.
