# Plan review request: SIT-028

You review an implementation plan before any code is written. Read-only. Project root: the current directory (snitchmd, a CLI that fetches a page with a patched Lightpanda browser and prints the main content as Markdown).

Task (from `docs/sites.md`):

> - [ ] SIT-028 Return clean valid Markdown for Reddit post pages
>   Reddit post pages (`reddit.com/r/<sub>/comments/<id>/<slug>/`) return only the post and its comments as clean valid Markdown.
>
>   DoD: `snitchmd <url>` on these pages returns only the main content as valid Markdown. Check on:
>   - `https://www.reddit.com/r/DigitalMarketing/comments/1qzyxik/breaking_down_tool_for_tiktok/`

Constraints from the batch brief: the fix must hold for the page class, not for one page; no per-page hacks; engine-level fixes are allowed when the defect is general; existing Reddit behaviour (SIT-020 feed batches and `alb.reddit.com` ad link removal, SIT-025 post comments) must keep working; live fetches per domain stay under 10 per task; dependency manifests change only through package-manager CLIs; smallest complete change.

Answer format: verdict (`approve` / `revise`), then numbered remarks with severity P0 (plan cannot work / wrong result), P1 (must change), P2 (should consider). For each remark: what, why (with file/line evidence where possible), and the concrete change to the plan.

## Part 1. Existing code facts (verified)

1. Pipeline for HTML-path pages: Lightpanda renders the page, applies the matching `rules.json` rule (`content` selector, `remove` selectors, also inside shadow roots), dumps HTML; `3rdparty/lightpanda/src/rust/trafilatura/src/lib.rs` runs rs-trafilatura (git rev 2a4f56e) and converts its `content_html` with the vendored, patched quick_html2md in `3rdparty/lightpanda/src/rust/html2md`. `patches/lightpanda.patch` is the source of truth for engine edits (`just patch`).
2. Current `rules.json` Reddit rules: `/r/*/comments/` removes `a[href^="https://alb.reddit.com/"]`; `/r/*/` waits for 2 `faceplate-batch` and removes the same links. A matching rule turns off the `Accept: text/markdown` request; Reddit goes through HTML extraction anyway.
3. Text handling in the converter: `html2md/src/converter.rs` `recurse_children` and `html2md/src/elements/inline.rs` `convert_inline_content_impl` push text nodes as they are, except that text at a line start is `trim_start()`ed (SIT-027) and whitespace-only nodes in `recurse_children` become one space. Whitespace runs inside text (newline + indentation from the source HTML) are not collapsed. `headings.rs` writes `# ` + inline content + `\n\n`; `inline.rs` `convert_link` writes `[` + content + `](url)` without trimming and also for empty content; `convert_strong`/`convert_emphasis` write markers around content without moving edge spaces out. `blocks.rs` already avoids a space right after an opening `[`, `*`, `~`, `_`, `` ` `` for block breaks inside one-line constructs. `utils.rs` `normalize_output` trims trailing spaces per line and collapses blank lines.
4. Raw newlines inside text are not needed for line breaks any more: since SIT-027 the dump writes `\n` of pre-wrap text as `<br>` for the extractor (`newlines_as_br`), and `pre`, inline `code` and table cells are converted from their own text by `code.rs` / `tables.rs`, not by the two functions above.
5. rs-trafilatura drops `<time>` with its content (`src/extractor/tags.rs:100`, manually cleaned tags). On Reddit every comment's permalink is `<a href=".../comment/<id>/"><faceplate-timeago><time>10mo ago</time></faceplate-timeago></a>`, so it reaches the converter as an empty link. The avatar link `<a href="/user/<name>/"><img></a>` is empty too because images are off by default.
6. Re-measured on 2026-12-06 with the current `dist/snitchmd` (built from the SIT-027 state, commit 5560810) and the repo `rules.json`, check URL: rc 0, `quality=0.75`, 2884 chars. Defects in the output:
   - `#\n    Breaking Down Tool for TikTok` (heading split; the indented line becomes an indented code block in CommonMark);
   - flair link `[\n\n      Support\n  ](/r/DigitalMarketing/?f=...)`, author links `[\n\n\n    AutoModerator\n\n    ](...)`, permalinks `[  ](.../comment/o4eia4q/)`, avatar links `[](.../user/ZebWang/)`;
   - promoted video ad between post and comments: `[ adobe](/user/adobe/)`, `•`, `0:00        0:00 / 0:00` (element `shreddit-comments-page-ad`, its `alb.reddit.com` link is already removed);
   - post score `1` (from `rpl-action-bar` in `shreddit-post`);
   - `Sort by:`, `Open comment sort options` (`shreddit-comments-sort-dropdown`), `#\n            Comments Section` (visually hidden `<h1>` in `section[aria-label="Comments"]`);
   - per comment: `Vote` and score (`shreddit-comment-action-row`), `•` separators (`aria-hidden="true"` spans in `[slot="commentMeta"]`), `Moderator Announcement [Read More »](#)` teaser (`shreddit-mod-comment > faceplate-tracker`; the full mod text is in a sibling hidden span and is extracted);
   - `*I am a bot ... Please *[*contact the moderators*](...)* if you have ...*`: emphasis with a space before the closing `*`, so CommonMark does not parse it as emphasis.
   - `final_url` in `--json` keeps Reddit's JS-challenge query (`?solution=...&js_challenge=1&jsc_token=...`).
   Post body paragraphs are already clean (`<p>` text starts at a line start and is trimmed).
7. Two more post pages fetched (archived post `r/shopify/comments/1ajj5ic`, post with a comment-page ad `r/shopify/comments/1nlrlzr`) show the same defects plus `Archived post. New comments cannot be posted and votes cannot be cast.` (`[slot="post-archived-banner"]` in `shreddit-post`). The motherlode corpus (31 Reddit post snapshots, Markdown only) lists the same noise families: sort widget, `Comments Section`, video timer, empty author links, archive banner, ads in the comment list, flattened lists.
8. Offline emulation (cheerio removes the selectors below from the saved rendered HTML, then a scratch harness calls `trafilatura_markdown` from the current source; on the unmodified saved HTML the harness output is byte-identical to the live output) removes all page-chrome items of fact 6/7 on all three pages; the whitespace, empty-link and emphasis defects remain, as expected.
9. Tests that exist: `tests/rules.bats` (live; `reddit feed waits for second batch and drops ad links` counts ≥10 unique `/r/programming/comments/` links; `reddit post returns comments and drops ad links` on the LGOLED post checks post text, counts ≥15 unique `/comments/1wv889y/comment/` links, and absence of `alb.reddit.com`); converter unit tests in the vendored crate (`cargo test -p quick_html2md@0.2.1`, 91 + 4 doc); Zig tests `just test` (2464), including the SIT-027 fixture test `fetch: a site rule and the extractor turn a job card into valid Markdown`.

## Part 2. The plan

### A. Engine: HTML whitespace and empty inline constructs in the vendored converter (applies to every HTML-path page)

Files: `3rdparty/lightpanda/src/rust/html2md/src/converter.rs`, `src/elements/inline.rs`, `src/elements/headings.rs` (and their test modules); written back with `just patch`.

A1. Collapse whitespace in text nodes as CSS `white-space: normal` does: in `recurse_children` and `convert_inline_content_impl`, every run of ASCII whitespace (space, tab, CR, LF, FF) becomes one space; the space is not written when the output already ends with a space or a newline (so line-start trimming stays), and not right after an opening `[`, `**`, `*`, `~~`. One shared helper for both text paths (they already duplicate the line-start logic).
A2. Inline wrappers (`a`, `strong`/`b`, `em`/`i`, `del`/`s`/`strike`): trailing spaces of the converted content are moved after the closing marker (`**a **b` → `**a** b`), so emphasis and link text are valid CommonMark. Headings: trailing spaces before the final `\n\n` are dropped.
A3. A link whose converted text is empty (after A1/A2) writes nothing: no `[](url)`. This happens for avatar links with images off and for Reddit permalinks whose `<time>` rs-trafilatura removed. A link that holds an image when `include_images` is on is not empty and stays.
A4. Converter unit tests: heading with indented text on its own line → `# Title`; link with newline-indented text → `[Support](/r/x/)`; text node with an inner newline + indentation in a paragraph stays one line; `<em>a </em><a><em>b</em></a><em> c</em>` parses as emphasis (assert the string); empty `<a href>` and `<a href> </a>` write nothing; `<a href><img></a>` with images on keeps `![...](...)` inside the link.

### B. Site rule: Reddit post page chrome

File: `rules.json`, the existing `/r/*/comments/` rule, `remove` list extended (alb link removal stays):
- `shreddit-comments-page-ad` (promoted post between post and comments, also listed in the comment area);
- `rpl-action-bar` (post vote/comment/share bar with the score);
- `[slot="post-archived-banner"]`;
- `shreddit-comments-sort-dropdown`;
- `section[aria-label="Comments"] > h1` (visually hidden "Comments Section");
- `shreddit-comment-action-row` (Vote, score, Reply, Share per comment);
- `shreddit-mod-comment > faceplate-tracker` (the "Moderator Announcement / Read More »" teaser; the full text stays);
- `[slot="commentMeta"] [aria-hidden="true"]` (`•` separators).
No `content` selector: rs-trafilatura already drops the subreddit sidebar, the right-rail related posts and the header on all three pages. The feed rule `/r/*/` is not changed.

Kept as post/comment content: title (H1), flair link, body, author link and badges (`OP`, `MOD`, `Stickied comment`), comment text, "Comment removed by moderator" notices.

### C. Tests

- Converter unit tests from A4 (vendored crate).
- `tests/rules.bats`: new live test for the check URL: output starts with `# Breaking Down Tool for TikTok` on one line, contains the first post paragraph and the OP comment text, and does not contain `Sort by`, `Open comment sort options`, `Comments Section`, `0:00`, `Read More`, a line equal to `Vote`, `[](`, `[ ` .
- Existing `reddit post returns comments and drops ad links` (SIT-025): its comment count currently counts permalinks `/comments/1wv889y/comment/`, which A3 removes. Change the count to unique comment author links (`/user/<name>/`) or to known comment text fragments; the threshold stays near the 25 SSR comments SIT-025 recorded. Feed test unchanged.

### D. Behaviour checks

- Build with `just dev`; use `dist/snitchmd` (rm + copy again if macOS kills it with rc 137); rules from a temp `XDG_CONFIG_HOME` holding the edited `rules.json`.
- Validity: parse each Reddit output with markdown-it in CommonMark mode (scratch script) and assert: exactly one `h1` equal to the post title; no `code_block`/`fence` tokens unless the source post/comment has `<pre>`/`<code>`; no `link_open` immediately followed by `link_close`; no text token that contains `**` or starts with `#`/`*` + space (failed constructs); emphasis tokens present for the AutoModerator footer. Negative strings as in C; positive: every post paragraph of the source, and every comment body found in the HTML (`[slot="comment"]` text) appears in the output.
- Pages (Reddit live fetches, budget ≤ 9 in total, 3 already used in planning): the check URL; `r/shopify/comments/1ajj5ic` (archived); `r/shopify/comments/1nlrlzr` (ad, removed comment, AutoModerator); the SIT-025 LGOLED post; `r/programming/` feed through `just test-rules`. Iteration happens offline on the saved HTML with the scratch harness; live runs only for the final binary.
- Engine regression: same saved HTML of the SIT-027 reference pages (Wikipedia Web_scraping, Stack Overflow 11227809, GitHub lightpanda-io/browser, paulgraham greatwork, MDN User-Agent) plus the Upwork check page through the harness built from the current source (baseline) and from the edited source; review every diff line; then one live run of the five pages with the final binary. Expected diffs: only whitespace collapse inside lines, removed empty links, spaces moved out of emphasis/link markers.
- Test commands: `cargo test -p quick_html2md@0.2.1`, `just test`, `just test-rules`.

### E. Out of scope (reported, not changed)

- `final_url` JS-challenge query parameters: `final_url` is not part of the Markdown output named in the DoD.
- Comment nesting (replies are output flat, in document order), and comment timestamps (removed by rs-trafilatura's `<time>` cleaning).
- Comments that Reddit loads lazily ("more replies"), as in SIT-025.

## Part 3. Assumptions (author's, not verified project facts)

1. Removing empty links (A3) is acceptable product behaviour: an empty link renders as nothing in any Markdown viewer, so a reader loses no visible text; the per-comment permalink is lost as a consequence. Alternative considered: keep `[](url)` (valid but unclean) or write the bare URL as an autolink (adds a URL line per avatar and per comment).
2. Reddit's custom element names (`shreddit-comments-page-ad`, `shreddit-comment-action-row`, `rpl-action-bar`, slot names) are stable across subreddits and post types; checked on 3 live pages plus the tag lists, not on video/gallery/link posts.
3. Collapsing whitespace inside text nodes changes no meaning anywhere else, because every place where source newlines matter (pre, pre-wrap, code, table cells) is handled before or outside these two text paths (fact 4).
4. Whether the "Comments Section" heading should rather stay as a separator between post and comments: assumed no, as it is a visually hidden accessibility label and would be a second H1.
