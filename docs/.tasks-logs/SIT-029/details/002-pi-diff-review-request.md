# Diff review request: SIT-029

You review a code change. Read-only. Project root: the current directory (snitchmd: a patched Lightpanda browser that fetches a page and prints its main content as Markdown). Engine sources live in `3rdparty/lightpanda` (not in git; `patches/lightpanda.patch` is their source of truth, regenerated with `just patch`). You can read the edited engine files there.

Task (from `docs/sites.md`):

> - [ ] SIT-029 Return clean valid Markdown for Shopify App Store listings
>   Shopify App Store app pages (`apps.shopify.com/<app>`) return only the app listing as clean valid Markdown.
>
>   DoD: `snitchmd <url>` on these pages returns only the main content as valid Markdown. Check on:
>   - `https://apps.shopify.com/pricemole`
>   - `https://apps.shopify.com/supermetrics`
>   - `https://apps.shopify.com/1-click-bundle-builder`

Supervisor decisions: do not vendor rs-trafilatura. Instead, in the HTML serialized for the extractor only (`--dump html` unchanged), leave out class tokens with a variant prefix (containing `:`), because rs-trafilatura's `NAVIGATION_CLASS` alternative `top[-_]?nav` matches the Tailwind token `lg:tw-top-navOffset--desktop` and drops the columns holding the app name, hero facts, reviews summary and support text. Feature-tag lists are removed, the main category link stays. Truncated review texts (cut by the page's own JS) and per-review stars are out of scope. `/<app>/reviews` pages are not targeted; the rule must not make them worse.

## Scope

Uncommitted changes on top of commit 475ab24.
- Repo files: `rules.json`, `tests/rules.bats`, `patches/lightpanda.patch` (regenerated; its content change is the engine diff below).
- Engine files (diff below is against the tree produced by the committed patch): `src/browser/dump.zig`, `src/browser/trafilatura.zig`, `src/lightpanda.zig`, `src/browser/tests/snitchmd/shopify_app.html` (new), `src/rust/html2md/src/elements/headings.rs`, `src/rust/html2md/src/elements/blocks.rs`, `src/rust/html2md/src/lib.rs`.
- The headings change goes beyond the approved plan: on a class sample (`/0rto-cod-form-upsells-otp`, its "Data access" section `<li><h4>…</h4><p>…</p></li>`) a heading inside a list item wrote a blank line, ending the item and leaving the paragraph outside the list.

## Checks already run

- `just test` 2467/2467; converter tests `cargo test -p quick_html2md@0.2.1` 98 + 4; the fixture test fails with the filter switched off and with the earlier `:has(> div:first-child …)` selector (Lightpanda's `:has(> …)` did not match on the real nesting).
- Live: `bats tests/rules.bats -f 'shopify app listing'` ok; pricemole 4932 chars. markdown-it CommonMark check plus retention against HTML saved without the rule (hero, lead once, highlights, plans, prices, features, all review and reply texts, developer, support) on the three check pages and 0rto: nothing missing.
- A/B of the filter on saved Wikipedia, Stack Overflow, GitHub, paulgraham, MDN, Upwork and Reddit pages: identical output. Converter change: only 0rto changes.

## Answer format

Verdict (`approve` / `revise`), then numbered findings with severity P0 (wrong result / breaks something), P1 (must fix), P2 (should consider), P3 (nit). For each: file and line, what, why, the concrete fix.

## Repo diff

```diff
diff --git a/rules.json b/rules.json
index 159fded..a0feadd 100644
--- a/rules.json
+++ b/rules.json
@@ -83,6 +83,20 @@
       "host": "washingtonpost.com",
       "path": "/",
       "remove": ["ul[data-link-group=\"top_nav\"]"]
+    },
+    {
+      "host": "apps.shopify.com",
+      "path": "/*",
+      "remove": [
+        ".gallery-component",
+        "[data-truncate-app-details]",
+        "#adp-hero [aria-hidden=\"true\"]",
+        "#analytics-viewItem",
+        "#adp-details-section [data-accordion-target=\"wrapper\"]:has(a[href*=\"/categories/\"]) > div:not(:first-child)",
+        "#adp-reviews [aria-hidden=\"true\"]",
+        "#adp-similar-apps",
+        "main > div:last-child:has(a[href^=\"https://admin.shopify.com/signup\"])"
+      ]
     }
   ]
 }
diff --git a/tests/rules.bats b/tests/rules.bats
index 7d4dfe1..16f3f92 100644
--- a/tests/rules.bats
+++ b/tests/rules.bats
@@ -47,6 +47,17 @@ fetch_with_rules() {
   done
 }
 
+@test "shopify app listing returns only the listing as clean Markdown" {
+  fetch_with_rules "https://apps.shopify.com/pricemole"
+  [[ "$output" == $'# PriceMole: Competitor Tracking\n\nPricing\n\n'* ]]
+  for part in $'\n\nRating\n\n' $'\n\nDeveloper\n\n' $'\n\n## Pricing\n\n' $'\n\n## Reviews (' $'\n\n## Support\n\n' $'\n\nLaunched\n\n'; do
+    [[ "$output" == *"$part"* ]]
+  done
+  for chrome in "Featured images gallery" "... more" "feature_handles" "More apps like this" "Want to add an app" "[Install]"; do
+    [[ "$output" != *"$chrome"* ]]
+  done
+}
+
 @test "x profile returns bio, pinned post, and recent posts" {
   fetch_with_rules "https://x.com/can1357"
   [[ "$output" == *"I break software for a living"* ]]
```

## Engine diff

```diff
--- a/src/browser/dump.zig
+++ b/src/browser/dump.zig
@@ -43,6 +43,11 @@
     /// pre-wrap and the like) as <br>, for converters that read HTML without CSS.
     newlines_as_br: bool = false,
 
+    /// snitchmd: leave out class tokens with a variant prefix (`lg:tw-top-navOffset`).
+    /// They are utility-framework styling, never a page region, but rs-trafilatura's
+    /// NAVIGATION_CLASS (`top[-_]?nav`) reads them as navigation and drops content.
+    drop_variant_classes: bool = false,
+
     pub const Strip = packed struct(u6) {
         js: bool = false,
         ui: bool = false,
@@ -283,7 +288,11 @@
                     return;
                 }
 
-                try el.format(writer);
+                if (opts.drop_variant_classes) {
+                    try writeStartTagWithoutVariantClasses(el, writer);
+                } else {
+                    try el.format(writer);
+                }
 
                 if (opts.shadow == .rendered) {
                     if (el.is(Slot)) |slot| {
@@ -651,6 +660,34 @@
     return frame._style_manager.whiteSpace(parent).newlines;
 }
 
+/// snitchmd: `Element.format` with the class tokens that contain `:` left out;
+/// a class attribute left without tokens is not written.
+fn writeStartTagWithoutVariantClasses(el: *Node.Element, writer: *std.Io.Writer) !void {
+    try writer.writeByte('<');
+    try writer.writeAll(el.getTagNameDump());
+    for (el._attributes.entries()) |*attr| {
+        if (!std.mem.eql(u8, attr.name(), "class")) {
+            try writer.print(" {f}", .{attr});
+            continue;
+        }
+        var written = false;
+        var tokens = std.mem.tokenizeAny(u8, attr.value(), " \t\n\r\x0c");
+        while (tokens.next()) |token| {
+            if (std.mem.indexOfScalar(u8, token, ':') != null) continue;
+            try writer.writeAll(if (written) " " else " class=\"");
+            written = true;
+            var parts = std.mem.splitScalar(u8, token, '"');
+            try writeEscapedText(parts.first(), writer);
+            while (parts.next()) |part| {
+                try writer.writeAll("&quot;");
+                try writeEscapedText(part, writer);
+            }
+        }
+        if (written) try writer.writeByte('"');
+    }
+    try writer.writeByte('>');
+}
+
 fn writeEscapedLines(text: []const u8, writer: *std.Io.Writer) !void {
     var lines = std.mem.splitScalar(u8, text, '\n');
     try writeEscapedText(lines.first(), writer);
@@ -841,6 +878,24 @@
         \\h</p></template><p style="white-space: pre-wrap"><code>i
         \\j</code></p><table><tbody><tr><td style="white-space: pre-wrap">k
         \\l</td></tr></tbody></table></div>
+    , aw.written());
+}
+
+test "dump: drop_variant_classes leaves out class tokens with a variant prefix" {
+    const frame = try testing.createFrame();
+    defer testing.test_session.closeAllPages();
+
+    const doc = frame.window._document;
+    const div = try doc.createElement("div", null, frame);
+    try Frame.parse.htmlAsChildren(frame, div.asNode(),
+        \\<div class="tw-col-span-full lg:tw-sticky lg:tw-top-navOffset--desktop" id="a">x</div><p class="md:tw-hidden">y</p><nav class="top-nav">z</nav><span class="a&amp;b &quot;q&quot;" title="lg:x">w</span>
+    );
+
+    var aw: std.Io.Writer.Allocating = .init(testing.allocator);
+    defer aw.deinit();
+    try deep(div.asNode(), .{ .drop_variant_classes = true }, &aw.writer, frame);
+    try testing.expectString(
+        \\<div><div class="tw-col-span-full" id="a">x</div><p>y</p><nav class="top-nav">z</nav><span class="a&amp;b &quot;q&quot;" title="lg:x">w</span></div>
     , aw.written());
 }
 
--- a/src/browser/trafilatura.zig
+++ b/src/browser/trafilatura.zig
@@ -48,6 +48,7 @@
     var html_opts = opts;
     html_opts.max_bytes = null;
     html_opts.newlines_as_br = true;
+    html_opts.drop_variant_classes = true;
 
     var html: std.Io.Writer.Allocating = .init(allocator);
     defer html.deinit();
--- a/src/lightpanda.zig
+++ b/src/lightpanda.zig
@@ -1190,7 +1190,91 @@
         \\[alice](https://www.reddit.com/user/alice/)
         \\
         \\GCS, with a `max-age` of seven days per service bucket.
+        \\
+    , aw.written());
+}
+
+test "fetch: the shipped shopify rule and the extractor keep the whole app listing" {
+    const bytes = std.Io.Dir.cwd().readFileAlloc(io, "../../rules.json", testing.arena_allocator, .limited(1 << 20)) catch |err| switch (err) {
+        error.FileNotFound => return error.SkipZigTest,
+        else => return err,
+    };
+    const matched = site_rules.match(try site_rules.parse(testing.arena_allocator, bytes), "https://apps.shopify.com/pricemole").?;
+    const rule: RuleOpts = .{ .content = matched.content, .remove = matched.remove };
+
+    var page = try testing.pageTest("snitchmd/shopify_app.html", .{});
+    defer page.close();
+    const frame = page.frame().?;
+    try removeMatching(frame, rule.remove);
+
+    var aw: std.Io.Writer.Allocating = .init(testing.arena_allocator);
+    try dumpContent(testing.test_app, .markdown, .{ .dump = .{}, .rule = rule }, frame, false, &aw.writer);
+    // The hero, the reviews summary and the support text sit in columns with the
+    // class token `lg:tw-top-navOffset--desktop`, which rs-trafilatura alone
+    // would drop as navigation.
+    try testing.expectString(
+        \\# PriceMole: Competitor Tracking
+        \\
+        \\Pricing
+        \\
+        \\From $99/month. Free trial available.
+        \\
+        \\Rating
+        \\
+        \\4.9 [(34)](#adp-reviews)
+        \\
+        \\Developer
+        \\
+        \\[PriceMole](https://apps.shopify.com/partners/pricemole)
+        \\
+        \\## Track competitors and automate pricing.
+        \\
+        \\Track competitor prices and stock across websites and Google Shopping. Discover matching listings, spot pricing opportunities, and automate repricing with margin and price limits you control.
+        \\
+        \\- Competitor Monitoring: track prices and availability
+        \\- Automatic matching of your competition
         \\
+        \\Categories
+        \\
+        \\[Pricing optimization](https://apps.shopify.com/categories/pricing-optimization/all?surface_detail=pricemole)
+        \\
+        \\Data access
+        \\
+        \\This app needs access to customer names and email addresses to send price alerts.
+        \\
+        \\## Pricing
+        \\
+        \\Starter
+        \\
+        \\### $99 / month
+        \\
+        \\- Track 100 Products
+        \\- Prices crawled 4x per day
+        \\
+        \\## Reviews (34)
+        \\
+        \\Overall rating
+        \\
+        \\4.9
+        \\
+        \\- 91% of ratings are 5 stars
+        \\
+        \\November 5, 2026
+        \\
+        \\We tried a few different matching apps, and this one has worked the best, by far. The team is very responsive.
+        \\
+        \\Luggage Pros
+        \\
+        \\United States
+        \\
+        \\## Support
+        \\
+        \\App support provided by PriceMole.
+        \\
+        \\Launched
+        \\
+        \\September 8, 2017
+        \\
     , aw.written());
 }
 
--- a/src/browser/tests/snitchmd/shopify_app.html
+++ b/src/browser/tests/snitchmd/shopify_app.html
@@ -0,0 +1,68 @@
+<!DOCTYPE html>
+<html>
+<head><title>PriceMole: Competitor Tracking - Competitor Price Monitoring</title></head>
+<body>
+<header id="AppStoreNavbar"><nav><a href="/">Shopify App Store</a> <a href="/categories">Browse apps</a></nav></header>
+<main class="tw-grow">
+  <div class="tw-container tw-my-xl md:tw-my-2xl">
+    <div class="tw-grid tw-grid-cols-12">
+      <div class="tw-col-span-full lg:tw-col-span-3 lg:tw-sticky lg:tw-top-navOffset--desktop">
+        <section id="adp-hero">
+          <h1 class="tw-text-heading-lg">PriceMole: Competitor Tracking</h1>
+          <dl>
+            <div><dt>Pricing</dt><dd><div class="tw-hidden sm:tw-block">From $99/month. Free trial available.</div><div class="sm:tw-hidden" aria-hidden="true">Free trial available</div></dd></div>
+            <div><dt>Rating</dt><dd><span>4.9</span> <a href="#adp-reviews">(34)</a></dd></div>
+            <div><dt>Developer</dt><dd><a href="https://apps.shopify.com/partners/pricemole">PriceMole</a></dd></div>
+          </dl>
+          <div class="tw-shrink-0"><div id="analytics-viewItem"><a href="#">Install</a></div></div>
+        </section>
+      </div>
+      <div class="tw-col-span-full lg:tw-col-span-8">
+        <section id="adp-details-section">
+          <div class="gallery-component"><h2 class="tw-sr-only">Featured images gallery</h2><button>+ 4 more</button></div>
+          <div id="app-details">
+            <h2>Track competitors and automate pricing.</h2>
+            <p class="tw-hidden lg:tw-block">Track competitor prices and stock across websites and Google Shopping. Discover matching listings, spot pricing opportunities, and automate repricing with margin and price limits you control.</p>
+            <div class="lg:tw-hidden" data-truncate-app-details=""><span data-truncate-content-copy="">Track competitor prices and stock across websites and Google Shopping.  ...</span><span data-truncate-content-toggle="">more</span></div>
+            <ul><li>Competitor Monitoring: track prices and availability</li><li>Automatic matching of your competition</li></ul>
+          </div>
+          <div data-controller="accordion">
+            <p>Categories</p>
+            <div data-accordion-target="wrapper">
+              <div class="tw-flex"><div><a href="https://apps.shopify.com/categories/pricing-optimization/all?surface_detail=pricemole">Pricing optimization</a></div><button>Show features</button></div>
+              <div class="tw-h-0"><div><p>Pricing management</p><ul><li><a href="https://apps.shopify.com/categories/pricing-optimization/all?feature_handles%5B%5D=cf.pricing_rules">Pricing rules</a></li><li><a href="https://apps.shopify.com/categories/pricing-optimization/all?feature_handles%5B%5D=cf.auto_repricing">Auto-repricing</a></li></ul></div></div>
+            </div>
+            <div data-accordion-target="wrapper">
+              <div><p>Data access</p></div>
+              <div><p>This app needs access to customer names and email addresses to send price alerts.</p></div>
+            </div>
+          </div>
+        </section>
+      </div>
+    </div>
+  </div>
+  <div class="tw-pb-xl">
+    <section id="adp-pricing"><h2>Pricing</h2><p>Starter</p><h3>$99 / month</h3><ul><li>Track 100 Products</li><li>Prices crawled 4x per day</li></ul></section>
+    <section id="adp-reviews">
+      <div class="tw-grid">
+        <div class="tw-col-span-full md:tw-col-span-3 md:tw-sticky md:tw-top-navOffset--desktop">
+          <h2><span>Reviews</span> <span>(34)</span></h2>
+          <div>Overall rating</div><div aria-label="4.9 out of 5 stars">4.9</div>
+          <ul><li><div aria-hidden="true">5</div><span>91% of ratings are 5 stars</span></li></ul>
+        </div>
+        <div class="tw-col-span-full md:tw-col-span-9">
+          <div id="review-1"><div>November 5, 2026</div><p>We tried a few different matching apps, and this one has worked the best, by far. The team is very responsive.</p><div>Luggage Pros</div><div>United States</div></div>
+        </div>
+      </div>
+    </section>
+    <div class="tw-grid">
+      <div class="tw-col-span-full lg:tw-col-span-3 lg:tw-sticky lg:tw-top-navOffset--desktop"><h2>Support</h2><p>App support provided by PriceMole.</p></div>
+      <div class="tw-col-span-full lg:tw-col-span-8"><section id="adp-developer"><p>Launched</p><p>September 8, 2017</p></section></div>
+    </div>
+    <section id="adp-similar-apps"><h2>More apps like this</h2><a href="https://apps.shopify.com/shopify-smart-pricing?surface_detail=pricemole">Shopify Smart Pricing</a><p>Boost profit with AI-driven price tips</p></section>
+  </div>
+  <div class="tw-pt-lg"><div><h2>Want to add an app?</h2><a href="https://admin.shopify.com/signup?signup_page=pricemole">Try Shopify free for 3 days</a></div></div>
+</main>
+<footer><h6>App categories</h6><a href="/categories/sales-channels">Sales channels</a></footer>
+</body>
+</html>
--- a/src/rust/html2md/src/elements/headings.rs
+++ b/src/rust/html2md/src/elements/headings.rs
@@ -21,7 +21,14 @@
     if level <= options.max_heading_level as usize && level < HEADING_PREFIXES.len() {
         output.push_str(HEADING_PREFIXES[level]);
         convert_inline_content(sel, output, options, depth);
-        output.push_str("\n\n");
+        // snitchmd: a blank line would end the list item; the next line is
+        // indented to stay in it.
+        if super::blocks::in_list_item(sel) {
+            output.push('\n');
+            output.push_str(&options.list_indent().repeat(depth + 1));
+        } else {
+            output.push_str("\n\n");
+        }
     } else {
         // Heading level exceeds max_heading_level, convert to paragraph
         convert_inline_content(sel, output, options, depth);
--- a/src/rust/html2md/src/elements/blocks.rs
+++ b/src/rust/html2md/src/elements/blocks.rs
@@ -65,6 +65,11 @@
     Context::Block
 }
 
+/// snitchmd: whether a break after `sel` must keep the text in a list item.
+pub(crate) fn in_list_item(sel: &Selection) -> bool {
+    context(sel) == Context::ListItem
+}
+
 /// snitchmd: separates a block from what comes before it, as its context allows.
 pub(crate) fn block_start(
     sel: &Selection,
--- a/src/rust/html2md/src/lib.rs
+++ b/src/rust/html2md/src/lib.rs
@@ -918,6 +918,15 @@
     }
 
     #[test]
+    fn test_heading_in_list_item_keeps_the_item_together() {
+        assert_eq!(
+            html_to_markdown("<ul><li><h4>Sensitive data</h4><p>Name, email</p></li><li><h4>Device</h4><p>IP</p></li></ul>"),
+            "- #### Sensitive data\n  Name, email\n- #### Device\n  IP\n"
+        );
+        assert_eq!(html_to_markdown("<ul><li><h4>Only</h4></li></ul><p>after</p>"), "- #### Only\n\nafter\n");
+    }
+
+    #[test]
     fn test_link_without_text_is_dropped() {
         assert_eq!(html_to_markdown(r#"<p>a <a href="/u/x"></a> b</p>"#), "a b\n");
         assert_eq!(html_to_markdown(r#"<p>a<a href="/c/1">  </a>b</p>"#), "a b\n");
```
