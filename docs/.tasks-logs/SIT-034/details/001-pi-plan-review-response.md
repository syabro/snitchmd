revise

The two-rule approach fits the measured layouts. No engine change is justified.

## P0

None found.

## P1 — Resolve the reduced integration scope

The task in docs/sites.md promises

> Clay integration (`clay.com/integrations/...`) and template (`clay.com/templates/<slug>`) pages return only their own content as clean valid Markdown.

The proposed rule covers only `/integrations/action/*`. Listing other integration layouts as “not covered” documents the gap but does not authorize narrowing the task.

**Concrete change** — Obtain the supervisor’s explicit acceptance of action-only coverage before coding. Record that decision in the acceptance scope. Do not broaden the selector to uninspected provider, data-point or index layouts.

## P2 — Bound the template section removals

The proposed selectors match every qualifying ancestor section

```css
section:has(.resources_swiper)
section:has(.shared-table-embed)
```

Removals run before content selection. An outer section containing both the description and resources would therefore disappear with the description. SIT-033 already demonstrated this failure mechanism with another ancestor selector.

**Concrete change** — Anchor removals to the observed centre-column child sections

```css
main .layout_column.is--center > section:has(.resources_swiper)
main .layout_column.is--center > section:has(.shared-table-embed)
```

Add a fixture case with an enclosing section. Its H1 and description must survive while resources disappear.

## P2 — Test the template selectors independently

Disabling both removals proves the resource removal matters, but says nothing about the iframe removal. The worker log states that omitting the iframe removal produces byte-identical Markdown.

**Concrete change** — Disable each removal separately. Keep the iframe removal only if a production-extraction fixture demonstrates a required effect. Otherwise delete it. Also disable only the template content selector to verify that the fixture detects leaked sidebar metadata.

## P2 — Separate retained content from absence markers

Breadcrumbs contain the current page title, which must remain as H1. Checking every breadcrumb text node for absence would contradict retention. Generic sidebar words can also occur legitimately in the description.

**Concrete change** — Check breadcrumb-only links or complete normalized breadcrumb blocks, not every constituent text node. Compare retained links as Markdown-parsed label/destination pairs, rather than merely checking whether each href occurs somewhere.

## Product opinions

1. **Integration scope** — Support action pages only for this change, with explicit supervisor acceptance. Unknown layouts should remain untouched. The request budget is not a reason to guess their selectors.

2. **Template sidebar** — Drop it. Avoid positional selectors to salvage selected metadata. State explicitly that use cases, roles and author are omitted alongside the broken provider labels. They are metadata, not all page chrome.

3. **Other provider actions** — Drop them. They describe different actions and are related navigation, not the current action’s content.

Flat overview paragraphs and existing relative-link behavior are acceptable here. Keep the nine-fetch validation plan and the engine unchanged.