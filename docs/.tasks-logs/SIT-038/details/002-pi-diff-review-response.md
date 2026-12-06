Review scope is uncommitted changes against cccf18d.

- rules.json
- tests/rules.bats
- docs/design.md
- patches/lightpanda.patch
- 3rdparty/lightpanda/src/lightpanda.zig
- 3rdparty/lightpanda/src/site_rules.zig
- 3rdparty/lightpanda/src/test_routes.zig
- 3rdparty/lightpanda/src/browser/tests/snitchmd/shopify_reference.md
- 3rdparty/lightpanda/src/browser/tests/snitchmd/shopify_bare.md
- 3rdparty/lightpanda/src/browser/tests/snitchmd/shopify_untitled.md

I’ll inspect both supplied diffs and the relevant current code. Command execution is unavailable, so test results cannot be independently rerun.
approve

No P0/P1/P2 findings in the supplied diffs.

The rule stays within the approved scope. Tests check exact article preservation, unchanged bare and untitled fixtures, and host/path boundaries. The generated patch includes all six engine-side files.

Static review only. Reported test, live-page and patch-replay results were not independently rerun.