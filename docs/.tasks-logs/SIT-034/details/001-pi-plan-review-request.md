# Plan review request: SIT-034

You are a read-only reviewer. Review the plan below for the snitchmd project (repo root is the current directory). Read any file you need (`AGENTS.md`, `docs/design.md`, `rules.json`, `tests/rules.bats`, `3rdparty/lightpanda/src/lightpanda.zig`, `3rdparty/lightpanda/src/browser/tests/snitchmd/`, earlier logs in `docs/.tasks-logs/SIT-032/` and `SIT-033/`). Do not change files.

Answer with: verdict (`approve` / `revise`), then findings labelled P0 (plan is wrong / breaks something), P1 (must change before coding), P2 (should change), each with the reason and the concrete change. Also give your opinion on the three product questions at the end.

## Task

> - [ ] SIT-034 Return clean valid Markdown for Clay integration and template pages
> Clay integration (`clay.com/integrations/...`) and template (`clay.com/templates/<slug>`) pages return only their own content as clean valid Markdown.
> DoD: `snitchmd <url>` on these pages returns only the main content as valid Markdown. Check on:
> - `https://www.clay.com/integrations/action/create-personalized-landing-page-prismic`
> - `https://www.clay.com/templates/auto-generate-personalized-landing-pages-for-all-prospects`
> - `https://www.clay.com/templates/automate-pre-meeting-notes-in-notion`

Batch constraints (from the worker brief): fix for the page class, not literal strings of the samples; smallest complete change; rule fields only from the existing set (`host`, `path`, `waitFor`, `content`, `remove`, `stylesheets`, `pageType`); fewer than 10 clay.com requests for the whole task; fetch only with `dist/snitchmd`; live bats tests are run one by one with `-f`.

## Part 1. Existing code and measured facts

- `acceptsMarkdown()` in `src/lightpanda.zig`: the `Accept: text/markdown` request is sent only when no rule matches (`!opts.rule.any()`) and no selector/script options are set. A server Markdown answer is passed through as is; CSS `content`/`remove` cannot touch it.
- `docs/design.md`: a `content` selector that matches nothing falls back to the whole page. Rule path: host compared after dropping `www.`, path segments matched as a prefix, `*` matches one segment.
- clay.com answers the default request with its own Markdown (`title="" quality=null`). Measured today with `dist/snitchmd` (repo `rules.json`, no clay rule):
  - Default path: integration 5874 chars, templates 4493 / 4348. Each has YAML frontmatter (markdown-it CommonMark parses it as a thematic break plus a setext H2 `description: …`), a GTM banner link, breadcrumbs, a JSON-LD `WebSite` block in a ```` ```json ```` fence, six resource cards with each link doubled, decorative images. Integration page: `Data strength` / `No items found.` (hidden on the site by Webflow's `w-condition-invisible` class), "Other actions with Prismic" card, "Support docs & guides", "Get help from our experts". Templates: the sidebar printed twice (a hidden `dialog#integrations-popover` above the H1 and the right column), `Close`, `Overview`, `Duplicate`, `Dynamic label` placeholder chips. All own content is present.
  - HTML path (`--wait-selector body`): integration 2079 chars, no H1, intro or overview: they are in `section.integrations-template_hero`, a sibling before `main#main`, and rs-trafilatura takes `main` (other actions, resources, help cards). Templates 2252 / 2154: H1 and description kept, resource cards and the sidebar added.
- DOM, integration action page: `div.page-wrapper` > nav, `div.resource-breadcrumbs`, `section.integrations-template_hero` (h1, intro `p`, overview grid of `.col` blocks each with a `.sidenav_left-label` label and chips or links; the Data strength col has `w-condition-invisible` and a `.w-dyn-empty` "No items found."), `main#main` (three sections: other actions of the same provider, resources slider, help cards), footer.
- DOM, template page: `dialog#integrations-popover` (hidden sidebar copy), `main#main` > breadcrumbs, `div.new_columns-body` > `div.layout_column.is--center` (sections: hero with h1 and an `Overview` popover button; `section` with `.shared-table-embed` iframe and a `Duplicate` overlay; `section` with `.w-richtext` description; `section` with `.resources_swiper` "Learn with our resources") and `div.layout_column.is--right` (Duplicate CTA, `.sidenav_item` blocks providers / use cases / roles / author).
- Corpus (`.local/motherlode/`, older captures of the server Markdown): 10 template pages, all with the same shape; 1 integration page (the check URL). No provider (`/integrations/data-provider/<slug>`), data point (`/integrations/data-points/<slug>`) or index page samples; their layouts are unknown.
- Offline method: HTML saved by `--html-output` without a rule; cheerio applies the candidate rule; a class filter drops `:` tokens like the engine; the SIT-032 harness (`trafilatura_markdown` of the current wrapper) converts. Harness output equals live HTML-path output on all three pages.
- Offline results:
  - Integration, `content: section.integrations-template_hero`, `remove: [".w-condition-invisible"]`: 979 bytes, `# Create Personalized Landing Page with Prismic`, intro, then label/value lines `overview` / `Action` / `Bring Your Own Account Required` / `type` / `HTTP API` / `pricing plan` / `All Plans` / `data input` / 8 links to `/integrations/data-points/…` / `Data output` / `AI Generated Response`. Without the removal, `Data strength` and `No items found.` stay. Same output for every `pageType`.
  - Templates, `content: main .layout_column.is--center`, `remove: ["section:has(.resources_swiper)", "section:has(.shared-table-embed)"]`: 608 / 488 bytes, H1, description `p`, ordered list, `p` with the Claybook link. Nothing else. Without the resources removal the six cards come back.
  - Keeping the template sidebar (content on `div.new_columns-body`) gives flat lines `providers` / `Dynamic label` ×1-3 / `use cases` / chips / `roles` / chips / `author` / `Clay Team`. `Dynamic label` is literal text in the DOM; providers and use cases blocks share the same component and differ only by position and label text.
  - markdown-it: both candidates give one H1, no code/HTML block, no empty heading, no literal markup.
- Existing test patterns: Zig fixture tests `fetch: the shipped <site> rule …` with `shippedRuleMarkdown(fixture, url)` and the full expected Markdown; cases in `fetch: shipped remove rules strip clutter without dropping article links`; live bats tests via `fetch_with_rules` in `tests/rules.bats`.
- clay.com requests used: 6 (3 default, 3 HTML path).

## Part 2. The plan

### Change

`rules.json`, two rules, no engine change:

1. `{"host": "clay.com", "path": "/integrations/action/*", "content": "section.integrations-template_hero", "remove": [".w-condition-invisible"]}`
2. `{"host": "clay.com", "path": "/templates/*", "content": "main .layout_column.is--center", "remove": ["section:has(.resources_swiper)", "section:has(.shared-table-embed)"]}`

A matching rule turns the Markdown request off, so these pages move to HTML extraction. `.w-condition-invisible` is Webflow's conditional-visibility class (display none on the site); removing it is the site's own hiding, not a text match.

Result per class: integration action page = H1, intro, overview label/value lines (type, pricing plan, data input links, data output). Template page = H1 and the description (rich text with lists and links). Dropped: frontmatter, banner, breadcrumbs, JSON-LD, related "Other actions" card, resources/help cards, sidebar/popover, Duplicate CTA and iframe.

### Tests

- Fixtures in `3rdparty/lightpanda/src/browser/tests/snitchmd/`: `clay_integration.html` (real structure and class tokens, invented text: nav, breadcrumbs, hero with h1, intro, overview cols including one `w-condition-invisible` col with `.w-dyn-empty`, `main` with an other-actions card, resources slider, help cards, footer) and `clay_template.html` (popover dialog, breadcrumbs, centre column with hero + Overview button, iframe section, rich-text description with `ol` and a link, resources slider section; right column sidebar; footer).
- Zig tests in `src/lightpanda.zig`: `fetch: the shipped clay rule keeps an integration action's hero and overview` and `fetch: the shipped clay rule keeps only a template's description`, full expected Markdown.
- Controls (rules restored from a copy and `cmp`-checked after each): removals replaced by a no-match selector → template test fails with resource cards, integration test fails with `Data strength`; content removed → integration test fails (hero lost).
- `tests/rules.bats`: live `clay integration action returns the hero and overview as clean Markdown` (check URL 1) and `clay template returns only the template description as clean Markdown` (check URL 3): output starts with `# `, exactly one `# ` line, no `---` frontmatter, no ```` ``` ```` fence, no `@context`, no resource-card lines (`### Clay University`, `[Learn with Clay]`), no `GTM engineering` banner, required parts (`data input`, a `/integrations/data-points/` link / the `1. ` list and the Claybook link). Each checked with stub `SNITCHMD` scripts on saved Markdown: the candidate passes, the default-path output fails.
- `just patch`, clean replay, `just test`, `just dev` (fresh copy of `dist/snitchmd`) before the live checks.

### Behaviour checks

- Live, rebuilt binary, repo `rules.json` via a scratch `XDG_CONFIG_HOME`: check URL 2 with `--no-cache --json --html-output` (fetch 7); check URLs 1 and 3 through the two bats tests with a wrapper that tees the Markdown and saves the HTML (fetches 8-9). Total clay.com requests: 9.
- Each live output must equal the offline candidate (harness on the live `--html-output` HTML).
- Markdown validity: markdown-it CommonMark parse; exactly one H1 and it is the first block; heading list exact; no code block, fence, HTML block, empty heading, literal markup absent from the source, no line starting `[#` or `](`.
- Retention from the HTML saved without the rule in step 1: every text node of `section.integrations-template_hero` outside `.w-condition-invisible` (integration), every text node of `h1` and `.w-richtext` (templates) appears in the output, 0 missing; every link `href` in those blocks kept. Negative controls: the output with one data-input link removed and with one list item removed must report a missing item.
- Absence: frontmatter, banner, breadcrumbs, JSON-LD, resource cards, `Other actions with`, `Dynamic label`, `Previous Next`, `Duplicate this template` — 0 hits, by component text taken from the saved HTML, not hard-coded strings.
- No engine change, so no engine A/B on other sites.

### Docs

`docs/sites.md`: SIT-034 `[x]` with an `**Implemented:**` block (rules, sizes, not covered). `docs/design.md` unchanged (no new pipeline behaviour or rule field).

## Part 3. Assumptions (mine, not verified)

1. All `/integrations/action/<slug>` pages use the same Webflow CMS template as the check URL (one sample only; the budget does not allow more). Evidence: Webflow renders one collection with one template; the template pages in the corpus are all identical in shape.
2. `section:has(.resources_swiper)` and `section:has(.shared-table-embed)` match on Lightpanda (`:has` with a descendant, not `:has(> …)`); checked on the real binary in the fixture test.
3. Label/value lines in the integration overview (`type` / `HTTP API`) are acceptable as flat paragraphs: the site has no `dl`/table, and turning them into `**type:** HTTP API` would need an engine change. Valid Markdown either way.
4. Relative links (`/integrations/data-points/…`) are the HTML path's existing behaviour on every site, not in scope.
5. `.w-dyn-empty` ("No items found.") outside a `w-condition-invisible` block is not removed: no sample shows it in the kept content.

## Product questions (for the supervisor; give your opinion)

1. Scope of `clay.com/integrations/...`: the pattern also covers `/integrations/data-provider/<slug>`, `/integrations/data-points/<slug>` and the `/integrations` index, whose layouts I have not seen (no corpus samples, no budget). Plan: rule only on `/integrations/action/*`, the others named as not covered.
2. Template sidebar (providers, use cases, roles, author): dropped. Providers are placeholder `Dynamic label` text and cannot be removed by component; keeping the rest would need a position-based selector. Recommended: drop the sidebar.
3. Integration "Other actions with <provider>" cards: dropped as related links, not the page's own content.
