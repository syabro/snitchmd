# Diff review request: SIT-030

You review a code change. Read-only. Project root: the current directory (snitchmd, a CLI that fetches a page with a patched Lightpanda browser and prints the main content as Markdown). Lightpanda sources with the snitchmd patch applied are in `3rdparty/lightpanda`; `patches/lightpanda.patch` is generated from that tree.

Task (from `docs/sites.md`):

> - [ ] SIT-030 Return clean valid Markdown for Datarade data product pages
>   Datarade product pages (`datarade.ai/data-products/<slug>`) return only the data product as clean valid Markdown.
>
>   DoD: `snitchmd <url>` on these pages returns only the main content as valid Markdown. Check on the google-search-engine-ranking, german-multi-speaker and brazilian-companies product pages.

Approved plan and supervisor decisions (short):
- A `rules.json` rule for `datarade.ai` `/data-products/` with nine `remove` selectors (hero actions, trust subheader, gated sample preview, inactive tags, struck list price, pricing CTA, Related Searches section, the Related Products section heading, the sidebar).
- New generic rule field `stylesheets: true`: load the page's external stylesheets for matching pages so `white-space: pre-line` text keeps its line breaks; an explicit `--load-resources` on the command line wins. Changing the `fetch` default was not approved.
- New generic rule field `pageType` (validated values only): replaces rs-trafilatura's classifier. Needed because the classifier picks `product` on these pages (always on a page without related cards) and its PRODUCT profile extracts `.product-content`, a column without the H1.
- No Datarade-specific logic in engine code. Older binaries must keep working with the new `rules.json` (they ignore unknown fields: `ignore_unknown_fields = true` since v2.4.0).
- The related cards stay in the DOM: rs-trafilatura drops them by their id (`products_related_product_card_<uuid>`), and older binaries that ignore `pageType` keep the hero only while the cards are present.

## Scope

Uncommitted changes on top of commit 3595151.

- Repository files: `rules.json`, `tests/rules.bats`, `docs/design.md`, `patches/lightpanda.patch`. Diff of the first three: `docs/.tasks-logs/SIT-030/details/002-repo.diff`.
- Engine change (what the patch change does to the Lightpanda tree), as a unified diff against the tree built from the committed patch: `docs/.tasks-logs/SIT-030/details/002-engine.diff`. Files: `src/lightpanda.zig`, `src/site_rules.zig`, `src/browser/trafilatura.zig`, `src/rust/trafilatura/src/lib.rs`, new `src/browser/tests/snitchmd/datarade_product.html`. Full current files are in `3rdparty/lightpanda/`.

Read both diff files completely and the surrounding code where needed (`src/Config.zig` `LoadResources` and `Config.init`, `src/browser/Session.zig` `load_resources`, `src/browser/Frame.zig` `loadExternalStylesheet`, rs-trafilatura `Options.page_type` in the cargo git checkout if available).

## Checks already run

- `just test`: 2471 of 2471 (includes the new fixture tests, the Shopify, Upwork and Reddit fixture tests). With `stylesheets: false` the datarade fixture test fails on the description line; without `pageType` both datarade fixture tests fail.
- Old vs new wrapper (page type 0) on 9 saved reference pages: byte-identical Markdown.
- A pre-change binary loads the new `rules.json` without the "rules … ignored" warning.
- Live (rebuilt binary): german 10767 chars, brazil 12051, both one H1, valid CommonMark/GFM by markdown-it checks, retention against HTML saved without the rule complete; `bats tests/rules.bats -f 'datarade'` ok.
- Clean patch replay on pinned sources: the changed files byte-identical; wrapper builds there.

## Answer format

Verdict (`approve` / `revise`), then numbered findings with severity P0 (wrong result / breaks something), P1 (must fix), P2 (should consider), P3 (nit). For each: file and line, what is wrong, why, and the concrete fix.
