revise

1. **P1 — Restrict accordion removal to listing categories.**

   The proposed selector is not category-specific.

   ```css
   [data-accordion-target="wrapper"] > div:not(:first-child)
   ```

   Combined with the prefix-matching `/*` rule, it applies to reviews, category, partner, and other non-root pages. Testing one reviews page does not establish safety across that scope.

   The existing 0rto snapshot also contains substantive “Data access” content, including customer data and store permissions. Its preservation is absent from the planned assertions. Whether those sections share this accordion controller remains unverified.

   Change B to target the verified listing-category container. Add fixture assertions that preserve an unrelated accordion and the listing’s permission details. No rule-schema extension is needed.

2. **P1 — Separate retention checks from post-removal conversion checks.**

   The same-fetch HTML saved by `--html-output` has already undergone rule removals. In 3rdparty/lightpanda/src/lightpanda.zig, this runs before output generation.

   ```zig
   try removeMatching(frame, opts.rule.remove);
   ```

   Later, 3rdparty/lightpanda/src/snitchmd.zig saves the extractor’s HTML.

   ```zig
   try std.Io.Dir.cwd().writeFile(lp.io, .{ .sub_path = path, .data = result.html });
   ```

   Therefore, comparing Markdown only against that HTML cannot detect content incorrectly deleted by the rule. Deleted review or pricing elements disappear from both sides.

   Change D to use the saved **unmodified rendered HTML** as the retention reference. Keep same-fetch filtered HTML for conversion checks. Extend C beyond plan names and review text to cover prices, plan features, developer replies, support links, and data-access content.

3. **P2 — Verify the generated patch from clean pinned sources.**

   The planned build uses the edited checkout. The Justfile command is

   ```sh
   cd {{lightpanda}} && make download-v8 && make build-dev
   ```

   Release builds instead reconstruct sources and apply patches/lightpanda.patch. A successful edited-tree build does not verify that the newly vendored crate, required benchmark files, manifests, and lockfile are all present in that patch.

   Add a clean patch-replay check after `just patch`, followed by the targeted Rust tests from the reconstructed tree. Preserve the existing dependency versions except changes required by vendoring.