# Diff review request: SIT-028

Read-only code review. Project root: the current directory. Engine sources live in `3rdparty/lightpanda` (not in git of this repo; `patches/lightpanda.patch` is generated from them with `just patch`).

Scope: uncommitted changes on top of commit 4c12ce2. Files:
- `rules.json` (Reddit `/r/*/comments/` rule)
- `tests/rules.bats`
- `patches/lightpanda.patch` (generated), whose change relative to 4c12ce2 is exactly the engine diff below:
  - `3rdparty/lightpanda/src/rust/html2md/src/converter.rs`
  - `3rdparty/lightpanda/src/rust/html2md/src/elements/inline.rs`
  - `3rdparty/lightpanda/src/rust/html2md/src/elements/blocks.rs`
  - `3rdparty/lightpanda/src/rust/html2md/src/utils.rs`
  - `3rdparty/lightpanda/src/rust/html2md/src/lib.rs` (tests)
  - `3rdparty/lightpanda/src/lightpanda.zig` (test)
  - `3rdparty/lightpanda/src/browser/tests/snitchmd/reddit_post.html` (new fixture)

Task:

> - [ ] SIT-028 Return clean valid Markdown for Reddit post pages
>   Reddit post pages (`reddit.com/r/<sub>/comments/<id>/<slug>/`) return only the post and its comments as clean valid Markdown.
>
>   DoD: `snitchmd <url>` on these pages returns only the main content as valid Markdown. Check on:
>   - `https://www.reddit.com/r/DigitalMarketing/comments/1qzyxik/breaking_down_tool_for_tiktok/`

Approved plan and supervisor decisions (summary): engine fix in the vendored quick_html2md (collapse HTML whitespace in text nodes; move edge spaces outside link/emphasis markers; a link without text writes nothing; links holding an image stay), plus Reddit page chrome removal in `rules.json`. Whitespace collapse must not touch `pre`/`code` or the SIT-027 pre-wrap hard breaks (`<br>` carriers written by the dump). Each comment must show its author next to its text. `final_url`, comment nesting, timestamps and lazy comments are out of scope. During implementation one more defect was found and fixed: a text line of only dashes (`-----`) became a thematic break; it is now escaped.

Checks already run: `cargo test -p quick_html2md@0.2.1` 96 + 4 pass; `just test` 2465/2465; `just test-rules` 12 pass, 4 skipped; A/B regression of the converter on saved HTML of Wikipedia, Stack Overflow, GitHub README, paulgraham, MDN, Upwork job (only whitespace joins, removed empty links, spaces moved out of emphasis; markdown-it structure unchanged except 3 false code blocks and 1 false list item gone); a markdown-it based source-aware check on 4 Reddit pages.

Answer format: verdict (`approve` / `revise`), then numbered findings with severity P0 (wrong output or crash), P1 (must fix), P2 (should consider), P3 (nit). Each: file and lines, what is wrong, a concrete input that shows it where possible, and the fix.

## Repo diff

```diff
diff --git a/rules.json b/rules.json
index 2a90422..159fded 100644
--- a/rules.json
+++ b/rules.json
@@ -4,7 +4,17 @@
     {
       "host": "reddit.com",
       "path": "/r/*/comments/",
-      "remove": ["a[href^=\"https://alb.reddit.com/\"]"]
+      "remove": [
+        "a[href^=\"https://alb.reddit.com/\"]",
+        "shreddit-comments-page-ad",
+        "rpl-action-bar",
+        "[slot=\"post-archived-banner\"]",
+        "shreddit-comments-sort-dropdown",
+        "section[aria-label=\"Comments\"] > h1",
+        "shreddit-comment-action-row",
+        "shreddit-mod-comment > faceplate-tracker",
+        "span[aria-hidden=\"true\"]"
+      ]
     },
     {
       "host": "reddit.com",
diff --git a/tests/rules.bats b/tests/rules.bats
index fc5f23e..7d4dfe1 100644
--- a/tests/rules.bats
+++ b/tests/rules.bats
@@ -30,11 +30,23 @@ fetch_with_rules() {
 @test "reddit post returns comments and drops ad links" {
   fetch_with_rules "https://www.reddit.com/r/LGOLED/comments/1wv889y/lg_c2_webos_26_root_glasshouse_installation/"
   [[ "$output" == *"I managed to root my C2 today"* ]]
-  comments="$({ grep -o '/comments/1wv889y/comment/[^ )]*' <<<"$output" || true; } | sort -u | wc -l)"
-  [ "$comments" -ge 15 ]
+  [[ "$output" == *"What’s the benefit besides removing ads on YouTube?"* ]]
+  [[ "$output" == *"Don't do it if you are 5. You'll brick the TV."* ]]
+  [[ "$output" == *"Worked on my C5, version 43.12.73."* ]]
+  [[ "$output" == *"Root it and block all OTA updates."* ]]
   [[ "$output" != *"alb.reddit.com"* ]]
 }
 
+@test "reddit post returns only the post and comments as clean Markdown" {
+  fetch_with_rules "https://www.reddit.com/r/DigitalMarketing/comments/1qzyxik/breaking_down_tool_for_tiktok/"
+  [[ "$output" == $'# Breaking Down Tool for TikTok\n\n'* ]]
+  [[ "$output" == *$'\n\nI discovered that manually searching for influencers'* ]]
+  [[ "$output" == *$'[ZebWang](https://www.reddit.com/user/ZebWang/)\n\nOP\n\nDoes anyone have any additional thoughts'* ]]
+  for chrome in "Sort by" "Open comment sort options" "Comments Section" "0:00" "Read More" "Vote" "•" "[](" "[ "; do
+    [[ "$output" != *"$chrome"* ]]
+  done
+}
+
 @test "x profile returns bio, pinned post, and recent posts" {
   fetch_with_rules "https://x.com/can1357"
   [[ "$output" == *"I break software for a living"* ]]
```

## Engine diff (vs the SIT-027 state of the patch)

```diff
--- a/src/rust/html2md/src/converter.rs
+++ b/src/rust/html2md/src/converter.rs
@@ -129,25 +129,7 @@
     if let Some(node) = sel.nodes().first() {
         for child in node.children() {
             if child.is_text() {
-                let text = child.text();
-                if text.trim().is_empty() {
-                    // Whitespace-only text node: emit at most a single space separator
-                    if !output.ends_with(' ') && !output.ends_with('\n') {
-                        output.push(' ');
-                    }
-                    continue;
-                }
-                // snitchmd: a list item's continuation line starts after its indent.
-                let line_start = output.is_empty()
-                    || output.trim_end_matches(' ').ends_with('\n');
-                // snitchmd: HTML collapses whitespace at a line start (after <br> or
-                // a block); kept, a newline there would end the paragraph.
-                let text = if line_start { text.trim_start() } else { &text };
-                if options.escape_special_chars {
-                    output.push_str(&escape_markdown_text(text, line_start));
-                } else {
-                    output.push_str(text);
-                }
+                push_text(output, &child.text(), options);
             } else if child.is_element() {
                 let child_sel = Selection::from(child);
                 convert_node(&child_sel, output, options, depth);
@@ -155,3 +137,28 @@
         }
     }
 }
+
+/// snitchmd: writes a text node the way HTML renders it (`white-space: normal`):
+/// each whitespace run is one space, and none at a line start or after a space.
+/// Source newlines and indentation kept as is split headings and links and turn
+/// lines into code blocks. Newlines that matter reach here as `<br>`; `pre`,
+/// inline `code` and table cells are converted from their own text.
+pub(crate) fn push_text(output: &mut String, text: &str, options: &MarkdownOptions) {
+    if text.starts_with(|c: char| c.is_ascii_whitespace()) {
+        blocks::push_space(output);
+    }
+    let words = text.split_ascii_whitespace().collect::<Vec<_>>().join(" ");
+    if words.is_empty() {
+        return;
+    }
+    // A list item's continuation line starts after its indent.
+    let line_start = output.is_empty() || output.trim_end_matches(' ').ends_with('\n');
+    if options.escape_special_chars {
+        output.push_str(&escape_markdown_text(&words, line_start));
+    } else {
+        output.push_str(&words);
+    }
+    if text.ends_with(|c: char| c.is_ascii_whitespace()) {
+        output.push(' ');
+    }
+}
--- a/src/rust/html2md/src/elements/inline.rs
+++ b/src/rust/html2md/src/elements/inline.rs
@@ -2,9 +2,9 @@
 
 use dom_query::Selection;
 
-use crate::converter::convert_node;
+use crate::converter::{convert_node, push_text};
 use crate::options::MarkdownOptions;
-use crate::utils::{escape_markdown_text, escape_url, get_tag_name, resolve_url};
+use crate::utils::{escape_url, get_tag_name, resolve_url};
 
 /// Convert inline content within an element.
 pub(crate) fn convert_inline_content(
@@ -28,21 +28,7 @@
     if let Some(node) = sel.nodes().first() {
         for child in node.children() {
             if child.is_text() {
-                // Check if we're at true line start in the output buffer.
-                // Inside headings (### ), blockquotes (> ), etc., the line
-                // already has a prefix so positional escaping is unnecessary.
-                // snitchmd: a list item's continuation line starts after its indent.
-                let line_start = output.is_empty()
-                    || output.trim_end_matches(' ').ends_with('\n');
-                let text = child.text();
-                // snitchmd: HTML collapses whitespace at a line start (after <br> or
-                // a block); kept, a newline there would end the paragraph.
-                let text = if line_start { text.trim_start() } else { &text };
-                if options.escape_special_chars {
-                    output.push_str(&escape_markdown_text(text, line_start));
-                } else {
-                    output.push_str(text);
-                }
+                push_text(output, &child.text(), options);
             } else if child.is_element() {
                 let child_sel = Selection::from(child);
                 let tag = get_tag_name(&child_sel);
@@ -59,45 +45,23 @@
 }
 
 /// Convert strong/bold element.
-/// Returns false if the element is empty and should be skipped.
 pub(crate) fn convert_strong(
     sel: &Selection,
     output: &mut String,
     options: &MarkdownOptions,
     depth: usize,
 ) {
-    let start_len = output.len();
-    output.push_str("**");
-    let content_start = output.len();
-    convert_inline_content(sel, output, options, depth);
-
-    // If no content was added, remove the opening marker
-    if output.len() == content_start {
-        output.truncate(start_len);
-    } else {
-        output.push_str("**");
-    }
+    convert_wrapped(sel, output, options, depth, "**", "**");
 }
 
 /// Convert emphasis/italic element.
-/// Returns false if the element is empty and should be skipped.
 pub(crate) fn convert_emphasis(
     sel: &Selection,
     output: &mut String,
     options: &MarkdownOptions,
     depth: usize,
 ) {
-    let start_len = output.len();
-    output.push('*');
-    let content_start = output.len();
-    convert_inline_content(sel, output, options, depth);
-
-    // If no content was added, remove the opening marker
-    if output.len() == content_start {
-        output.truncate(start_len);
-    } else {
-        output.push('*');
-    }
+    convert_wrapped(sel, output, options, depth, "*", "*");
 }
 
 /// Convert strikethrough element (<del>, <s>, <strike>).
@@ -107,22 +71,14 @@
     options: &MarkdownOptions,
     depth: usize,
 ) {
-    let start_len = output.len();
-    output.push_str("~~");
-    let content_start = output.len();
-    convert_inline_content(sel, output, options, depth);
-
-    // If no content was added, remove the opening marker
-    if output.len() == content_start {
-        output.truncate(start_len);
-    } else {
-        output.push_str("~~");
-    }
+    convert_wrapped(sel, output, options, depth, "~~", "~~");
 }
 
 /// Convert link element.
 /// If href is missing or empty, outputs just the link text.
 /// Resolves relative URLs against base_url if configured.
+/// snitchmd: a link without text (an avatar with images off, a timestamp the
+/// extractor removed) is written as nothing; `[](url)` shows nothing either.
 pub(crate) fn convert_link(
     sel: &Selection,
     output: &mut String,
@@ -139,12 +95,40 @@
 
     // Resolve URL against base if configured
     let resolved_url = resolve_url(&href, options);
+    let close = format!("]({})", escape_url(&resolved_url));
+    convert_wrapped(sel, output, options, depth, "[", &close);
+}
 
-    output.push('[');
+/// snitchmd: writes the element's content between `open` and `close`, or nothing
+/// when it has none. Spaces at the content's edges go outside the markers: inside,
+/// `*a *` is no emphasis in CommonMark, and dropping them would glue words.
+fn convert_wrapped(
+    sel: &Selection,
+    output: &mut String,
+    options: &MarkdownOptions,
+    depth: usize,
+    open: &str,
+    close: &str,
+) {
+    let start = output.len();
+    output.push_str(open);
     convert_inline_content(sel, output, options, depth);
-    output.push_str("](");
-    output.push_str(&escape_url(&resolved_url));
-    output.push(')');
+    let content = output.split_off(start + open.len());
+    output.truncate(start);
+
+    let inner = content.trim_matches(' ');
+    if content.starts_with(' ') || inner.is_empty() && !content.is_empty() {
+        super::blocks::push_space(output);
+    }
+    if inner.is_empty() {
+        return;
+    }
+    output.push_str(open);
+    output.push_str(inner);
+    output.push_str(close);
+    if content.ends_with(' ') {
+        output.push(' ');
+    }
 }
 
 /// Convert image element.
@@ -270,6 +254,7 @@
 #[cfg(test)]
 mod tests {
     use super::*;
+    use crate::utils::escape_markdown_text;
 
     #[test]
     fn test_count_max_consecutive_backticks() {
--- a/src/rust/html2md/src/elements/blocks.rs
+++ b/src/rust/html2md/src/elements/blocks.rs
@@ -129,7 +129,7 @@
     true
 }
 
-fn push_space(output: &mut String) {
+pub(crate) fn push_space(output: &mut String) {
     if !output.is_empty() && !output.ends_with([' ', '\n']) {
         output.push(' ');
     }
--- a/src/rust/html2md/src/utils.rs
+++ b/src/rust/html2md/src/utils.rs
@@ -153,6 +153,11 @@
                 result.push('\\');
                 result.push(c);
             }
+            // snitchmd: a line of dashes such as `-----` is a thematic break.
+            '-' if at_line_start && text[i..].split('\n').next().is_some_and(|l| l.trim_end().bytes().all(|b| b == b'-')) => {
+                result.push('\\');
+                result.push(c);
+            }
             // Digits at line start: track for ordered list detection
             '0'..='9' if at_line_start || only_digits_on_line => {
                 only_digits_on_line = true;
--- a/src/rust/html2md/src/lib.rs
+++ b/src/rust/html2md/src/lib.rs
@@ -874,4 +874,51 @@
         assert_eq!(escaped("<p>a\\</p><p>b</p>"), "a\\\\\n\nb\n");
         assert_eq!(escaped("<p>a\\<br>b</p>"), "a\\\\\\\nb\n");
     }
+
+    // ==================== snitchmd: HTML whitespace and empty inline constructs ====================
+
+    #[test]
+    fn test_source_whitespace_collapses_to_one_space() {
+        assert_eq!(html_to_markdown("<h1>\n    Title here \n  </h1>"), "# Title here\n");
+        assert_eq!(html_to_markdown("<a href=\"/r/x/\">\n\n      Support\n  </a>"), "[Support](/r/x/)\n");
+        assert_eq!(html_to_markdown("<p>one\n      two\t\tthree</p>"), "one two three\n");
+        assert_eq!(html_to_markdown("<div>a</div>\n    <div>\n      b\n    </div>"), "a\n\nb\n");
+        assert_eq!(html_to_markdown("<ul><li>\n  a\n  b\n</li></ul>"), "- a b\n");
+    }
+
+    #[test]
+    fn test_whitespace_does_not_touch_code_or_breaks() {
+        assert_eq!(html_to_markdown("<pre><code>a\n    b  c</code></pre>"), "```\na\n    b  c\n```\n");
+        assert_eq!(html_to_markdown("<p>x <code>a  b</code> y</p>"), "x `a  b` y\n");
+        assert_eq!(html_to_markdown("<p>a<br>\n    b<br>c</p>"), "a\\\nb\\\nc\n");
+    }
+
+    #[test]
+    fn test_edge_spaces_move_outside_markers() {
+        assert_eq!(html_to_markdown("<p>a<em> b </em>c</p>"), "a *b* c\n");
+        assert_eq!(html_to_markdown("<p>a<strong> </strong>b</p>"), "a b\n");
+        assert_eq!(html_to_markdown("<p>a<a href=\"u\"> b</a>c</p>"), "a [b](u)c\n");
+        assert_eq!(
+            html_to_markdown(r#"<p><em>I am a bot. Please </em><a href="/m"><em>contact us</em></a><em> if needed.</em></p>"#),
+            "*I am a bot. Please* [*contact us*](/m) *if needed.*\n"
+        );
+    }
+
+    #[test]
+    fn test_dash_line_is_not_a_thematic_break() {
+        assert_eq!(escaped("<p>a</p><p>-----</p><p>b</p>"), "a\n\n\\-----\n\nb\n");
+        assert_eq!(escaped("<p>a -----</p><p>-x</p>"), "a -----\n\n-x\n");
+    }
+
+    #[test]
+    fn test_link_without_text_is_dropped() {
+        assert_eq!(html_to_markdown(r#"<p>a <a href="/u/x"></a> b</p>"#), "a b\n");
+        assert_eq!(html_to_markdown(r#"<p>a<a href="/c/1">  </a>b</p>"#), "a b\n");
+        let no_images = MarkdownOptions::new().include_images(false);
+        assert_eq!(
+            html_to_markdown_with_options(r#"<p>a <a href="/u/x"><img src="p.png"></a> b</p>"#, &no_images),
+            "a b\n"
+        );
+        assert_eq!(html_to_markdown(r#"<a href="/u/x"><img src="p.png" alt="P"></a>"#), "[![P](p.png)](/u/x)\n");
+    }
 }
--- a/src/lightpanda.zig
+++ b/src/lightpanda.zig
@@ -1144,7 +1144,53 @@
         \\- **USA**\
         \\  Orlando
         \\- 1,078 hours
+        \\
+    , aw.written());
+}
+
+test "fetch: the shipped reddit rule and the extractor keep each comment with its author" {
+    const bytes = std.Io.Dir.cwd().readFileAlloc(io, "../../rules.json", testing.arena_allocator, .limited(1 << 20)) catch |err| switch (err) {
+        error.FileNotFound => return error.SkipZigTest,
+        else => return err,
+    };
+    const matched = site_rules.match(try site_rules.parse(testing.arena_allocator, bytes), "https://www.reddit.com/r/devtools/comments/abc/splitting/").?;
+    const rule: RuleOpts = .{ .content = matched.content, .remove = matched.remove };
+
+    var page = try testing.pageTest("snitchmd/reddit_post.html", .{});
+    defer page.close();
+    const frame = page.frame().?;
+    try removeMatching(frame, rule.remove);
+
+    var aw: std.Io.Writer.Allocating = .init(testing.arena_allocator);
+    try dumpContent(testing.test_app, .markdown, .{ .dump = .{}, .rule = rule }, frame, false, &aw.writer);
+    // Pre-wrap keeps its newline as a hard break; its repeated spaces and tab
+    // collapse, as a Markdown paragraph cannot carry them.
+    try testing.expectString(
+        \\# Splitting a monorepo build cache
+        \\
+        \\[Question](/r/devtools/?f=flair_name%3A%22Question%22)
         \\
+        \\We keep one remote build cache for twelve services and every deploy evicts the others.
+        \\
+        \\Has anyone split the cache per service, and did hit rates drop?
+        \\
+        \\[AutoModerator](https://www.reddit.com/user/AutoModerator/) MOD
+        \\
+        \\*I am a bot. Please* [*contact the moderators*](/message/compose/?to=/r/devtools) *if you have questions.*
+        \\
+        \\[alice](https://www.reddit.com/user/alice/)
+        \\
+        \\We split it per service last year and hit rates went up, not down.
+        \\
+        \\[bob](https://www.reddit.com/user/bob/) OP
+        \\
+        \\Which store do you use?\
+        \\Ours is S3 with a TTL.
+        \\
+        \\[alice](https://www.reddit.com/user/alice/)
+        \\
+        \\GCS, with a `max-age` of seven days per service bucket.
+        \\
     , aw.written());
 }
 
--- /dev/null
+++ b/src/browser/tests/snitchmd/reddit_post.html
@@ -0,0 +1,119 @@
+<!DOCTYPE html>
+<html>
+<head><title>Splitting a monorepo build cache : r/devtools</title>
+<style>.pre{white-space:pre-wrap}.hidden{display:none}</style></head>
+<body>
+  <header><a href="/">Reddit</a><a href="/login/">Log In</a></header>
+  <main id="main-content">
+    <shreddit-post id="t3_abc">
+      <h1 slot="title">
+        Splitting a monorepo build cache
+      </h1>
+      <div slot="post-flair"><a href="/r/devtools/?f=flair_name%3A%22Question%22">
+          <div>
+        Question
+      </div>
+        </a></div>
+      <div slot="text-body">
+        <p>
+          We keep one remote build cache for twelve services and every deploy evicts the others.
+        </p><p>
+          Has anyone split the cache per service, and did hit rates drop?
+        </p>
+      </div>
+      <div slot="post-archived-banner"><span>Archived post. New comments cannot be posted and votes cannot be cast.</span></div>
+      <rpl-action-bar><div aria-label="Actions available for this post"><span><faceplate-number number="42">42</faceplate-number></span><button>Share</button></div></rpl-action-bar>
+    </shreddit-post>
+    <shreddit-comments-page-ad class="promotedlink">
+      <a href="https://alb.reddit.com/cr?za=1">Try BuildBox</a>
+      <a href="/user/buildbox/">
+        buildbox</a> <span>•</span> <span>0:00</span><span> / 0:00</span>
+    </shreddit-comments-page-ad>
+    <comment-body-header>
+      <shreddit-comments-sort-dropdown><div slot="comment-sort"><span aria-hidden="true">
+        Sort by:
+      </span><div>Open comment sort options</div></div></shreddit-comments-sort-dropdown>
+    </comment-body-header>
+    <section aria-label="Comments">
+      <h1>
+        Comments Section
+      </h1>
+      <shreddit-comment-tree>
+        <shreddit-comment author="AutoModerator">
+          <details open><summary>
+            <div slot="commentAvatar"><a href="https://www.reddit.com/user/AutoModerator/"><img src="/avatar.png" alt=""></a></div>
+            <div slot="commentMeta">
+              <a href="https://www.reddit.com/user/AutoModerator/">
+                AutoModerator
+              </a>
+              <span>MOD</span> <span aria-hidden="true">•</span>
+              <a href="https://www.reddit.com/r/devtools/comments/abc/comment/c1/"><faceplate-timeago><time datetime="2026-01-01">1y ago</time></faceplate-timeago></a>
+            </div>
+          </summary>
+          <div slot="comment"><shreddit-mod-comment>
+            <faceplate-tracker><div>
+              Moderator Announcement
+              <a href="#">Read More »</a>
+            </div></faceplate-tracker>
+            <span class="hidden"><div><p><em>I am a bot. Please </em><a href="/message/compose/?to=/r/devtools"><em>contact the moderators</em></a><em> if you have questions.</em></p></div></span>
+          </shreddit-mod-comment></div>
+          <shreddit-comment-action-row><span>Vote</span><faceplate-number number="1">1</faceplate-number><button>Reply</button></shreddit-comment-action-row>
+          </details>
+        </shreddit-comment>
+        <shreddit-comment author="alice">
+          <details open><summary>
+            <div slot="commentAvatar"><a href="https://www.reddit.com/user/alice/"><img src="/avatar.png" alt=""></a></div>
+            <div slot="commentMeta">
+              <a href="https://www.reddit.com/user/alice/">
+                alice
+              </a>
+              <span aria-hidden="true">•</span>
+              <a href="https://www.reddit.com/r/devtools/comments/abc/comment/c2/"><faceplate-timeago><time datetime="2026-01-02">1y ago</time></faceplate-timeago></a>
+            </div>
+          </summary>
+          <div slot="comment"><p>
+            We split it per service last year and hit rates went up, not down.
+          </p></div>
+          <shreddit-comment-action-row><span>Vote</span><faceplate-number number="7">7</faceplate-number><button>Reply</button></shreddit-comment-action-row>
+          </details>
+        </shreddit-comment>
+        <shreddit-comment author="bob">
+          <details open><summary>
+            <div slot="commentAvatar"><a href="https://www.reddit.com/user/bob/"><img src="/avatar.png" alt=""></a></div>
+            <div slot="commentMeta">
+              <a href="https://www.reddit.com/user/bob/">
+                bob
+              </a>
+              <span>OP</span> <span aria-hidden="true">•</span>
+              <a href="https://www.reddit.com/r/devtools/comments/abc/comment/c3/"><faceplate-timeago><time datetime="2026-01-03">1y ago</time></faceplate-timeago></a>
+            </div>
+          </summary>
+          <div slot="comment"><p class="pre">Which store do you use?
+Ours is  S3	with a TTL.</p></div>
+          <shreddit-comment-action-row><span>Vote</span><faceplate-number number="2">2</faceplate-number><button>Reply</button></shreddit-comment-action-row>
+          </details>
+        </shreddit-comment>
+        <shreddit-comment author="alice">
+          <details open><summary>
+            <div slot="commentAvatar"><a href="https://www.reddit.com/user/alice/"><img src="/avatar.png" alt=""></a></div>
+            <div slot="commentMeta">
+              <a href="https://www.reddit.com/user/alice/">
+                alice
+              </a>
+              <span aria-hidden="true">•</span>
+              <a href="https://www.reddit.com/r/devtools/comments/abc/comment/c4/"><faceplate-timeago><time datetime="2026-01-04">1y ago</time></faceplate-timeago></a>
+            </div>
+          </summary>
+          <div slot="comment"><p>
+            GCS, with a <code>max-age</code> of seven days per service bucket.
+          </p></div>
+          <shreddit-comment-action-row><span>Vote</span><faceplate-number number="3">3</faceplate-number><button>Reply</button></shreddit-comment-action-row>
+          </details>
+        </shreddit-comment>
+      </shreddit-comment-tree>
+    </section>
+  </main>
+  <aside><h2>Related answers</h2><a href="/r/devtools/comments/zzz/other/">Another post</a></aside>
+  <footer>Reddit, Inc. © 2026</footer>
+</body>
+</html>
```
