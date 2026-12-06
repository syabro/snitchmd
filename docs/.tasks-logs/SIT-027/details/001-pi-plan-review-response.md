1. **P0 — Cropping to the proposed div can remove the H1 before conversion.** The selected subtree loses its enclosing main element. rs-trafilatura then treats its header as page chrome.

   `/Users/syabro/.cargo/git/checkouts/rs-trafilatura-50a8e83ec5d87d1c/2a4f56e/src/extract.rs`

   ```rust
               if tag == "header" && !inside_article_or_main {
                   continue;
               }
   ```

   Fix the explicit-content extraction boundary to preserve main/article context. Verify that the cropped card retains its H1, posted date and location in content_html before implementing converter changes. The full-page quality score does not establish this.

2. **P1 — The proposed block separators remain insufficient.** Under the stated algorithm, `<strong>a</strong><div>b</div>` still produces glued text. `<div>a</div><p>b</p>` produces `a\nb`, which renders as one paragraph because the paragraph-start helper sees an existing newline. Establish boundaries before and after block containers, using sufficient blank lines outside list contexts. Add both examples as parser-based tests.

3. **P1 — Hard-break handling needs context beyond replacing the marker.** Flattening every list-item break into a space discards meaningful source structure. Conversely, emitting a backslash for a trailing `<br>` in `<p>a<br></p>` leaves a literal backslash at the paragraph end. Preserve meaningful breaks with correctly indented list continuations, and suppress orphan hard-break markers. Cover trailing breaks, nested inline formatting and multi-paragraph list items.

4. **P1 — Promo removal depends on optional recommendation content.** The selector `.air3-card-section:has(.job-tile)` removes the marketing section only when job tiles exist. An empty or not-yet-loaded recommendation list can leave “How it works”, “About Upwork” and the other promotions intact. Identify the promo container independently of its optional tiles. Add a fixture with no job tiles but all marketing blocks present.

5. **P1 — The dependency-edit constraint remains unresolved.** A hand-written `[patch.crates-io]` entry directly conflicts with the requirement that dependency files change only through package-manager CLIs. Cargo updating Cargo.lock does not resolve that conflict. Obtain an explicit exception before implementation, or revise the integration to use an allowed CLI-managed dependency path. Do not treat supervisor acceptance as an implementation assumption.

6. **P1 — Persist full-pipeline regression tests, not only converter tests and scratch checks.** The permanent tests currently proposed do not prove that rs-trafilatura preserves the selected sections, injected breaks or skill boundaries. Its HTML serializer unwraps unsupported elements such as spans, so some badge boundaries may disappear before quick_html2md runs. Add offline production-path fixtures covering the selected card, inherited pre-wrap through inline children, all skills as distinct values, and preservation of activity/client sections. Include materially different job variants, not merely three arbitrary URLs.

7. **P2 — Make the regression comparison reproducible.** The installed binary at `~/.local/bin/snitchmd` is an unpinned baseline and may use different rules or negotiation behavior. Compare against a baseline built from the same source revision before these changes. Use identical rules and explicitly force the HTML path on both binaries. Otherwise differences cannot reliably be attributed to B/C.

8. **P2 — Remove blanket bans on Markdown-looking text.** A description can legitimately contain literal `**`, hashes or dash-prefixed text. CommonMark parsing alone also cannot certify extraction correctness. Keep the positive AST assertions for expected headings, lists and hard breaks, but scope negative assertions to known unwanted content rather than arbitrary text-token substrings.

VERDICT: revise