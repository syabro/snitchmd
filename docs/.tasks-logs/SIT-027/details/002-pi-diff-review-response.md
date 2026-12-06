Review scope is the uncommitted changes above a325216. I will inspect rules.json, tests/rules.bats, patches/lightpanda.patch, all files under src/rust/html2md, the Rust manifest and lockfile, trafilatura/src/lib.rs, dump.zig, trafilatura.zig, lightpanda.zig, and job_card.html under 3rdparty/lightpanda. The review is read-only.
Two content-loss cases are visible in the code. The list-break guard treats numeric continuation text as an empty list marker, which can concatenate separate values. The serializer also replaces newlines inside inline code with br elements, but the code converter reads text only and discards those elements.
1. **P2 — Numeric list content loses separators.**

   In 3rdparty/lightpanda/src/rust/html2md/src/elements/blocks.rs, the break guard includes
   ```rust
   let marker = line.trim_end_matches('.');
   if line.is_empty() || line == "-" || (!marker.is_empty() && marker.bytes().all(|b| b.is_ascii_digit())) {
       return;
   }
   ```

   `<ul><li>Count<div>2</div><div>hours</div></li></ul>` consequently produces `2hours`. Both boundaries around the numeric continuation are suppressed because actual content is mistaken for an empty list marker.

   Suppress breaks only for the actual unwritten list prefix. Add regression cases for numeric continuations separated by div elements and br elements.

2. **P2 — CSS newline rewriting concatenates code and table content.**

   In 3rdparty/lightpanda/src/browser/dump.zig, the exclusion covers only
   ```zig
   .pre, .textarea => return false,
   ```

   However, 3rdparty/lightpanda/src/rust/html2md/src/elements/inline.rs reads inline code using
   ```rust
   let text = sel.text();
   ```
   and elements/tables.rs reads cells using
   ```rust
   let text = cell.text().trim().to_string();
   ```

   For example
   ```html
   <code style="white-space:pre-wrap">alpha
   beta</code>
   ```
   is serialized with an inserted br. Text collection discards that element, producing the single token `alphabeta`. Pre-wrapped table cells have the same content-loss path.

   Exempt code from newline rewriting. Make table-cell conversion preserve inserted breaks as explicit separators. Cover both through the production extraction path.

Static inspection only. Runtime test results are those supplied in the request.

VERDICT: revise