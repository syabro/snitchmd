Review scope is the uncommitted changes over 850babc in rules.json, tests/rules.bats, docs/design.md, patches/lightpanda.patch, and these files under 3rdparty/lightpanda.

- src/rust/trafilatura/src/sections.rs
- src/rust/trafilatura/src/lib.rs
- src/site_rules.zig
- src/lightpanda.zig
- src/browser/trafilatura.zig
- src/test_routes.zig
- src/browser/tests/snitchmd/discourse_thread.md

The review is read-only.
The served-Markdown branch bypasses the new cutter when both new fields are empty, preserving the existing removeSections path. Next checks cover parser offsets and cut assembly. Command execution and Rejudge are unavailable in this session.
**revise**

## P1 — Indented code can trigger metadata removal

3rdparty/lightpanda/src/rust/trafilatura/src/sections.rs — top_level_blocks records code blocks without retaining their type.

```rust
Event::Start(tag) => {
    if depth == 0 {
        blocks.push(range.clone());
    }
```

pulldown-cmark’s indented-code ranges begin **after the indentation**. These two separate code blocks therefore match the shipped wrapper markers.

```markdown
    <div class="post-metadata">

A screenshot ![screen](image.png).

    </div>
```

The cutter deletes both code samples and the screenshot between them. This violates the requirement that code never matches and post images survive. The existing indented-code test puts both markers inside one block, so it misses this case.

**Concrete fix.** Retain block types. Restrict unwrap matching to HTML blocks and exclude code blocks from removeRanges matching. Add the example as a regression test asserting no match and byte-identical output.

Verification is limited to source inspection. Command execution is unavailable.