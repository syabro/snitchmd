# SIT-038 main log (supervisor)

TLDR; shopify.dev API reference pages now return the article from its H1 as the server sent it, without the YAML frontmatter block (50411 chars on the check URL, was 52651). Done by one `rules.json` rule with the existing `removeRanges` field, no engine change. Defects inside Shopify's own text stay. Accepted, commit 9a4ff78. The full live suite at the end of the batch has one failure, the Washington Post test, which is not caused by the batch.

Status: done, accepted | last commit: 9a4ff78

## Task

> - [ ] SIT-038 Return clean valid Markdown for shopify.dev API reference pages
> shopify.dev API reference pages (`shopify.dev/docs/api/...`) return only the reference article as clean valid Markdown.
> DoD: `snitchmd <url>` on these pages returns only the main content as valid Markdown. Check on the `fileUpdate` and `collectionUpdate` mutation URLs from the task.

## Log

- Created `docs/.tasks-logs/SIT-038/`.
- New worker launched for step 1 (plan and Pi plan review); launch confirmed by the harness.
- Worker returned the plan. Measured on the current build: shopify.dev answers with its own `text/markdown`, 52651 and 111839 chars, nothing of the article missing. The only junk outside the article is a YAML frontmatter block of about 2.2 KB before the H1. Inside the article the site's own text has double-escaped code and links in example descriptions, escaped HTML tags in one Note and an empty list item at the end. The HTML path loses the whole Examples section. Three fetches, no block.
- Worker finding: all eight `/docs/api/` corpus pages (GraphQL mutations and a query, Storefront objects, the Ajax REST cart reference, web-pixels-api) share the same frame, so the URL pattern is one page class.
- Plan: no engine change and no new field. One `rules.json` rule for `shopify.dev` `/docs/api/` with the existing `removeRanges` cut from the first `---` block to the first H1, the same range SIT-037 shipped for G2. A test-server route with three fixtures, a Zig test, shipped-rules assertions, a live bats test. Prototype: 50412 and 109711 bytes, byte-equal to the served text after the frontmatter.
- Pi verdict: approve, no P0/P1, three P2, all applied.
- Worker reported a 159 MB `snitchmd` binary in `docs/.tasks-logs/SIT-038/details/` that it did not create. Checked by supervisor: the file is not there, the folder holds only the two Pi files, `git status` shows nothing else. Origin not established.
- Supervisor decision: plan approved as written. The site's own formatting defects and the empty list item are accepted and named as not covered. Path `/docs/api/`. Example language variants and the kind label stay. Conditions: rule and tests only, byte-identical output when nothing matches, other Shopify rules unchanged, fetches at 5.
- Decision sent to the worker with SendMessage; resume confirmed by the harness.
- Worker stopped by the usage limit (HTTP 429, 5-hour limit) at the start of step 3. After the limit reset the same worker was resumed with SendMessage; resume confirmed by the harness.
- Worker reported done, commit 9a4ff78. One rule with the existing `removeRanges` field, no engine code change; the patch adds a test route, three fixtures and tests. Pi diff review: approve, no findings. Ponytail: nothing to delete. shopify.dev requests by the worker: 5.
- Acceptance by supervisor. No engine source is newer than `dist/snitchmd` (19:55, commit 19:59), so no rebuild.
  - `https://shopify.dev/docs/api/admin-graphql/latest/mutations/fileUpdate` with the repository `rules.json`: `title="" quality=null chars=50411`, rc 0 (was 52651). Start read: `# fileUpdate` first, kind label, access note, description and lists. No `title:`, `api_version:` or `source_url:` lines.
  - `just test`: 2486 of 2486 passed.
  - The live test for this task ran inside the full suite below: ok.
- Accepted.

## Full live suite at the end of the batch

`just test-rules` with the final binary: 29 tests, 24 ok, 4 skipped (RUN_PROTECTED), 1 failed.

- All 13 tests added in this batch pass: Reddit post, Upwork, Shopify app listing, Datarade, Capterra, n8n (2), Freelancer, Clay (2), Apify, Shopify Community, G2 (2), shopify.dev. The older tests for Reddit feed, X, Wikipedia, LinkedIn and Facebook pass.
- Failed: `washington post drops top navigation bar`, on the assertion that the first 200 chars hold no `https://www.washingtonpost.com/politics/` link.
- Checked whether this is a regression of the batch: the home page was fetched with the binary saved before SIT-029, the binary saved before SIT-032 and the final binary. All three outputs start with the same top story, whose own URL is under `/politics/` (26916, 26924 and 26924 chars). The navigation bar is absent in all three. So the engine changes of the batch did not cause it; the test assertion matches the day's lead article. The test was not changed, because it is outside the batch tasks. To be reported to Max.

## Open risks (kept for the retrospective)

- The site's own formatting defects stay inside the article: double-escaped code and links in example descriptions (shown as literal text, links not clickable), escaped HTML tags in a note, an empty `### <name> reference` list item at the end of mutation pages.
- The cut relies on the frame seen on all samples (frontmatter directly followed by the H1). A `# ` line inside the frontmatter would end the cut early; a page without frontmatter whose first H1 follows a `---` break would lose the blocks between them.
- Guide pages (`/docs/apps/...`) have the same frontmatter but no rule.
- shopify.dev requests today: 7 in total; washingtonpost.com got 4.
