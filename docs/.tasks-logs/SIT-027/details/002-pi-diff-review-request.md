# Diff review request: SIT-027 (snitchmd)

You are a read-only reviewer. Do not modify any file. Project root: `/Users/syabro/code/labs/snitchmd`.

## Scope

Uncommitted changes on top of commit `a325216` (branch master):
- `rules.json` (new upwork.com rule)
- `tests/rules.bats` (new live test)
- `patches/lightpanda.patch` (regenerated with `just patch`; it is the source of truth for the Lightpanda tree in `3rdparty/lightpanda`). The engine part of this task, as real files in `3rdparty/lightpanda`:
  - `src/rust/html2md/**` (new: quick_html2md 0.2.1 vendored from crates.io, then edited; `Cargo.toml` is the original `Cargo.toml.orig` byte for byte)
  - `src/rust/trafilatura/Cargo.toml`, `src/rust/Cargo.lock` (written by `cargo add quick_html2md --path ../html2md`, not by hand)
  - `src/rust/trafilatura/src/lib.rs`
  - `src/browser/dump.zig`, `src/browser/trafilatura.zig`, `src/lightpanda.zig`
  - `src/browser/tests/snitchmd/job_card.html` (new fixture)

Diffs of the engine files against their state before this task and of the vendored crate against the crates.io original are below. Read the full files for context.

Inspect every file listed above. Review for correctness bugs, regressions on other sites (the converter now runs for every HTML-path page), invalid Markdown that the new code can produce, memory/safety issues in Zig, and anything not needed for the task. Answer with a numbered list: P0 (broken), P1 (serious bug or risk), P2 (should fix), P3 (nit), each with file, reason, concrete fix. End with `VERDICT: approve` or `VERDICT: revise`.

## Task (verbatim)

> - [ ] SIT-027 Return clean valid Markdown for Upwork job pages		#extraction
>   Upwork job pages (`upwork.com/freelance-jobs/apply/<slug>`) return only the job post as clean valid Markdown.
>
>   DoD: `snitchmd <url>` on these pages returns only the main content as valid Markdown. Check on:
>   - `https://www.upwork.com/freelance-jobs/apply/TikTok-LIVE-Data-Extraction-Automation-Developer-High-Volume-Data-Collection_~022121010459252528634`

## Constraints

- Dependency files are changed only by package manager CLIs (hence `cargo add --path`, and rs-trafilatura's own Markdown is bypassed: the wrapper converts rs-trafilatura's public `content_html`).
- Site fixes must hold for the page class, not one page.

## Checks already run

- `cargo test -p quick_html2md@0.2.1` (in `3rdparty/lightpanda/src/rust`): 91 unit + 4 doc tests pass.
- `just test`: 2464 of 2464 Lightpanda tests pass.
- `just test-rules`: 11 pass, 4 skipped (protected sites).
- Live: check URL and two more Upwork jobs parse with markdown-it (CommonMark) into H1 + three H5 headings, list items, hard breaks; promo blocks absent.
- Regression vs a baseline built from the previous patch, 5 HTML-path pages: Wikipedia Web_scraping 46599 -> 46626 chars, Stack Overflow 100229 -> 100484, GitHub 20208 -> 20261, paulgraham 133088 -> 133088 (identical), MDN 10220 -> 10127. Changes seen: blocks that were glued now separated, MDN code fences no longer indented 8 spaces, `## See also` no longer glued to table text.

## Diff: engine files (before this task -> now)

```diff
--- a/src/browser/dump.zig
+++ b/src/browser/dump.zig
@@ -38,6 +38,10 @@
 
     // Nodes to remove (clutter remove, from RenderTree.resolve)
     pruned: ?*const RenderTree.PruneSet = null,
+
+    /// snitchmd: write newlines that CSS shows as line breaks (white-space:
+    /// pre-wrap and the like) as <br>, for converters that read HTML without CSS.
+    newlines_as_br: bool = false,
 
     pub const Strip = packed struct(u6) {
         js: bool = false,
@@ -261,8 +265,13 @@
                     try writer.writeAll(cd.getData().str());
                     try writer.writeAll("?>");
                 } else {
+                    const text = cd.getData().str();
                     if (shouldEscapeText(node._parent)) {
-                        try writeEscapedText(cd.getData().str(), writer);
+                        if (opts.newlines_as_br and keepsNewlines(node, text, frame)) {
+                            try writeEscapedLines(text, writer);
+                        } else {
+                            try writeEscapedText(text, writer);
+                        }
                     } else {
                         try writer.writeAll(cd.getData().str());
                     }
@@ -622,7 +631,34 @@
         },
     }
     return true;
+}
+/// snitchmd: whether the newlines in `text` show as line breaks: its element's
+/// computed white-space keeps them (pre, pre-wrap, pre-line, break-spaces).
+/// Text inside <pre> or <textarea> is left alone; converters read it as is.
+fn keepsNewlines(node: *Node, text: []const u8, frame: *Frame) bool {
+    if (std.mem.indexOfScalar(u8, text, '\n') == null) return false;
+    const parent = node.parentElement() orelse return false;
+    // Template contents live in an inert document without styles.
+    if (parent.ownerFrame(frame) != frame) return false;
+    var current: ?*Node.Element = parent;
+    while (current) |el| : (current = el.asNode().parentElement()) {
+        switch (el.getTag()) {
+            .pre, .textarea => return false,
+            else => {},
+        }
+    }
+    return frame._style_manager.whiteSpace(parent).newlines;
+}
+
+fn writeEscapedLines(text: []const u8, writer: *std.Io.Writer) !void {
+    var lines = std.mem.splitScalar(u8, text, '\n');
+    try writeEscapedText(lines.first(), writer);
+    while (lines.next()) |line| {
+        try writer.writeAll("<br>");
+        try writeEscapedText(line, writer);
+    }
 }
+
 fn writeEscapedText(text: []const u8, writer: *std.Io.Writer) !void {
     // Fast path: if no special characters, write directly
     const first_special = std.mem.findAnyPos(u8, text, 0, &.{ '&', '<', '>', 194 }) orelse {
@@ -777,6 +813,32 @@
     );
 }
 
+test "dump: newlines_as_br writes newlines that CSS shows as <br>" {
+    const frame = try testing.createFrame();
+    defer testing.test_session.closeAllPages();
+
+    const doc = frame.window._document;
+    const div = try doc.createElement("div", null, frame);
+    try Frame.parse.htmlAsChildren(frame, div.asNode(),
+        \\<p style="white-space: pre-wrap">a
+        \\b<span>c
+        \\d</span></p><pre>x
+        \\y</pre><p>e
+        \\f</p><template><p style="white-space: pre-wrap">g
+        \\h</p></template>
+    );
+
+    var aw: std.Io.Writer.Allocating = .init(testing.allocator);
+    defer aw.deinit();
+    try deep(div.asNode(), .{ .newlines_as_br = true }, &aw.writer, frame);
+    try testing.expectString(
+        \\<div><p style="white-space: pre-wrap">a<br>b<span>c<br>d</span></p><pre>x
+        \\y</pre><p>e
+        \\f</p><template><p style="white-space: pre-wrap">g
+        \\h</p></template></div>
+    , aw.written());
+}
+
 test "dump: strip.invisible removes templates and their content" {
     const frame = try testing.createFrame();
     defer testing.test_session.closeAllPages();
--- a/src/browser/trafilatura.zig
+++ b/src/browser/trafilatura.zig
@@ -47,6 +47,7 @@
     // max_bytes caps the Markdown below, not the HTML fed to the extractor.
     var html_opts = opts;
     html_opts.max_bytes = null;
+    html_opts.newlines_as_br = true;
 
     var html: std.Io.Writer.Allocating = .init(allocator);
     defer html.deinit();
--- a/src/lightpanda.zig
+++ b/src/lightpanda.zig
@@ -1084,6 +1084,68 @@
     try testing.expectError(error.SelectorNotFound, dumpRoot(frame, .{ .dump = .{}, .selector = "#missing" }));
 
     try testing.expect(!acceptsMarkdown(.{ .dump = .{}, .dump_mode = .markdown, .rule = .{ .remove = &.{"a"} } }));
+}
+
+test "fetch: a site rule and the extractor turn a job card into valid Markdown" {
+    var page = try testing.pageTest("snitchmd/job_card.html", .{});
+    defer page.close();
+    const frame = page.frame().?;
+
+    // The upwork.com rule from rules.json.
+    const rule: RuleOpts = .{ .content = "main", .remove = &.{
+        ".nuxt-route-announcer",
+        ".job-details-card .sidebar",
+        ".job-details-card .air3-card-sections > div.air3-card-section:not([class*=\"about-client\"])",
+        ".air3-popper:not(:has(.skills-list))",
+        ".air3-popper-trigger",
+    } };
+    try removeMatching(frame, rule.remove);
+
+    var aw: std.Io.Writer.Allocating = .init(testing.arena_allocator);
+    try dumpContent(testing.test_app, .markdown, .{ .dump = .{}, .rule = rule }, frame, false, &aw.writer);
+    try testing.expectString(
+        \\# Data Collection Developer
+        \\
+        \\Posted 2 weeks ago
+        \\
+        \\Worldwide
+        \\
+        \\**Summary**
+        \\
+        \\Job Type: Fixed-price\
+        \\Start Date: ASAP\
+        \\\- Collect 3,000 usernames daily.\
+        \\\- Store them in a spreadsheet\
+        \\every day.
+        \\
+        \\We need a reliable long-term solution for this collection work and more automation later.
+        \\
+        \\- **$500.00**\
+        \\  Fixed-price
+        \\- **Remote Job**
+        \\
+        \\##### Skills and Expertise
+        \\
+        \\Web Scraping
+        \\
+        \\Scrapy
+        \\
+        \\##### Activity on this job
+        \\
+        \\- Proposals:\
+        \\  20 to 50
+        \\- Interviewing:\
+        \\  2
+        \\
+        \\##### About the client
+        \\
+        \\Member since Mar 26, 2026
+        \\
+        \\- **USA**\
+        \\  Orlando
+        \\- 1,078 hours
+        \\
+    , aw.written());
 }
 
 test "fetch: shipped remove rules strip clutter without dropping article links" {
--- a/src/rust/trafilatura/src/lib.rs
+++ b/src/rust/trafilatura/src/lib.rs
@@ -1,6 +1,7 @@
 // snitchmd: extracts a page's main content as Markdown with rs-trafilatura
 // for `--dump markdown`.
 
+use quick_html2md::{html_to_markdown_with_options, MarkdownOptions};
 use rs_trafilatura::{extract_with_options, Options};
 use std::os::raw::c_uchar;
 
@@ -49,9 +50,9 @@
     let url = read_bytes(input.url_ptr, input.url_len).map(|b| String::from_utf8_lossy(b).into_owned());
 
     // Matches the options snitchmd v1 passed to rs-trafilatura with --markdown.
+    // Markdown comes from the vendored quick_html2md below, not from rs-trafilatura.
     let options = Options {
         url,
-        output_markdown: true,
         include_tables: true,
         include_links: true,
         include_formatting: true,
@@ -69,7 +70,19 @@
         }
     };
 
-    let markdown = result.content_markdown.unwrap_or(result.content_text);
+    // rs-trafilatura's own Markdown comes from crates.io quick_html2md 0.2.1, which glues
+    // blocks to preceding inline text and drops <br>; src/rust/html2md is that crate, fixed.
+    let markdown = match &result.content_html {
+        Some(html) => html_to_markdown_with_options(
+            html,
+            &MarkdownOptions::new()
+                .include_links(options.include_links)
+                .include_images(options.include_images)
+                .preserve_tables(options.include_tables)
+                .escape_special_chars(true),
+        ),
+        None => result.content_text,
+    };
     let markdown = markdown.trim();
 
     // The page has no main content.
--- a/src/rust/trafilatura/Cargo.toml
+++ b/src/rust/trafilatura/Cargo.toml
@@ -4,4 +4,5 @@
 edition = "2021"
 
 [dependencies]
+quick_html2md = { version = "0.2.1", path = "../html2md" }
 rs-trafilatura = { git = "https://github.com/Murrough-Foley/rs-trafilatura", rev = "2a4f56eef84cca2d319d27c9108373d593110355", version = "0.2.2" }
```

## Diff: vendored quick_html2md src (crates.io 0.2.1 -> now)

```diff
diff --color -ru ./converter.rs /Users/syabro/code/labs/snitchmd/3rdparty/lightpanda/src/rust/html2md/src/converter.rs
--- ./converter.rs	2006-07-24 08:21:28
+++ /Users/syabro/code/labs/snitchmd/3rdparty/lightpanda/src/rust/html2md/src/converter.rs	2026-12-06 11:52:26
@@ -25,6 +25,7 @@
         // Headings
         "h1" | "h2" | "h3" | "h4" | "h5" | "h6" if options.preserve_headings => {
             if let Some(level) = tag.chars().nth(1).and_then(|c| c.to_digit(10)) {
+                blocks::block_start(sel, output, options, depth);
                 headings::convert_heading(sel, output, options, level as usize, depth);
             }
         }
@@ -36,31 +37,36 @@
 
         // Line breaks
         "br" => {
-            blocks::convert_br(output);
+            blocks::convert_br(sel, output, options, depth);
         }
 
         // Horizontal rules
         "hr" => {
+            blocks::block_start(sel, output, options, depth);
             blocks::convert_hr(output);
         }
 
         // Lists
         "ul" if options.preserve_lists => {
+            blocks::block_start(sel, output, options, depth);
             lists::convert_list(sel, output, options, false, depth);
             output.push('\n');
         }
         "ol" if options.preserve_lists => {
+            blocks::block_start(sel, output, options, depth);
             lists::convert_list(sel, output, options, true, depth);
             output.push('\n');
         }
 
         // Blockquotes
         "blockquote" if options.preserve_blockquotes => {
+            blocks::block_start(sel, output, options, depth);
             blocks::convert_blockquote(sel, output, options, depth);
         }
 
         // Code
         "pre" if options.preserve_code => {
+            blocks::block_start(sel, output, options, depth);
             code::convert_code_block(sel, output);
         }
         "code" if options.preserve_code => {
@@ -92,10 +98,18 @@
 
         // Tables (GFM extension - check both option and commonmark mode)
         "table" if options.preserve_tables && !options.commonmark => {
+            blocks::block_start(sel, output, options, depth);
             tables::convert_table(sel, output);
             output.push('\n');
         }
 
+        // snitchmd: a block with no Markdown form still separates its content.
+        _ if blocks::BLOCK_CONTAINERS.contains(&tag.as_str()) => {
+            blocks::block_start(sel, output, options, depth);
+            recurse_children(sel, output, options, depth);
+            blocks::block_end(sel, output, options, depth);
+        }
+
         // Unknown elements or disabled options: recurse into children
         _ => {
             recurse_children(sel, output, options, depth);
@@ -123,12 +137,16 @@
                     }
                     continue;
                 }
+                // snitchmd: a list item's continuation line starts after its indent.
+                let line_start = output.is_empty()
+                    || output.trim_end_matches(' ').ends_with('\n');
+                // snitchmd: HTML collapses whitespace at a line start (after <br> or
+                // a block); kept, a newline there would end the paragraph.
+                let text = if line_start { text.trim_start() } else { &text };
                 if options.escape_special_chars {
-                    let line_start = output.is_empty()
-                        || output.ends_with('\n');
-                    output.push_str(&escape_markdown_text(&text, line_start));
+                    output.push_str(&escape_markdown_text(text, line_start));
                 } else {
-                    output.push_str(&text);
+                    output.push_str(text);
                 }
             } else if child.is_element() {
                 let child_sel = Selection::from(child);
diff --color -ru ./elements/blocks.rs /Users/syabro/code/labs/snitchmd/3rdparty/lightpanda/src/rust/html2md/src/elements/blocks.rs
--- ./elements/blocks.rs	2006-07-24 08:21:28
+++ /Users/syabro/code/labs/snitchmd/3rdparty/lightpanda/src/rust/html2md/src/elements/blocks.rs	2026-12-06 11:49:25
@@ -14,10 +14,142 @@
     options: &MarkdownOptions,
     depth: usize,
 ) {
+    block_start(sel, output, options, depth);
     convert_inline_content(sel, output, options, depth);
-    output.push_str("\n\n");
+    block_end(sel, output, options, depth);
 }
 
+/// snitchmd: elements that are blocks in CSS by default but have no Markdown
+/// form of their own. Their content must not run into neighbouring text.
+pub(crate) const BLOCK_CONTAINERS: &[&str] = &[
+    "address", "article", "aside", "details", "dd", "dialog", "div", "dl", "dt", "fieldset",
+    "figcaption", "figure", "footer", "form", "header", "hgroup", "main", "nav", "section",
+    "summary",
+];
+
+/// snitchmd: elements whose Markdown form is one line, so a block or line break
+/// inside them can only be a space.
+const ONE_LINE: &[&str] = &[
+    "a", "b", "code", "del", "em", "h1", "h2", "h3", "h4", "h5", "h6", "i", "s", "strike",
+    "strong", "td", "th",
+];
+
+/// snitchmd: where a break lands decides what it can be written as.
+#[derive(PartialEq)]
+enum Context {
+    /// Inside a one-line construct: a space.
+    OneLine,
+    /// Inside a list item: a hard break; the next line continues the item.
+    ListItem,
+    /// Anywhere else: a blank line between blocks.
+    Block,
+}
+
+/// The nearest ancestor of `sel` that limits how a break is written.
+fn context(sel: &Selection) -> Context {
+    let Some(node) = sel.nodes().first() else {
+        return Context::Block;
+    };
+    for ancestor in node.ancestors_it(None) {
+        let Some(name) = ancestor.node_name() else {
+            continue;
+        };
+        let name = name.to_lowercase();
+        if ONE_LINE.contains(&name.as_str()) {
+            return Context::OneLine;
+        }
+        if name == "li" {
+            return Context::ListItem;
+        }
+    }
+    Context::Block
+}
+
+/// snitchmd: separates a block from what comes before it, as its context allows.
+pub(crate) fn block_start(
+    sel: &Selection,
+    output: &mut String,
+    options: &MarkdownOptions,
+    depth: usize,
+) {
+    block_break(sel, output, options, depth, true);
+}
+
+/// snitchmd: separates a block from what follows it. In a one-line construct
+/// nothing is written: a space there could end up before a closing `**` or `]`.
+pub(crate) fn block_end(
+    sel: &Selection,
+    output: &mut String,
+    options: &MarkdownOptions,
+    depth: usize,
+) {
+    block_break(sel, output, options, depth, false);
+}
+
+fn block_break(
+    sel: &Selection,
+    output: &mut String,
+    options: &MarkdownOptions,
+    depth: usize,
+    start: bool,
+) {
+    trim_hard_break(output);
+    match context(sel) {
+        Context::OneLine => {
+            // A space right after an opening `[`, `**` or `` ` `` would break it.
+            if start && !output.ends_with(['[', '*', '~', '_', '`']) {
+                push_space(output);
+            }
+        }
+        Context::ListItem => push_hard_break(output, options, depth),
+        Context::Block => {
+            let len = output.trim_end_matches(' ').len();
+            output.truncate(len);
+            if output.is_empty() || output.ends_with("\n\n") {
+                return;
+            }
+            output.push_str(if output.ends_with('\n') { "\n" } else { "\n\n" });
+        }
+    }
+}
+
+/// snitchmd: removes a hard break that ends the output, so a block never ends
+/// with a literal backslash. Returns whether one was removed.
+pub(crate) fn trim_hard_break(output: &mut String) -> bool {
+    let before_spaces = output.trim_end_matches(' ');
+    let Some(line) = before_spaces.strip_suffix('\n') else {
+        return false;
+    };
+    // An even run of backslashes is escaped text, not a break marker.
+    let backslashes = line.len() - line.trim_end_matches('\\').len();
+    if backslashes % 2 == 0 {
+        return false;
+    }
+    output.truncate(line.len() - 1);
+    true
+}
+
+fn push_space(output: &mut String) {
+    if !output.is_empty() && !output.ends_with([' ', '\n']) {
+        output.push(' ');
+    }
+}
+
+/// A backslash hard break (trailing spaces would not survive `normalize_output`).
+/// In a list item the next line is indented to stay in the item. Nothing is
+/// written at the start of a line or of a list item.
+fn push_hard_break(output: &mut String, options: &MarkdownOptions, depth: usize) {
+    let line = output.rsplit('\n').next().unwrap_or_default().trim();
+    let marker = line.trim_end_matches('.');
+    if line.is_empty() || line == "-" || (!marker.is_empty() && marker.bytes().all(|b| b.is_ascii_digit())) {
+        return;
+    }
+    let len = output.trim_end_matches(' ').len();
+    output.truncate(len);
+    output.push_str("\\\n");
+    output.push_str(&options.list_indent().repeat(depth + 1));
+}
+
 /// Convert blockquote element.
 /// Recursively converts nested content while prefixing each line with `> `.
 pub(crate) fn convert_blockquote(
@@ -45,6 +177,7 @@
     }
 
     // Prefix each line with `> `
+    trim_hard_break(&mut inner);
     let inner_trimmed = inner.trim();
     if inner_trimmed.is_empty() {
         return;
@@ -64,6 +197,23 @@
 }
 
 /// Convert line break element.
-pub(crate) fn convert_br(output: &mut String) {
-    output.push_str("  \n");
+/// snitchmd: a backslash hard break, since `normalize_output` trims the
+/// trailing two spaces; two breaks in a row end the paragraph.
+pub(crate) fn convert_br(sel: &Selection, output: &mut String, options: &MarkdownOptions, depth: usize) {
+    match context(sel) {
+        Context::OneLine => push_space(output),
+        Context::ListItem => push_hard_break(output, options, depth),
+        Context::Block => {
+            if trim_hard_break(output) {
+                output.push_str("\n\n");
+                return;
+            }
+            let len = output.trim_end_matches(' ').len();
+            output.truncate(len);
+            if output.is_empty() || output.ends_with('\n') {
+                return;
+            }
+            output.push_str("\\\n");
+        }
+    }
 }
diff --color -ru ./elements/inline.rs /Users/syabro/code/labs/snitchmd/3rdparty/lightpanda/src/rust/html2md/src/elements/inline.rs
--- ./elements/inline.rs	2006-07-24 08:21:28
+++ /Users/syabro/code/labs/snitchmd/3rdparty/lightpanda/src/rust/html2md/src/elements/inline.rs	2026-12-06 11:52:22
@@ -28,16 +28,20 @@
     if let Some(node) = sel.nodes().first() {
         for child in node.children() {
             if child.is_text() {
+                // Check if we're at true line start in the output buffer.
+                // Inside headings (### ), blockquotes (> ), etc., the line
+                // already has a prefix so positional escaping is unnecessary.
+                // snitchmd: a list item's continuation line starts after its indent.
+                let line_start = output.is_empty()
+                    || output.trim_end_matches(' ').ends_with('\n');
                 let text = child.text();
+                // snitchmd: HTML collapses whitespace at a line start (after <br> or
+                // a block); kept, a newline there would end the paragraph.
+                let text = if line_start { text.trim_start() } else { &text };
                 if options.escape_special_chars {
-                    // Check if we're at true line start in the output buffer.
-                    // Inside headings (### ), blockquotes (> ), etc., the line
-                    // already has a prefix so positional escaping is unnecessary.
-                    let line_start = output.is_empty()
-                        || output.ends_with('\n');
-                    output.push_str(&escape_markdown_text(&text, line_start));
+                    output.push_str(&escape_markdown_text(text, line_start));
                 } else {
-                    output.push_str(&text);
+                    output.push_str(text);
                 }
             } else if child.is_element() {
                 let child_sel = Selection::from(child);
diff --color -ru ./elements/lists.rs /Users/syabro/code/labs/snitchmd/3rdparty/lightpanda/src/rust/html2md/src/elements/lists.rs
--- ./elements/lists.rs	2006-07-24 08:21:28
+++ /Users/syabro/code/labs/snitchmd/3rdparty/lightpanda/src/rust/html2md/src/elements/lists.rs	2026-12-06 11:41:15
@@ -36,6 +36,10 @@
 
             // Convert list item content, excluding nested lists
             convert_li_content(&child, output, options, depth);
+            // snitchmd: a break left by the item's last block must not end it.
+            super::blocks::trim_hard_break(output);
+            let len = output.trim_end().len();
+            output.truncate(len);
             output.push('\n');
 
             // Handle nested lists (these were excluded from inline content)
diff --color -ru ./lib.rs /Users/syabro/code/labs/snitchmd/3rdparty/lightpanda/src/rust/html2md/src/lib.rs
--- ./lib.rs	2006-07-24 08:21:28
+++ /Users/syabro/code/labs/snitchmd/3rdparty/lightpanda/src/rust/html2md/src/lib.rs	2026-12-06 11:52:31
@@ -86,6 +86,8 @@
         }
     }
 
+    // snitchmd: a break left by the last block must not end the document.
+    elements::blocks::trim_hard_break(&mut output);
     normalize_output(&output)
 }
 
@@ -100,6 +102,7 @@
 pub fn element_to_markdown_with_options(element: &Selection, options: &MarkdownOptions) -> String {
     let mut output = String::new();
     convert_node(element, &mut output, options, 0);
+    elements::blocks::trim_hard_break(&mut output);
     normalize_output(&output)
 }
 
@@ -820,5 +823,53 @@
         // GFM mode uses standard markdown (dimensions ignored)
         assert!(md.contains("![Photo](photo.jpg)"));
         assert!(!md.contains("<img"));
+    }
+
+    // ==================== snitchmd: block boundaries and breaks ====================
+
+    #[test]
+    fn test_block_after_inline_starts_a_new_block() {
+        assert_eq!(html_to_markdown("<strong>a</strong><p>b</p>"), "**a**\n\nb\n");
+        assert_eq!(html_to_markdown("<strong>a</strong><div>b</div>"), "**a**\n\nb\n");
+        assert_eq!(html_to_markdown("<div>a</div><p>b</p>"), "a\n\nb\n");
+        assert_eq!(html_to_markdown("<div>a</div><h5>b</h5>"), "a\n\n##### b\n");
+        assert_eq!(html_to_markdown("<div><small>x</small></div><ul><li>y</li></ul>"), "x\n\n- y\n");
+        assert_eq!(html_to_markdown("<div>a<pre>b</pre></div>"), "a\n\n```\nb\n```\n");
+        assert_eq!(html_to_markdown("<div><div>a</div>b</div>"), "a\n\nb\n");
+    }
+
+    fn escaped(html: &str) -> String {
+        html_to_markdown_with_options(html, &MarkdownOptions::new().escape_special_chars(true))
+    }
+
+    #[test]
+    fn test_block_in_list_item_continues_the_item() {
+        assert_eq!(html_to_markdown("<ul><li><strong>a</strong><div>b</div></li></ul>"), "- **a**\\\n  b\n");
+        assert_eq!(html_to_markdown("<ul><li><p>a</p><p>b</p></li><li>c</li></ul>"), "- a\\\n  b\n- c\n");
+        assert_eq!(html_to_markdown("<ol><li><div>a</div></li></ol>"), "1. a\n");
+        assert_eq!(escaped("<ul><li>a<div>- b</div></li></ul>"), "- a\\\n  \\- b\n");
+    }
+
+    #[test]
+    fn test_block_in_one_line_construct_is_a_space() {
+        assert_eq!(html_to_markdown(r#"<a href="u"><div>a</div><div>b</div></a>"#), "[a b](u)\n");
+        assert_eq!(html_to_markdown("<h2>a<br>b</h2>"), "## a b\n");
+    }
+
+    #[test]
+    fn test_br_is_a_backslash_hard_break() {
+        assert_eq!(html_to_markdown("<p>a<br>b</p>"), "a\\\nb\n");
+        assert_eq!(html_to_markdown("<p><strong>a</strong><br>\nb<br>\n c\n</p>"), "**a**\\\nb\\\nc\n");
+        assert_eq!(html_to_markdown("<p>a<br></p><p>b</p>"), "a\n\nb\n");
+        assert_eq!(html_to_markdown("<p>a<br><br>b</p>"), "a\n\nb\n");
+        assert_eq!(html_to_markdown("<p><br>a</p>"), "a\n");
+        assert_eq!(html_to_markdown("<blockquote>a<br></blockquote>"), "> a\n");
+        assert_eq!(html_to_markdown("<ul><li>a<br>b</li></ul>"), "- a\\\n  b\n");
+    }
+
+    #[test]
+    fn test_escaped_backslash_is_not_a_break() {
+        assert_eq!(escaped("<p>a\\</p><p>b</p>"), "a\\\\\n\nb\n");
+        assert_eq!(escaped("<p>a\\<br>b</p>"), "a\\\\\\\nb\n");
     }
 }
```

## Diff: rules.json and tests/rules.bats

```diff
diff --git a/rules.json b/rules.json
index 1aa2bda..2a90422 100644
--- a/rules.json
+++ b/rules.json
@@ -57,6 +57,18 @@
       "path": "/",
       "remove": ["a[href^=\"https://ad.doubleclick.net/\"]"]
     },
+    {
+      "host": "upwork.com",
+      "path": "/freelance-jobs/apply/",
+      "content": "main",
+      "remove": [
+        ".nuxt-route-announcer",
+        ".job-details-card .sidebar",
+        ".job-details-card .air3-card-sections > div.air3-card-section:not([class*=\"about-client\"])",
+        ".air3-popper:not(:has(.skills-list))",
+        ".air3-popper-trigger"
+      ]
+    },
     {
       "host": "washingtonpost.com",
       "path": "/",
diff --git a/tests/rules.bats b/tests/rules.bats
index c3936ba..fc5f23e 100644
--- a/tests/rules.bats
+++ b/tests/rules.bats
@@ -83,6 +83,19 @@ fetch_with_rules() {
   [[ "$output" != *"?s=ifu"* ]]
 }
 
+@test "upwork job page returns the job post without promo blocks" {
+  fetch_with_rules "https://www.upwork.com/freelance-jobs/apply/TikTok-LIVE-Data-Extraction-Automation-Developer-High-Volume-Data-Collection_~022121010459252528634"
+  [[ "$output" == "# TikTok LIVE Data Extraction"* ]]
+  [[ "$output" == *$'Job Type: Fixed-price project with potential ongoing work\\\nExperience Level:'* ]]
+  [[ "$output" == *$'\n##### Skills and Expertise\n'* ]]
+  [[ "$output" == *$'\nScrapy\n'* ]]
+  [[ "$output" == *$'\n##### About the client\n'* ]]
+  [[ "$output" != *"Explore similar jobs"* ]]
+  [[ "$output" != *"About Upwork"* ]]
+  [[ "$output" != *"This range includes"* ]]
+  [[ "$output" != *"@context"* ]]
+}
+
 @test "washington post drops top navigation bar" {
   fetch_with_rules "https://www.washingtonpost.com/"
   head_chunk="${output:0:200}"
```
