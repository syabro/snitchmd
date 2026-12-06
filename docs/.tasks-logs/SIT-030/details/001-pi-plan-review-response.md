Reviewing the supplied SIT-030 plan read-only. I’m checking the rule, stylesheet defaults, extractor boundary, and test coverage against the current source.
revise

1. **P1 — Hero retention must not depend on recommendation cards.** The plan deliberately keeps cards because removing them loses the H1 and provider. That is a demonstrated failure, not merely a hypothetical risk. Thirteen snapshots do not establish that every product always has recommendations. Add a zero-card fixture and a project-owned extractor-input or wrapper fix that preserves the hero under product classification. Then remove the complete related-products section.

2. **P1 — Keep product-specific negatives out of the shared blacklist.** The plan requires every bats blacklist string to be absent on all three pages, including “Small Business”. The saved German product explicitly contains valid product information.

   .local/motherlode/snapshots/1ca7d228-61c6-4ec4-bd91-8e7af4cf3f05.md

   > This product is best suited if you’re a Small Business, Medium-sized Business, or Enterprise looking for Machine Learning (ML) Data.

   Requiring its absence contradicts the retention check. Apply the “Small Business” negative only to Google. For other products, assert that active sizes survive and inactive sizes disappear.

3. **P2 — Recommendations also survive inside the FAQ.** Keeping every FAQ item preserves a recommendation block even after removing Related Products. The saved Google product contains the following text.

   .local/motherlode/snapshots/a81ae4fd-056c-4be0-bc0c-12edc212deef.md

   > This product has 3 related products.

   The answer then lists other products. Exclude this recommendation-only Q/A through a stable page-class boundary while retaining substantive product questions. Heading-absence assertions alone will miss it.

4. **P2 — Make the stylesheet gate reproducible.** Specify `--no-cache` for both A/B runs and define an acceptable slowdown before measuring. Cached Markdown cannot establish stylesheet-loading cost. Include the existing X checks before accepting the global default. If the per-rule fallback is selected, test rule-driven loading and explicit CLI override precedence rather than relying only on a fixture that manually enables stylesheets.