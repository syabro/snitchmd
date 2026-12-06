Review scope is the submitted SIT-038 plan against the current working tree.

Files inspected will be rules.json, docs/design.md, docs/sites.md, Justfile, tests/rules.bats, and the Lightpanda sources lightpanda.zig, site_rules.zig, test_routes.zig and rust/trafilatura/src/sections.rs.
approve

The existing-field approach is appropriate. No P0 or P1 findings. Keep Markdown negotiation, exact-host isolation and byte-preservation of the article.

1. **P2 — Narrow the passthrough claim.** “No frontmatter means unchanged” is stronger than the range guarantees. A thematic break before the first H1 can trigger deletion without YAML frontmatter. Document the observed frontmatter-plus-H1 shape and the known exceptions. Do not describe this as YAML-aware stripping.

2. **P2 — Add the missing no-H1 fixture.** The plan promises unchanged output when frontmatter has no following H1, but the Shopify fixtures cover only normal frontmatter and an H1-first bare page. Add a frontmatter-bearing fixture without H1 and assert unchanged output through both result and direct-writer paths.

3. **P2 — Qualify the Markdown validation.** CommonMark parsers accept unterminated fences and render malformed inline syntax as text. Parsing alone does not establish formatting correctness. Explicitly verify fence closure. Treat the absence of setext headings, HTML blocks and indented code as observations about these samples, not universal validity requirements. Keep byte-equality as the content-preservation check.

## Product recommendations

- **Q1 — Accept the source-formatting defects.** Document that escaped code, links and HTML remain as Shopify supplied them. A retained URL is not necessarily a clickable link. No rewrite field for this task.
- **Q2 — Keep the empty reference item.** It is present in Shopify’s article markup. Removing it does not justify an engine extension.
- **Q3 — Keep `/docs/api/`.** Extending to guides changes the task scope despite similar frontmatter.
- **Q4 — Keep all language variants.** They are reference content, not navigation.

Code inspection supports the approach. Live measurements and corpus prototype results are taken from the review request.