Review boundary is uncommitted changes over dc0941d. Files under review

- rules.json
- tests/rules.bats
- patches/lightpanda.patch
- 3rdparty/lightpanda/src/lightpanda.zig
- 3rdparty/lightpanda/src/browser/tests/snitchmd/clay_integration.html
- 3rdparty/lightpanda/src/browser/tests/snitchmd/clay_template.html
approve

No P0, P1 or P2 findings.

The selectors fit action integrations and template-detail pages without affecting other hosts. Exact-output tests exercise the shipped rules and production extractor. The nested-section test catches removal of the description alongside resources.

Static review only. The reported full-suite results, mutation controls and live checks were not independently rerun because command execution was unavailable.