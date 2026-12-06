Review scope is the SIT-037 plan, not a code diff. Initial inspection covers rules.json, src/site_rules.zig, tests/rules.bats, docs/sites.md, docs/design.md, and the fork’s Frame.zig, lightpanda.zig, markdown.zig, trafilatura.zig and test_routes.zig. No live fetches are needed.
The global MIME inference is the main risk. Vary names cache-key inputs, not the selected response format. The root-page default also contradicts the required clean-output checks.

Additional source inspection covers Justfile, src/snitchmd.zig and src/rust/trafilatura/src/sections.rs in the engine fork. Frame.zig already retains response headers, so a separate Vary flag would duplicate existing state.
revise

### P1 — Vary does not establish that text/plain contains Markdown

Vary names request headers that affect cache selection. It does not prove that the server selected Markdown, or honoured the first Accept preference. A server can legitimately negotiate plain text against JSON and return text/plain with Vary: Accept.

The proposed fallback would reinterpret unrelated preformatted text and give it `quality = null`, making it cacheable without extraction-quality screening.

The existing alternate handling has stronger evidence. In 3rdparty/lightpanda/src/browser/markdown.zig

```zig
/// or text/plain response. The link already says the file is markdown, and
/// many servers send `.md` files as text/plain.
```

**Concrete change.** Make text/plain passthrough an explicit per-rule opt-in, excluded from the DOM-requiring fields. Existing fields cannot express this MIME decision. Enable it for documentation.g2.com and leave other hosts unchanged. Older binaries can ignore the new field and retain their current output.

Add an end-to-end fetch fixture proving that an unconfigured text/plain response with Vary: Accept stays fenced. A global heuristic instead needs an explicit owner decision acknowledging this ambiguity.

### P1 — The default root behaviour fails the stated acceptance checks

Keeping the tiles preserves the known indented code block, literal heading markers and expiring icon URLs. That contradicts both the root-page DoD and the plan’s own structural checks.

**Concrete change.** Adopt the root-only tile removal. Put its exact-path rule before the general host rule and include **both** the preamble cut and tile cut. Rules do not merge.

Update root retention checks to expect the source minus those two ranges, rather than byte equality with everything from the H1 onward. Add a root fixture and a root Bats acceptance test that retain the intro and recent-articles list while rejecting the malformed tile block.

### P2 — The proposed Frame flag duplicates existing response metadata

3rdparty/lightpanda/src/browser/Frame.zig already exposes the retained response headers

```zig
pub fn httpMetadata(self: *const Frame) HttpMetadata {
    return .{
        .url = self.url,
        .status = self._http_status,
        .headers = self._http_headers.items,
    };
}
```

**Concrete change.** If Vary remains useful as supplementary evidence, inspect these headers instead of adding another navigation field and reset path. Keep the served-Markdown decision separate from the document’s actual MIME type where practical.

### P2 — Exercise the actual fetch classification boundary

The current negotiation tests navigate pages and call the dump helper directly. The proposed classification lives inside the fetch results loop, so copying that test pattern would bypass the new behaviour.

**Concrete change.** Call the production fetch entry point for the positive, negative and DOM-option fixtures. Verify output and quality without manually changing the document content type.

### Product questions

- **Q1 — Choose (b).** Remove the root navigation grid with the exact-root rule. Losing six navigation links is an explicit, bounded tradeoff. Keeping the known malformed block does not satisfy this task. The two HTML-engine repairs are unnecessary for this scope.
- **Q2 — Keep the consulting paragraph.** It is authored article content. There is no demonstrated template boundary that justifies removing it.