# SIT-036 main log (supervisor)

TLDR; Shopify Community threads now return the title and every post with its author, date and body, without the metadata paragraph, the AI summary, the HTML wrappers and the avatars (15767 chars on the check URL, was 19400). The forum's own Markdown is kept and cut by two new generic rule fields in the engine, `removeRanges` and `unwrap`, plus one `rules.json` rule. Accepted, commit 930cb75.

Status: done, accepted | last commit: 930cb75

## Task

> - [ ] SIT-036 Return clean valid Markdown for Shopify Community threads
> Shopify Community threads (`community.shopify.com/t/<slug>/<id>`) return only the discussion as clean valid Markdown.
> DoD: `snitchmd <url>` on these pages returns only the main content as valid Markdown. Check on the two thread URLs from the task.

## Log

- Created `docs/.tasks-logs/SIT-036/`.
- New worker launched for step 1 (plan and Pi plan review); launch confirmed by the harness.
- Worker returned the plan. Measured on the current build: the forum (Discourse) answers with its own Markdown, 19400 chars with 16 posts and 4582 chars with 3 posts, valid, nothing of the discussion missing. Junk: a metadata paragraph after the H1, an `AI-generated summary` section, raw `<div class="post-metadata">` wrappers around every author line, an avatar image in every author line. Three fetches.
- Worker findings: `removeSections` cannot be used, because the summary section would run to the next heading inside some post and take the posts with it, and the other junk has no heading. The HTML route gives either only the last post, or all posts with chrome and no title, or shuffled flattened posts.
- Plan: keep the served Markdown and add two generic rule fields that act only on Markdown the server sent: `removeRanges` (one cut from a block starting with `from` up to a block starting with `to`) and `unwrap` (cuts a pair of HTML wrapper blocks, keeps what is between them, optionally cuts images inside). One `rules.json` rule for `community.shopify.com` `/t/*/*/` with `exactPath`. Rust and Zig tests, a fixture fetch test, a live bats test, checks on the 16 forum and 37 Apify corpus pages. Prototype: 15940 and 2957 bytes.
- Pi verdict: revise, 3 P1 and 1 P2, no P0, all applied. One P1 showed that reusing `removeSections` would delete the discussion on binaries that know that field but not the new ones.
- Deviation recorded by the worker: the Pi call was moved to the background by the harness and waited out.
- Supervisor decision: plan approved as written. Metadata paragraph and summary dropped, avatars cut, post images kept. Single-post URLs, later pages of long threads and other Discourse hosts not covered. Conditions: no forum-specific logic in engine code, `removeSections` and the Apify rule unchanged, old binaries keep today's output, fetches at 5.
- Decision sent to the worker with SendMessage; resume confirmed by the harness.
- Worker reported done, commit 930cb75. Generic rule fields `removeRanges` and `unwrap`, one rule with `exactPath`. Old binaries keep today's output (confirmed by the worker from the code of every patch version). The Apify cut on 37 corpus pages is byte-identical to the baseline; the check passes on all 16 forum corpus pages. Pi diff review: revise, one P1 fixed (indented code blocks could match the template markers; code blocks never match now, `unwrap` matches only HTML blocks). Ponytail: nothing to delete. Forum requests by the worker: 5.
- Risk named by the worker: no live fetch after the P1 fix. Closed by the acceptance below.
- Acceptance by supervisor. No engine source is newer than `dist/snitchmd` (18:25, commit 18:27), so no rebuild.
  - `https://community.shopify.com/t/image-alt-text-bulk-editing/416660` with the repository `rules.json`: `title="" quality=null chars=15767` (was 19400). Start of the output read: title H1, then each post as author link, dated permalink and body, separated by `---`. 16 author lines, no `post-metadata`, summary or URL paragraph left.
  - `bats tests/rules.bats -f 'shopify'`: 2 ok (the new forum test and the SIT-029 app listing test).
  - `just test`: 2484 of 2484 passed.
- Accepted.

## Open risks (kept for the retrospective)

- Single-post URLs `/t/<slug>/<id>/<n>`, posts past the first served page of long threads, community.shopify.dev and other Discourse hosts are not covered.
- If the forum changes its template markers, the rule stops matching and the full template comes back; posts are not lost.
- If the forum stops serving Markdown, the HTML path keeps only the last post.
- The rule format now has five fields for served Markdown and paths (`removeSections`, `removeRanges`, `unwrap`, `exactPath`) plus `stylesheets` and `pageType`, all added in this batch.
- Forum requests today: 7 in total; apps.shopify.com got one more request from the acceptance bats run.
