Review scope is uncommitted changes over 475ab24. Files are rules.json, tests/rules.bats, patches/lightpanda.patch, and the seven listed engine files. I will inspect the current files and relevant converter code read-only.
revise

1. **P1 — Heading continuation can corrupt subsequent fenced code.**

   `3rdparty/lightpanda/src/rust/html2md/src/elements/headings.rs`, lines 26–28

   ```rust
   if super::blocks::in_list_item(sel) {
       output.push('\n');
       output.push_str(&options.list_indent().repeat(depth + 1));
   ```

   This indents the next block’s first line regardless of its type. For this input

   ```html
   <ul><li><h4>Title</h4><pre>x</pre></li></ul><p>after</p>
   ```

   the converter emits

   ````markdown
   - #### Title
     ```
   x
   ```

   after
   ````

   The opening fence belongs to the list item. The unindented body ends that item, and the closing fence becomes a new document-level opener. CommonMark consequently renders `after` as code. Previously, the fences were balanced outside the list.

   **Fix** continuation indentation must account for the following block. Indent fenced blocks in full rather than only their opening line. Add this input as a regression and assert that `x` remains code while `after` remains a paragraph.

Source-traced finding. Command-execution tools were unavailable for independent reproduction.