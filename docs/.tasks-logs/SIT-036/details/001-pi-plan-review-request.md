# Plan review request: SIT-036 (Shopify Community threads)

You are reviewing an implementation plan before any code is written. Read-only. Project root: the current directory (snitchmd). Answer with: verdict (`approve` / `revise` / `reject`), then findings labelled P0 (blocks), P1 (must fix before coding), P2 (should fix), each with a concrete fix. Also answer the product questions at the end with your recommendation.

Task (from `docs/sites.md`):

> - [ ] SIT-036 Return clean valid Markdown for Shopify Community threads
> Shopify Community threads (`community.shopify.com/t/<slug>/<id>`) return only the discussion as clean valid Markdown.
> DoD: `snitchmd <url>` on these pages returns only the main content as valid Markdown. Check on:
> - `https://community.shopify.com/t/image-alt-text-bulk-editing/416660`
> - `https://community.shopify.com/t/best-app-for-bulk-uploading-resizing-images/54918`

Batch constraints (worker brief `docs/.tasks-logs/claude-do-brief.md`): no overfit to one page, the fix must hold for the URL class; smallest complete change; engine changes allowed when general, written back with `just patch`; dependency files only via package managers; live fetches per domain under 10 per task; changing a `fetch` default for all sites is not approved (per-rule fields are the way); the `apps.shopify.com` rule (SIT-029) must not be affected. Supervisor note for this task: keep the discussion (first post and replies, each with its author), drop the rest; if no existing route gives a clean discussion, name the generic engine change and keep it small.

## Part 1. Existing code facts (verified)

- Default mode sends `Accept: text/markdown,...` (`acceptsMarkdown()` in `3rdparty/lightpanda/src/lightpanda.zig`). A matching rule with `waitFor`, `content`, `remove`, `stylesheets` or `pageType` turns that off (`RuleOpts.any()`); `removeSections` does not.
- Served Markdown is written as is, minus `removeSections` (`src/browser/trafilatura.zig` served branch → FFI `trafilatura_remove_sections` → `src/rust/trafilatura/src/sections.rs`). `sections.rs` parses with pulldown-cmark, collects top-level headings (depth 0) with source offsets, takes entries in order (each at its first top-level heading after the previous match), cuts each section from its heading to the next top-level heading of the same or higher level, or the end; kept text is cut from the source, never re-serialized; blank-line hygiene at cut boundaries; `None` when nothing matched (text used unchanged).
- Rule lookup `site_rules.match`: host equal ignoring `www.` (so a `community.shopify.com` rule never matches `apps.shopify.com`), path prefix by segments, `exactPath: true` requires exactly the pattern's segments. Unknown fields are ignored by older binaries.
- `--include-images` sets `extract.include_images` (rs-trafilatura option, HTML path only). Served Markdown passes images through regardless.
- Test HTTP server route `/markdown-actor` serves a fixture as `text/markdown` when asked, HTML otherwise; test `fetch: the shipped apify rule cuts platform sections from served Markdown only` in `src/lightpanda.zig` uses it.

## Part 2. Measurements (`dist/snitchmd` built after the last engine change; repo rules via a scratch `XDG_CONFIG_HOME`)

community.shopify.com fetches so far: 3 (two default path, one HTML path).

Default path (what `snitchmd <url>` returns today): Discourse answers with its own Markdown, `title="" quality=null`. alt-text thread 19400 chars (16 posts), bulk-images thread 4582 chars (3 posts). Both byte-identical (except the trailing newline) to the corpus snapshots in `.local/motherlode/`. Structure, same on all 16 `community.shopify.com/t/...` corpus pages and on the one `community.shopify.dev` page (also Discourse):

```
# <topic title>

**URL:** <https://community.shopify.com/t/<slug>/<id>>\
**Category:** <name>\
**Tags:** <tags>\                      (optional)
**Created:** [<date>](<url> "<iso>")\
**Posts on this page:** <n>\
**Page:** 1                            (single-post view: **Showing post:** 1)

## AI-generated summary                 (optional; 11 of 16 corpus pages)

<AI summary paragraphs / lists>

<div class="post-metadata">

**Author:** ![<name>](<avatar png>) [@<name>](https://community.shopify.com/u/<name>)\
**Post date:** [<date>](<post url> "<iso>")

</div>

<post body, the author's own Markdown: paragraphs, lists, code, images, headings>

---

<div class="post-metadata">
...next post...
```

- Valid CommonMark (markdown-it). Junk: (J1) the topic metadata paragraph (URL, category, tags, created, posts on this page, page); (J2) the `## AI-generated summary` section (generated text, not a post); (J3) the `<div class="post-metadata">` and `</div>` HTML blocks around every author line (raw HTML, 16 pairs on the alt-text page); (J4) the avatar image in every author line. Nothing of the discussion is missing: 16 of 16 and 3 of 3 posts, each with `**Author:**` and `**Post date:**`. The last post of the alt-text page ends with `free):`; the HTML view of the same post ends the same way, so that is the post itself.
- A user post can contain its own H1 (alt-text post 14 starts with `# If you want full control over what goes into`).
- Single-post URLs `/t/<slug>/<id>/<n>` (3 corpus pages) answer one post plus a footer `---` / `_[View the full topic](…)._`. Long threads: the header says `Page: 1`; no corpus page has more than 16 posts, so the paging of long threads was not observed.

HTML path, alt-text page (forced with `--wait-selector body --html-output`, no rule): 1132 chars, `quality=0.75`, `page_type=forum`: only the last post. Offline (saved HTML, cheerio rule emulation, the production `trafilatura_markdown` harness; the harness reproduces the live output):
- `content: .post-stream`, forum profile: still only the last post (1148 bytes). With `pageType` article (or any other non-forum type): all 16 posts (14814 bytes), but no topic title (outside `.post-stream`), plus chrome per post: an sr-only `## post by <name> on <relative date>` heading, group badge links (`[Merchant](/g/merchant)`), relative date links (`[5d](…)`, `[May 14](…)`, no year), "N months later" gap lines, `read 5 min`, topic-map reply counts, "replying to post #2" author lines.
- Adding the removals for that chrome (`.topic-avatar`, `.user-title`, `.post-infos`, `.post-menu-area`, `.small-action`, …, with `content: .post-stream` or `#main-outlet`, article profile) throws rs-trafilatura into a fallback: posts come out in a shuffled order, each flattened into one paragraph (lists, links and code lost; 8712 / 9577 bytes).
- Conclusion: the HTML route needs a JS-rendered Ember app, loses absolute dates and the title, and the extractor is unstable on it. The served Markdown carries every post verbatim with absolute dates. The plan keeps the served Markdown.

Route 2 with the existing field only: `removeSections: ["## AI-generated summary"]` cuts to the next top-level heading of level ≤ 2 or the end. On the alt-text page that is post 14's own H1, so posts 1-13 would be cut; on pages without a post heading, every post would be cut. Not usable as is. J1, J3 and J4 have no heading, so `removeSections` cannot reach them.

Offline prototype (`markdown-it` top-level blocks; scratch `tools/disc.ts`): summary section ends at the next top-level HTML block; top-level blocks whose first line starts with `**URL:** `, `<div class="post-metadata">` or `</div>` cut; avatar image before the author link cut. Results: alt-text 19401 → 15768 bytes, bulk-images 4583 → 2931. On the 16 corpus pages: no HTML block, no `AI-generated summary`, no `**URL:**` left; `**Author:**` paragraphs equal the `post-metadata` count on every page (1-16). Images left: post content screenshots on 6 pages (e.g. `![EasifyApps_3-1714708078796.png](…)`) and one image-only link `[![](…jpeg "…")](https://www.youtube.com/…)`.

Effect on apify of the planned section-end change: in the 37 apify corpus pages no removed platform section contains a top-level HTML block (checked with markdown-it), so the apify cut is unchanged on all of them.

## Part 3. The plan

Approach: keep Discourse's served Markdown and extend the served-Markdown cuts with two small generic pieces plus one change to `removeSections`. All three act only on Markdown the server sent and keep the Markdown request on, like `removeSections`. No Discourse- or Shopify-specific code.

Engine (Lightpanda tree, written back with `just patch`):
1. `sections.rs` `remove_sections`: a section also ends at the next top-level HTML block (a raw HTML block marks a template boundary the server put in; Markdown text under a heading never produces one at depth 0 unless the author wrote raw HTML). Doc and test updated.
2. New rule field `removeBlocks: [string]`: every top-level block (depth 0 in the pulldown-cmark event stream: paragraph, HTML block, heading, list, quote, code block, thematic break) whose first source line starts with an entry is cut, every occurrence. Blocks inside lists or quotes and lines inside code or HTML blocks never match. Validation: entry non-empty, one line. Cuts use the same boundary hygiene as sections. Implemented next to `remove_sections` in `sections.rs` (one function taking both lists, one cut pass; FFI `trafilatura_remove_sections` gets a second slice array).
3. New rule field `removeImages: true`: every inline image in served Markdown is cut (pulldown-cmark `Tag::Image` source range); a link whose whole text is images is cut with them; one space left over between two inline items is not doubled. `--include-images` wins over it (cut skipped). Acts on served Markdown only.
4. `site_rules.zig` (parse, validate), `lightpanda.zig` (`RuleOpts.remove_blocks`, `remove_images`, both left out of `any()`, copied in `applySiteRule`), `trafilatura.zig` (served branch runs the cut when any of the three is set; result path and direct-writer path, before `--dump-max-bytes` truncation, as for `removeSections`).
5. `rules.json`:
   ```json
   {"host": "community.shopify.com", "path": "/t/*/*/", "exactPath": true,
    "removeSections": ["## AI-generated summary"],
    "removeBlocks": ["**URL:** ", "<div class=\"post-metadata\">", "</div>"],
    "removeImages": true}
   ```
   `exactPath` keeps single-post URLs `/t/<slug>/<id>/<n>` out (different layout, see product question 3).
6. `docs/design.md`: rule field list and the pass-through paragraph describe `removeBlocks`, `removeImages` and the new section end.

Expected output shape (alt-text page): `# Image alt text bulk editing`, then per post `**Author:** [@Curinom](https://community.shopify.com/u/Curinom)\` / `**Post date:** [May 28, 2025, 4:42pm UTC](… "…")`, the post body verbatim, `---` between posts.

Tests:
- Rust `sections.rs`: section ends at a top-level HTML block (and not at an HTML block inside a list or quote, nor at `<div>` inside a fence); a section with a user H1 after the HTML block keeps the H1 and what follows; `removeBlocks` prefix matches every top-level occurrence, never inside a list item, quote, fence, indented code or a multi-line HTML block's later lines; boundary hygiene (no paragraph joined to a following setext heading, CRLF); images cut (plain, with title, reference-style, image-only link, image inside link text with other text keeps the link and its text), text around kept byte-identical; no match → `None`.
- Zig `site_rules`: parse/validate `removeBlocks` (empty entry, two-line entry rejected) and `removeImages`; shipped-rules test: the community rule matches `/t/slug/123`, not `/t/slug/123/4`, and `apps.shopify.com` still matches its own rule (no community fields).
- Zig fetch test with a new test route serving an invented Discourse-shaped fixture (`text/markdown` when asked, HTML otherwise): summary section, a post with its own H1, a post with a list holding `</div>` text in a fence, an image-only link, a post whose body starts with `**URL:**` inside a list (kept). Full expected Markdown asserted on the result path and the direct path; `quality == null`; `--dump-max-bytes` cut after the removal; `--include-images` keeps images; HTML answer unaffected; the apify fixture test unchanged.
- `tests/rules.bats`: live test `shopify community thread returns the discussion as clean Markdown` on check URL 2: first line the H1, `**Author:** [@` lines equal `**Post date:**` lines and ≥ 2, no `<div`, `</div>`, `AI-generated summary`, `**URL:**`, `![`.
- Controls: each rule entry disabled in a jq copy of `rules.json` → fixture test fails; HTML-block section end disabled → fixture test fails.

Behaviour checks (step 3):
- Both check URLs with the rebuilt `dist/snitchmd` and repo rules: output equals the step-1 default output with the planned cuts (offline production cut via a scratch crate calling the FFI, as in SIT-035; diff limited to the removed ranges and live changes of the thread).
- Validity with markdown-it (CommonMark, HTML on): first block H1 = topic title; 0 `html_block`, 0 `image` tokens; no heading `AI-generated summary`; fence and list tokens of the output equal those of the source outside the removed ranges; each post's author paragraph is followed by its body; number of author paragraphs = number of `post-metadata` blocks in the source; 0 source lines outside the cut ranges missing (cut lines are only J1-J4).
- Corpus: production cut on the 16 community corpus pages and the 37 apify corpus pages (apify byte-identical to the SIT-035 output).
- Fetch budget: 3 used; step 3 needs 2 (one acceptance fetch, one bats run through a tee wrapper). Total 5.

Not covered: single-post URLs `/t/<slug>/<id>/<n>` (if not taken in, product question 3); posts beyond the first served page of very long threads; other Discourse hosts (`community.shopify.dev`) — the same rule body would work there but no rule is added.

## Part 4. Author assumptions (not verified facts)

- The served Markdown is Discourse core's topic Markdown; the header fields, `## AI-generated summary` and the `post-metadata` wrapper are its template (same on 16/16 corpus pages and on `community.shopify.dev`).
- A top-level HTML block inside generated platform sections is rare enough that ending a section there under-cuts at worst (keeps junk) and never over-cuts.
- A post whose first top-level paragraph starts with `**URL:** ` is very unlikely; if it happens, that paragraph is lost. The prefix could be made safer by limiting `**URL:** ` to the first block after the first H1, at the cost of another rule concept.
- "The discussion" means the topic title, every post's author and date, and every post body. Topic metadata (category, tags, counts) and the AI summary are not the discussion.

## Product questions

1. Topic metadata paragraph (URL, category, tags, created, posts on this page, page): drop the whole paragraph? Recommendation: drop; the URL and counts are page chrome, the creation date equals the first post's date, category/tags are site navigation.
2. Images: drop all inline images for this rule (avatars and post screenshots), as the HTML path does without `--include-images`? Recommendation: yes; avatars are pure noise and screenshot alt texts are mostly file names (`EasifyApps_3-1714708078796.png`). The alternative (avatars only) has no generic form.
3. Single-post URLs `/t/<slug>/<id>/<n>`: different layout (one post, `Showing post:` header, `View the full topic` footer). Recommendation: out of scope (`exactPath`), named under "not covered".
