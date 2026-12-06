Scope is the supplied SIT-033 plan, not an implementation diff. Read-only checks cover rules.json, site_rules.zig, lightpanda.zig, tests/rules.bats, justfile, scripts/build.sh, docs/sites.md, docs/design.md, and the worker brief.
approve

No P0 or P1 findings. The rule-only change is proportionate. Five sampled pages support the selected template, and the planned live checks cover all required URLs within the request budget.

### P2 findings

1. **Test the bid removal independently.** Replacing all removals with a non-matching selector can fail solely because the duplicate budget returns. That does not demonstrate protection against the observed bid-list regression. Disable only the proposed rules.json selector `.ContentContainer:has(app-project-view-logged-out-bid-list)`, retain the other removals and content selection, and verify that the fixture exposes leaked bids through the production pipeline.

2. **Component uniqueness does not establish ancestor safety.** The proposed rules.json selectors `fl-grid:has(app-project-view-logged-out-signup-bid-form)` and `.ContentContainer:has(app-project-view-logged-out-bid-list)` match every qualifying ancestor, not necessarily the nearest one. Add a small nested-wrapper guard to the existing removal test. If it exposes deletion of the post, narrow the selectors using verified structural relationships.

3. **Qualify the client-block limitation.** “A rule cannot add it” exceeds the measurements. Selecting a common ancestor is supported, but the tested extraction configurations still discarded the client block. Document that observed limitation rather than declaring recovery impossible.

### Product decisions

- Leave client metadata outside this task and document the omission. Upwork’s retained client block does not create a cross-site requirement.
- Keep country subdomains outside scope.
- Keep escaped description markers. Converting plain-text markers into lists is unnecessary for this task.
- Skip unrelated live engine A/B checks because extraction behavior is unchanged outside the new rule.

Static repository inspection supports this verdict. The reported offline and live measurements remain worker-provided evidence.