Review scope is uncommitted changes over a9a8ddb. Files under inspection are patches/lightpanda.patch, rules.json, tests/rules.bats, docs/design.md, and these files in 3rdparty/lightpanda.

- src/lightpanda.zig
- src/site_rules.zig
- src/browser/markdown.zig
- src/browser/trafilatura.zig
- src/test_routes.zig
- src/browser/tests/snitchmd/document360_article.md
- src/browser/tests/snitchmd/document360_home.md
- src/browser/tests/snitchmd/document360_bare.md
- src/browser/tests/snitchmd/document360_untitled.md

The supplied engine and repository diffs define the change boundary.
revise

### P1 — Result capture breaks byte-identical passthrough

3rdparty/lightpanda/src/browser/trafilatura.zig

```zig
try fill(result, frame, "", std.mem.trim(u8, text, " \t\r\n"), null, null, null);
return writeLimited(writer, result.markdown, opts.max_bytes);
```

The new text/plain path reaches this existing whitespace normalization. The single-URL CLI always captures a result, including without --json.

A response containing `"    lamp_id = 7\n"` has neither frontmatter nor H1. Direct output preserves it, but result capture removes the indentation, converting an indented code block into prose. Extra terminal blank lines also disappear. This violates the approved byte-identical condition.

The new bare and untitled tests exercise only the direct writer path, so they miss this difference.

**Concrete fix** — Preserve source whitespace for the new text/plain result path and adjust newline framing accordingly. Keep existing text/markdown behavior unchanged. Add result-capture and CLI/JSON cases with leading indentation and multiple terminal newlines.

### Answers to the review questions

1. No changed behavior found for text/plain without plainMarkdown or with DOM options. Both retain the extraction path.
2. The markdown.dump → markdown.writeSource substitution is output-equivalent for text/markdown. The previous dump immediately called the same writer. Byte limits, result normalization and JSON behavior remain unchanged.
3. Rule ordering and cuts cover the supplied article, home, missing-boundary and post-H1 thematic-break fixtures. Production-path byte preservation remains untested and fails as described.

Static review only. Execution tools were unavailable, so the reported test runs were not independently reproduced.