Review scope is the uncommitted changes over 4c12ce2 in rules.json, tests/rules.bats, patches/lightpanda.patch, and these engine files under 3rdparty/lightpanda.

- src/rust/html2md/src/converter.rs
- src/rust/html2md/src/elements/inline.rs
- src/rust/html2md/src/elements/blocks.rs
- src/rust/html2md/src/utils.rs
- src/rust/html2md/src/lib.rs
- src/lightpanda.zig
- src/browser/tests/snitchmd/reddit_post.html

I will inspect the current files and affected conversion paths. Only read tools are available, so reproductions will be traced through the source rather than executed.
revise

1. **P0 — Literal numbering becomes a Markdown list.**

   3rdparty/lightpanda/src/rust/html2md/src/converter.rs, lines 150–162

   ```rust
   let words = text.split_ascii_whitespace().collect::<Vec<_>>().join(" ");
   ```

   Trailing whitespace is removed before escaping and restored afterward.

   ```rust
   if text.ends_with(|c: char| c.is_ascii_whitespace()) {
       output.push(' ');
   }
   ```

   The escaper needs that following space to recognize ordered-list markers and `+`. With production escaping enabled, this input exposes the regression.

   ```html
   <p>1. <strong>First choice</strong></p>
   ```

   Source-traced output is `1. **First choice**`, an ordered list. Expected output is `1\. **First choice**`, preserving the paragraph and literal numbering. `<p>+ <code>x</code></p>` similarly becomes an unintended bullet.

   Preserve the normalized trailing space through escaping, or supply it as lookahead. Add regression tests with markers immediately before inline elements.

Reproductions were traced through the source. Execution tools were unavailable.