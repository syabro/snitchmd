Review scope is the SIT-028 plan against the current converter, extraction pipeline, Reddit rules, tests, and build recipes. Read-only inspection of the files named in the plan.
revise

1. **P1 — Preserve leading spaces around inline wrappers.** Suppressing whitespace after opening markers loses word boundaries. For example, `<p>a<em> b </em>c</p>` would become `a*b* c`, rendering as “ab c” instead of “a b c”. Whitespace-only links can cause the same loss.

   In `3rdparty/lightpanda/src/rust/html2md/src/elements/inline.rs`, the opening marker precedes content conversion.
   ```rust
   output.push('*');
   let content_start = output.len();
   convert_inline_content(sel, output, options, depth);
   ```
   Change the plan to move **both leading and trailing** boundary whitespace outside wrappers, retaining a separator when an empty wrapper is removed. Add tests for leading spaces, whitespace-only wrappers between words, and the AutoModerator footer’s complete rendered text.

2. **P1 — Do not replace comment coverage with unique-author counts.** One author can write several comments. Author metadata can also survive while comment bodies disappear, which was the original SIT-025 defect.

   The existing check in `tests/rules.bats` counts distinct comment identities.
   ```bash
   comments="$({ grep -o '/comments/1wv889y/comment/[^ )]*' <<<"$output" || true; } | sort -u | wc -l)"
   [ "$comments" -ge 15 ]
   ```
   Replace this with comment-body assertions, not a near-25 author threshold. Add a persistent offline fixture containing multiple comments from the same author and verify that every expected body survives the shipped rule and production extractor.

3. **P1 — Replace the proposed validity heuristics with source-aware assertions.** Valid Markdown can contain text tokens with literal `**` or `# ` after escaping. Comments may legitimately contain H1 headings. Raw HTML text is also not necessarily a substring of Markdown. For example, HTML text “Use bold text” becomes `Use **bold** text`.

   Compare normalized source text against text reconstructed from parsed Markdown tokens. Assert emphasis around the intended footer words, not merely the presence of emphasis somewhere. Scope the single-title and chrome-removal checks to the known page structure rather than declaring additional headings or matching prose invalid.

4. **P2 — Verify the pre-wrap assumption before applying unconditional whitespace collapse.** Pre-wrap text does reach the ordinary converter paths. The dump protects newlines, not repeated spaces or tabs.

   In `3rdparty/lightpanda/src/browser/dump.zig`.
   ```zig
   while (lines.next()) |line| {
       try writer.writeAll("<br>");
       try writeEscapedText(line, writer);
   }
   ```
   Add a production-path regression case containing pre-wrap text with repeated spaces, tabs, and newlines. Establish whether horizontal whitespace already disappears upstream. Do not claim that converting newlines to `<br>` proves all meaningful whitespace is protected.