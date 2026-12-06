Review scope is the SIT-036 plan, current Markdown filtering, rule matching, and relevant tests. I’ll check content-loss risks and compatibility. Command execution and Rejudge are unavailable in this session.
**revise**

Keep the served-Markdown route. The proposed deletion rules need tighter boundaries and backward compatibility.

## Findings

**P0 — None identified.**

**P1 — Older binaries can delete the discussion.**

The proposed community rule uses the existing removeSections field alongside new fields. In `/Users/syabro/code/labs/snitchmd/3rdparty/lightpanda/src/site_rules.zig`, parsing explicitly ignores unknown fields.

```zig
const file = try std.json.parseFromSliceLeaky(File, arena, bytes, .{ .ignore_unknown_fields = true });
```

A binary supporting today’s removeSections semantics will ignore removeBlocks and removeImages but still remove the summary through post 14’s H1, or through the entire discussion on the second check URL.

Concrete fix. Put the bounded summary removal entirely behind a new field that older readers ignore. Alternatively, raise the rules version and supported version together. Add a compatibility check against the current cutter. Releasing the binary first does not protect binaries that remain installed.

**P1 — Arbitrary HTML must not redefine existing section boundaries.**

In `/Users/syabro/code/labs/snitchmd/3rdparty/lightpanda/src/rust/trafilatura/src/sections.rs`, the existing boundary is explicitly another heading.

```rust
let end = found[i + 1..].iter().find(|(l, _)| l <= level).map_or(text.len(), |(_, r)| r.start);
```

An HTML comment or embedded `<div>` inside a removed section is not necessarily a template boundary. Stopping there would retain the remaining unwanted section. The 37 Apify samples establish sample compatibility, not compatibility with the field’s existing contract.

Concrete fix. Preserve removeSections unchanged. Make the new bounded removal opt-in and end it at the configured metadata-wrapper marker, not at any HTML block.

**P1 — Template matching currently deletes legitimate post content.**

The proposed `rules.json` removal is global.

```json
"removeBlocks": ["**URL:** ", "<div class=\"post-metadata\">", "</div>"],
```

A post’s ordinary top-level paragraph beginning with `**URL:** ` will disappear. Similarly, when the generated summary is absent, a user’s own `## AI-generated summary` heading becomes the first matching section and gets removed. Testing these strings inside lists does not cover the actual failure.

Concrete fix. Restrict topic-metadata and summary removal to the preamble before the first post-metadata wrapper. Restrict wrapper removal to metadata regions. Add fixtures with no generated summary and matching paragraphs/headings inside post bodies, asserting that those bodies survive unchanged.

**P2 — Acceptance checks should distinguish template junk from author content.**

Zero HTML blocks or image tokens is not a general definition of clean Markdown. Authors can supply valid raw HTML and content images. Also, counting author/date paragraphs does not prove that their bodies survived.

Concrete fix. Assert removal of the specific template regions and preservation of each ordered post body. Include the no-summary collision cases, an image-only reply, and an HTML block inside an ordinary removable section. Keep the existing exact-output and production-FFI checks.

## Product recommendations

1. **Topic metadata — Drop it.** Remove only the header paragraph before the first post. Preserve each post’s author and absolute date.

2. **Images — Remove avatars only.** Preserve screenshots and image-only links. A filename-like alt text does not make the underlying image disposable. Metadata-region scoping is a generic way to distinguish avatars from body images. `--include-images` should not restore template avatars.

3. **Single-post URLs — Keep out of scope.** The task explicitly names `/t/<slug>/<id>`. Use exactPath, retain the negative matching test, and document that numbered post URLs and pagination beyond the served page are not covered.