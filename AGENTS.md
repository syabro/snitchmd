## Git approval

In this repository, an explicit command to commit, push, or release (for example, «коммить», «пушь», or «релизь») is approval for that action and the steps it requires. Proceed without a second confirmation or preview approval. A commit request alone does not authorize a push. If the scope or destination is unclear, ask only for the missing detail. Verify the GitHub account before a push or release.

## Website design

Before changing `website/index.html`, `website/tokens.css`, or landing page assets, read `DESIGN.md`.

## README and Open Graph images

When the landing page logo, headline, or intro changes, render the updated header from `website/index.html` and include these images in the same change:

- `website/hero-light.png` and `website/hero-dark.png` are the light and dark README banners. Capture the wordmark and intro in each theme, with enough space on the left for the lightning icon.
- `website/og.png` is the 1280×640 dark social preview. Keep the site and repository URLs in the footer.

Open all three PNGs before publishing and check that the lightning icon, text, and OG footer fit without clipping.
