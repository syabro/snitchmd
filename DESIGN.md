# Website Design System

Principles for `website/index.html`, `website/tokens.css`, and landing page assets.

## Visual language

- **Monochrome editorial.** Build hierarchy with type size, weight, spacing, and `--ink` / `--muted` contrast — not with borders, boxes, shadows, or color accents.
- **No decorative chrome.** Do not add card borders, top/bottom divider lines above blocks, gray tag pills or chips, shadows, or unasked highlight boxes.
- **Whitespace and alternating bands.** Separate page sections by alternating `--bg` and `--bg-alt` bands, and separate elements inside a band with whitespace alone.
- **Static by default.** Do not add modals, popups, or clickable wrappers to informational blocks; link directly to the source when a reference is useful.

## Tokens (`website/tokens.css`)

Never hardcode colors in `website/index.html`. Use tokens strictly by role:

- `--bg` / `--bg-alt` — alternating full-width bands (keep illustrated sections on their matching blend band).
- `--surface-code` — real shell commands and terminal output only, never labels or cards.
- `--surface-modal` — dialog backgrounds only.
- `--border` — structural containers (dialogs, social-card footer rule), not content grids.
- `--ink` / `--muted` — primary vs secondary text and monochrome icons.

## Typography

- **Fonts:** `Archivo` for headings, body text, and display numbers; `JetBrains Mono` for technical labels, commands, and tabular metrics; `Shantell Sans` only for hand-drawn margin annotations.
- **Uniform blocks.** Keep prose inside one block in a single font, size, and weight unless an explicit hierarchy level requires contrast. Do not invent unasked bold runs or mixed fonts.
- **Optical details.** Compensate left side-bearing on oversized display glyphs so their left edge aligns visually with adjacent text. Keep inline icons attached to their labels so icons never orphan on line wraps. Use standard bullets for feature lists.

## Layout and alignment

- **Center narrow grids.** When multi-column blocks are narrower than the container, center the grid as one unit with a balanced gap instead of stretching columns across `1fr` tracks or `space-between`.
- **Keep annotations clear.** Give margin annotations enough horizontal room so they do not clip or overlap neighboring columns; hide them only when the viewport cannot fit them cleanly.
- **No horizontal overflow.** Every breakpoint down to 320px must fit without horizontal scroll.

## Data and copy

- **Recognizable real examples.** Show well-known sites verified against the real binary, not synthetic benchmark pages.
- **Show scale honestly.** Write full un-abbreviated numbers when the magnitude drop is the point — abbreviating both sides to `K`/`M` flattens the visual contrast.
- **Cut repetition.** Do not repeat the same tool names, status markers, or raw URLs inside every item; omit the text label when a brand mark is already the name.
- **Terse English.** Plain, factual statements without meta-words or marketing filler.

## Assets and workflow

- **Trim empty art margins.** Crop excess transparent padding from raster illustrations symmetrically across light/dark pairs so theme toggles do not shift layout and band top/bottom padding stays symmetric. Align multi-column illustrations to a shared baseline instead of adding padding hacks.
- **Design before editing.** Decide hierarchy, alignment, and copy before changing HTML or CSS.
- **Inspect real renders.** Verify desktop, tablet, and mobile screenshots in both light and dark themes (alignment, wraps, icon pairing, band padding, zero console/overflow errors) before committing.
