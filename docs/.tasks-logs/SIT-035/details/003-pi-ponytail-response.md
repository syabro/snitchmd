Проверяю только изменения из 003-engine.diff и 003-repo.diff. Файлы движка — site_rules.zig, lightpanda.zig, browser/trafilatura.zig, test_routes.zig, rust/trafilatura/src/lib.rs, rust/trafilatura/src/sections.rs, rust/trafilatura/Cargo.toml, Cargo.lock, browser/tests/snitchmd/apify_actor.md. Файлы проекта — rules.json, tests/rules.bats, docs/design.md.
## 1. Revert unrelated extractor-limitations additions — P3

File — docs/design.md, Pipeline item 4.  
Confidence — High.

Delete the newly added descriptions

> and it drops a heading whose `id` contains words such as `legal` or `login` (its text stays under the previous heading). A code block written as `<pre><div><pre><code>…` (apify.com) comes out as an empty fence.

The closest requirement is

> `removeSections` and `exactPath` are generic rule fields, documented in `docs/design.md`

These additions document unchanged HTML-extraction defects, not the new rule fields or their behavior. The instruction to change only the requested span also excludes adjacent documentation expansion.

Restore the original sentence about widget containers and one-row tables. Keep the documentation of removeSections, exactPath, and Markdown negotiation.

Loss — none in functionality or required documentation.

VERDICT: delete 1 items