Review scope is the SIT-032 plan, not a code diff. Inspection covers rules.json, the extractor serializer and wrapper, relevant tests, and the task specification. No live n8n requests are needed.
Only file-reading tools are exposed in this session. This is a direct source review rather than a Rejudge panel run.

The named source files under inspection are `rules.json`, `3rdparty/lightpanda/src/browser/dump.zig`, `3rdparty/lightpanda/src/browser/trafilatura.zig`, `3rdparty/lightpanda/src/browser/site_rules.zig`, `3rdparty/lightpanda/src/lightpanda.zig`, `3rdparty/lightpanda/src/rust/trafilatura/src/lib.rs`, `tests/rules.bats`, `Justfile`, and `docs/sites.md`.
The main issues are unapproved content exclusions and selectors that treat headingless sections as disposable. One source-level contradiction is confirmed. `--html-output` saves the extractor input, so the proposed retagging would change that file.

Additional inspected sources include `3rdparty/lightpanda/src/site_rules.zig`, `3rdparty/lightpanda/src/snitchmd.zig`, `3rdparty/lightpanda/src/rust/trafilatura/Cargo.toml`, `3rdparty/lightpanda/Makefile`, the Shopify and Datarade HTML fixtures, and the SIT-032 request and supervisor log.
## Revise

The extractor-only approach fits the permitted implementation boundary. The blockers are unapproved content loss and overly broad removal selectors.

### P1 — Scope and content exclusions need approval

The task covers `n8n.io/integrations/...`. The plan covers only pair pages and explicitly leaves the known-broken single-app layout unchanged. Pair-only scope requires a supervisor decision.

The plan also excludes the how-to-connect content and integration descriptions because extraction drops them. An extractor defect explains missing content but does not establish that the content is disposable. Either retain it or obtain approval for partial coverage. Excluding it from the retention oracle cannot prove completeness.

### P1 — Headingless sections are not necessarily chrome

These proposed selectors infer content ownership from incidental structure.

```css
section:not(:has(h1, h2, h3))
section:has(a.type-action-label):not(:has(h1, .section-header))
```

The first deletes any paragraph-only subsection, including one nested inside otherwise retained content. It also deletes sections headed with H4–H6. The second can delete useful content containing an action link and an ordinary heading without `.section-header`.

Target identifiable promotional components instead. Add an offline fixture containing a headingless content subsection that must survive. The named component-class selectors are otherwise preferable to sample-text matching.

### P2 — A heading ancestor does not identify a heading-label button

The proposed button transformation also preserves heading controls such as Copy or Share buttons beside a title. That changes extraction globally.

Limit the transformation to the supported whole-heading button pattern, and test a heading with a separate action button that remains excluded.

Retagging section headers is reasonable. Including `aside`, `nav`, and ARIA sectioning ancestors needs negative extraction tests proving that their chrome remains excluded. Reusing the shell-classification helper alone does not establish that.

### P2 — The unchanged HTML-output claim contradicts production code

The plan says `--html-output` stays unchanged. It currently saves the extractor input.

`3rdparty/lightpanda/src/browser/trafilatura.zig`

```zig
try fill(result, frame, bytes, md, out.title.slice(), out.page_type.slice(), out.quality);
```

`3rdparty/lightpanda/src/snitchmd.zig`

```zig
if (opts.html_output) |path| {
    try std.Io.Dir.cwd().writeFile(lp.io, .{ .sub_path = path, .data = result.html });
}
```

Therefore retagging changes saved HTML. Correct the compatibility statement and keep saved HTML identical to extractor input. A separate raw-HTML serialization path would be unnecessary scope.

### P2 — Validation needs narrower exemptions

- “Allowed missing … CTA/button texts” must not exempt FAQ questions, which are themselves button text. Identify actual tab and CTA nodes explicitly. Add a missing-question negative control alongside the missing-answer control.
- Markdown parser success is insufficient because malformed-looking constructs can parse as ordinary text. Assert expected heading, link, and table structure. Check retained link destinations and table cell values, not only visible words.
- A blanket ban on literal `#` or `**` text can reject legitimate source content. Make those checks source-aware.
- Run corpus regressions through the production serializer. Cheerio transformations establish intended behavior, not equivalence with the Zig implementation.

### Keep

- The `n8n-demo` guard is reasonable for the described DOM. Make the listing-preservation fixture mandatory because `/workflows/*/` demonstrably matches category routes. Verify selector behavior in Lightpanda, not only Cheerio.
- Keep invented-text fixtures, full expected Markdown, independent retention checks, harness reproduction, and clean patch replay.
- Keep the three-request live validation scheme and unchanged fetch defaults.
- Fixing the general heading-wrapping-link converter defect is unnecessary when the offending cards are correctly classified as unrelated content.

The reported offline output sizes and 13-page equivalence remain author-provided evidence in this file-only review.