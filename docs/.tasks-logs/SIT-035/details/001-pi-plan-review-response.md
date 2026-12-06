Review scope is the SIT-035 plan, not an implementation diff. Inspection covers rules.json, docs/sites.md, docs/design.md, the batch brief, the relevant Lightpanda sources, and tests/rules.bats. No live fetches.
revise

Keeping Apify’s server Markdown is justified. The proposed whole-document heading deletion is not yet safe enough to guarantee retention of the actor’s content.

### P0

None.

### P1 — Protect author-owned sections

Exact heading text does not establish ownership. A README can contain a real `## How to integrate an Actor?` section, which the proposed rule would delete. This failure does not require an author H1, so the observed heading demotion does not prevent it.

**Fix.** Restrict the platform H2 removals to the region before `# README`. Identify reliable platform boundaries for the API and changelog removals. Add fixtures containing matching headings inside the README and require their content to survive. The absence of README H1s in 36 snapshots is evidence, not a guarantee.

### P1 — Fence awareness is insufficient for Markdown block context

Raw HTML is explicitly retained. A heading-shaped line inside an HTML comment is not an ATX heading.

```markdown
# README
<!--
# API
-->
## Usage
Keep this actor documentation.
# Actor input Schema
```

The planned scanner would delete from the comment’s `# API` through the real Usage section, stopping at the schema heading.

**Fix.** Determine actual heading blocks before selecting removal ranges. Use CommonMark block parsing with source offsets, or define conservative handling of raw HTML that preserves uncertain content. Remove source ranges without reserializing retained content. Include this fixture and mixed-length fence cases.

### P1 — Do not silently remove the primary content of API subpages

The proposed `/*/*/` rule matches `/api` and other descendants. Identical server responses do not establish identical extraction intent. On an API URL, API documentation is primary content rather than incidental page material.

**Fix.** Scope this rule to canonical two-segment actor pages using a backward-compatible exact-path matching option. Keep existing prefix matching unchanged. Test canonical URLs, trailing slashes, queries and descendant exclusions. Broader subpage cleanup needs a separate product decision.

### P2 — Correct the validity and retention assertions

Two planned assertions conflict with retained content.

- “No literal markup outside code” would reject the permitted README HTML banner.
- Fence tokens cannot equal only the README fences while retaining the fenced input-schema example. Both check-page snapshots contain that example outside the README.

Even fence-line counts also do not prove correct closure.

**Fix.** Parse with CommonMark HTML support. Compare retained HTML blocks and fenced blocks from **all retained sections**, including schemas. Verify fence delimiters and content, not parity alone. Keep blank-line normalization confined to deletion boundaries.

### P2 — Exercise both served-Markdown output paths

The fixture should explicitly cover the result-bearing path used by CLI caching/JSON and the direct writer path. Testing one does not establish that both store and emit cleaned Markdown.

**Fix.** Run the negotiated fixture through both paths. Assert the stored result, emitted text, null quality, unchanged no-match behavior and filtering before output truncation. Include an HTML response proving the field is inert there.

### P2 — Reconcile the live-fetch budget

Two cleaned outputs, two fresh rule-free baselines and one Bats run require five additional requests. With six already used, that totals eleven, not nine.

**Fix.** Use the saved rule-free responses for offline production-implementation comparisons. Then perform two live acceptance fetches and one filtered Bats run. Total nine. Remove the additional fresh-baseline requirement.

### Product recommendations

1. **Keep input and output schemas.** They describe the actor’s own interface.
2. **Reject blanket subpage treatment.** Restrict this change to canonical actor pages. In particular, preserve API documentation on `/api`.
3. **Keep author HTML unchanged.** CommonMark permits HTML blocks. General HTML or image stripping is outside this task.

The HTML extractor defects can remain documented and deferred. They do not justify moving these actor pages away from the better server-Markdown path.