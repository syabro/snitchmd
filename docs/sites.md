# Sites

Test pages for snitchmd, grouped by test target. `scripts/test-sites.sh` checks tls.peet.ws from section 1
and runs section 3.
Results are from snitchmd 2.1 (a CI build before release) on 2026-11-25, from one home IP.

Run tests with `--no-cache` and default options (`--wait-until done`, 30 s). Because DataDome flags
IPs after ~25 daily requests to the same domain, space out test runs accordingly.

## 1. Network fingerprint

Must match curl-impersonate's Safari 27 profile
(`3rdparty/curl-impersonate/tests/signatures/safari270.yaml`).

- https://tls.peet.ws/api/all — `ja4`, `akamai_fingerprint_hash`.
  Expected: `t13d2013h2_a09f3c656075_7f0f34a4126d`, `c52879e43202aeb92740be6e8c86ea96`.
- https://tls.browserleaks.com/json — JA3/JA4, used by curl-impersonate's tests.
  Expected: same as Safari 27.
- https://httpbin.org/headers — headers as sent.
  Expected: Safari User-Agent, no `Sec-Ch-Ua*`.

Command: `snitchmd --no-cache --dump html https://tls.peet.ws/api/all`.

## 2. Bot detectors

Test suite from CloakBrowser's `tests/test_stealth.py`. Detector pages run checks inside iframes and
Web Workers, so their verdicts only render when using `--load-resources iframe --load-resources
worker --with-frames`.

- https://bot.sannysoft.com
  - Checks: classic headless signs.
  - Result: 6 failed. No `window.chrome`, no plugins (length 0, not a `PluginArray`), no WebGL
    (vendor and renderer), fpscanner `CHR_MEMORY`.

- https://bot.incolumitas.com
  - Checks: fpscanner and behaviour.
  - Result: 4 FAIL: `webDriverAdvanced`, `pluginsLength`, `pluginArray`, `CHR_MEMORY`.

- https://www.browserscan.net/bot-detection
  - Checks: WebDriver, CDP, User-Agent, headless.
  - Result: overall Robot. The check behind the verdict is not shown in the HTML, even though all
    17 individual checks listed on the page (WebDriver, Selenium, Headless Chrome, CDP, etc.) report
    Normal.

- https://deviceandbrowserinfo.com/are_you_a_bot
  - Checks: `isBot` and its flags.
  - Result: "You are human!", `isBot: false`.

- https://demo.fingerprint.com/web-scraping
  - Checks: FingerprintJS. The verdict needs a click on Search (`--script`).
  - Result: no verdict. After the scripted click the page shows neither flights nor an error.

- https://recaptcha-demo.appspot.com/recaptcha-v3-request-scores.php
  - Checks: reCAPTCHA v3 score.
  - Result: not run (see below).

The reCAPTCHA v3 demo does not validate evasion: its API key has exceeded the free quota and
returns a static 0.9 score to all clients.

## 3. Real sites

The 33 sites are taken from can1357's test list (https://x.com/can1357/status/2090837707069014224,
domain names only; URLs chosen for this test). Result markers: ✓ content extracted, ◐ page loaded
without target content, × blocked.

| URL                                                                                 | Protection    | Result |
| ----------------------------------------------------------------------------------- | ------------- | ------ |
| https://www.nytimes.com/                                                            | DataDome      | ✓      |
| https://www.newyorker.com/                                                          |               | ✓      |
| https://www.theatlantic.com/                                                        | Cloudflare    | ✓      |
| https://www.bloomberg.com/                                                          | PerimeterX    | ✓      |
| https://www.washingtonpost.com/                                                     |               | ✓      |
| https://www.wsj.com/                                                                | DataDome      | ✓      |
| https://www.ft.com/                                                                 | Cloudflare    | ✓      |
| https://medium.com/                                                                 |               | ✓      |
| https://www.wired.com/                                                              |               | ✓      |
| https://www.nytimes.com/athletic/7810763/2026/11/25/nfl-news-rumors-latest-updates/ | DataDome      | ✓      |
| https://en.wikipedia.org/wiki/Web_scraping                                          |               | ✓      |
| https://x.com/can1357/status/2090837707069014224                                    |               | ✓      |
| https://x.com/can1357                                                               |               | ◐ [1]  |
| https://www.facebook.com/facebook/posts/1733195668852446                            |               | ✓      |
| https://www.threads.com/@zuck                                                       |               | ✓      |
| https://www.instagram.com/instagram/                                                |               | ✓      |
| https://www.linkedin.com/company/microsoft/                                         | Cloudflare    | ✓      |
| https://www.pinterest.com/pinterest/                                                |               | ✓      |
| https://www.imdb.com/title/tt0111161/                                               | AWS WAF       | ✓      |
| https://www.quora.com/What-is-the-best-programing-language-for-beginners            | Cloudflare    | ✓      |
| https://stackoverflow.com/questions/11227809                                        | Cloudflare    | ✓      |
| https://www.reddit.com/r/programming/                                               | own, HTTP/2   | ✓      |
| https://www.twitch.tv/twitch                                                        |               | ✓      |
| https://github.com/lightpanda-io/browser                                            |               | ✓      |
| https://news.ycombinator.com/                                                       | IP rate limit | ✓      |
| https://on.substack.com/                                                            |               | ✓      |
| https://staff.tumblr.com/                                                           | own JS check  | ✓      |
| https://bsky.app/profile/bsky.app                                                   |               | ✓      |
| https://mastodon.social/@Mastodon                                                   |               | ✓      |
| https://www.goodreads.com/book/show/5470.1984                                       |               | ✓      |
| https://soundcloud.com/soundcloud                                                   |               | ✓      |
| https://www.flickr.com/explore                                                      |               | ✓      |
| https://imgur.com/                                                                  |               | ✓      |

Notes:

1. X profile: the page title repeated, 216 characters. The posts are in the page
   (`--dump markdown_full`); rs-trafilatura picks the title block.

Totals: 32 ✓ / 1 ◐ / 0 × on 33 sites.

## 4. Extraction quality

Benchmark runs on 2026-11-22. Expected output for the eight target pages: main content retained,
navigation stripped, no truncated sections.

- https://en.wikipedia.org/wiki/Web_scraping
- https://stackoverflow.com/questions/11227809
- https://github.com/lightpanda-io/browser
- https://www.imdb.com/title/tt0111161/
- https://www.goodreads.com/book/show/5470.1984
- https://paulgraham.com/greatwork.html
- https://www.theatlantic.com/
- https://developer.mozilla.org/en-US/docs/Web/HTTP/Headers/User-Agent

Known test cases:

- https://en.wikipedia.org/wiki/Red_panda — known issue: outputs 11.8 MB of padded navigation
  tables.
- [scrapinghub/article-extraction-benchmark](https://github.com/scrapinghub/article-extraction-benchmark)
  — 181 articles with reference text ground truth; rs-trafilatura scores F1 0.966.
- [Web Content Extraction
  Benchmark](https://github.com/Murrough-Foley/web-content-extraction-benchmark) — 1,497 pages
  across 7 page types; rs-trafilatura scores F1 0.859.

Both benchmarks run against local HTML with reference text and evaluate rs-trafilatura alone, not
network fetching.

## 5. Lightpanda engine

- https://demo-browser.lightpanda.io/ — live target tested by Lightpanda's CI fetch job
  (`.github/workflows/agent-regression.yml`).
- https://demo-browser.lightpanda.io/campfire-commerce/ — client-rendered store page.

# Tasks

- [x] SIT-010 Extract X profile posts in the Markdown		#extraction
  `snitchmd https://x.com/<user>` returns the profile's posts as the main content.

  On https://x.com/can1357 the page has the posts (`--dump markdown_full`), but rs-trafilatura
  picks the title block: the result is the title repeated, 216 characters, quality 0.50.

  User decision: fix with a `rules.json` content selector (`main` for `x.com`), no binary rebuild.

  DoD: `snitchmd https://x.com/can1357` returns the pinned and recent posts.

  **Implemented:**
  - added an `x.com` rule (`path: "/*"`, `content: "main"`) to `rules.json`, covering profiles and status pages while leaving bare root `/` and `twitter.com` unmatched
  - `snitchmd https://x.com/can1357` now returns the profile bio, pinned post, and recent posts (2,747 chars across 5 `/status/` posts, no missing-selector warning)
  - `snitchmd https://x.com/can1357/status/2090837707069014224` continues to return the tweet text without regression

- [x] SIT-011 Extract Facebook page posts in the Markdown		#extraction
  `snitchmd https://www.facebook.com/<page>` returns the page's posts as the main content.

  On https://www.facebook.com/facebook the page has the posts (`--dump markdown_full`), but
  rs-trafilatura picks the page header: quality 0.20.

  User decision: fixed by a separate rs-trafilatura patch.

  DoD: `snitchmd https://www.facebook.com/facebook` returns the page's posts.

  **Implemented:**
  - no code change needed — verified working as-is on 2026-12-01
  - `snitchmd --no-cache https://www.facebook.com/facebook` returns the single unauthenticated post and its 2 comments (3,359 chars, quality 0.20); additional posts sit behind Facebook's login wall (DSG-002)
  - `snitchmd --no-cache https://www.facebook.com/nasa` returns the page intro, post, and comment (6,283 chars), and standalone post URLs return the full post and comments (e.g. NASA post: 2,859 chars, quality 0.75)

- [x] SIT-020 Add per-site extraction rules for content selectors, waits, and cleanup		#extraction
  Pages needing custom selectors, waits, or cleanup return clean content from a plain `snitchmd <url>` call.

  Reddit feed regression: on `https://www.reddit.com/r/programming/`, `settled` captured only the 3 initial posts before the next batch loaded. In an uncached comparison with the same 12 s limit, `done` captured 227 posts after 9 feed requests.

  Default `rs-trafilatura` extraction keeps inline promo links on some sites: on `https://www.reddit.com/r/LGOLED/comments/1wv889y/lg_c2_webos_26_root_glasshouse_installation/` it keeps `alb.reddit.com` promoted tracking links. Comments on that page are SIT-025.

  Keep all domains in the `rules` array of `rules.json` at the repository root. snitchmd downloads `https://raw.githubusercontent.com/syabro/snitchmd/master/rules.json` into `~/.config/snitchmd/rules.json` (`$XDG_CONFIG_HOME/snitchmd` when set) by itself when the local copy is missing or older than a day, at most once an hour (`rules.json.attempt` records the last try and is removed after a successful download); `snitchmd rules-update` forces the same download. Rules update independently of binary releases. A downloaded file replaces the local copy only after validation; a failed update leaves the previous copy in use. Page extraction reads rules locally. Without a matching rule, use ordinary extraction.

  User decisions:
  - snitchmd updates the rules itself once a day; `rules-update` is a forced update
  - the local copy lives in `~/.config/snitchmd/rules.json`

  Each rule has a `host` and a `path`. Use the first matching rule in file order. The host matches exactly, ignoring a leading `www.`; the path matches by `/`-separated segments from the start, and `*` stands for one segment. Version 1 supports three optional fields:
  - `waitFor` takes a CSS `selector` and an optional `minCount` (default 1). Wait for that many matching elements within the existing time limit, then extract whatever has loaded.
  - `content` is the CSS selector for the subtree to extract.
  - `remove` is a list of CSS selectors for elements to drop before Markdown extraction. For example, `a[href^="https://alb.reddit.com/"]` selects Reddit's promoted HTTPS links.

  Explicit CLI flags (`--dump-selector`, `--wait-selector`, `--dump markdown_full`) take precedence. Include a digest of the rules in use in the Markdown cache key, so a rule added for an already cached URL also invalidates it.

  DoD:
  - per-site rules can declare wait targets, content selectors, and cleanup rules by host/path; explicit CLI flags take precedence; cache keys invalidate old rule versions
  - `snitchmd https://www.reddit.com/r/programming/` returns more than the 3 initial feed posts
  - `snitchmd https://www.reddit.com/r/LGOLED/comments/1wv889y/lg_c2_webos_26_root_glasshouse_installation/` returns the post without `alb.reddit.com` ad links

  **Implemented:**
  - `rules.json` at the repository root with Reddit rules: feeds wait for the second `faceplate-batch` (3 posts before, 52–65 now), posts and feeds drop `alb.reddit.com` ad links, including ones inside shadow roots
  - snitchmd downloads the rules into `~/.config/snitchmd/rules.json` once a day, retries a failed download after an hour, and keeps the previous copy on any failure; `snitchmd rules-update` downloads them now
  - `--dump-selector`, `--wait-selector`, `--wait-script` and `--script` override the matching parts of a rule; a missing `content` element falls back to the whole page with a warning
  - the rules digest is part of the Markdown cache key

- [x] SIT-026 Keep the user's own site rules across daily updates		#extraction
  Own site rules in `rules.local.json` survive the daily rules download and win over downloaded rules.

  The downloaded `rules.json` is replaced once a day, so a rule added to it by hand is lost.

  DoD: a rule in `~/.config/snitchmd/rules.local.json` applies to a matching page, takes precedence over a downloaded rule for the same page, and stays after `snitchmd rules-update`.

  **Implemented:**
  - `rules.local.json` next to the downloaded copy, same format, never downloaded or overwritten
  - its rules are checked before the downloaded ones; a change to it invalidates cached results
  - an invalid file is reported on stderr and ignored

- [x] SIT-025 Return Reddit post comments in the Markdown		#extraction
  Reddit post pages give the post together with its discussion.

  On https://www.reddit.com/r/LGOLED/comments/1wv889y/lg_c2_webos_26_root_glasshouse_installation/ the post shows 42 comments, but the DOM snitchmd gets had only 12 `shreddit-comment` elements with author, date and score and no comment text. The same held with the `settled` wait and with `--wait-until done --wait-ms 20000`. Lightpanda dropped every element carrying a `slot` attribute outside shadow-slot projection, hiding Reddit's light-DOM comment bodies and nested replies.

  DoD: `snitchmd https://www.reddit.com/r/LGOLED/comments/1wv889y/lg_c2_webos_26_root_glasshouse_installation/` returns the post and the text of its comments.

  **Implemented:**
  - elements carrying a `slot` attribute outside shadow-host light DOM now render in HTML, Markdown, and clutter-filtered dumps instead of being dropped
  - `snitchmd https://www.reddit.com/r/LGOLED/comments/1wv889y/lg_c2_webos_26_root_glasshouse_installation/` now returns the post and all 25 SSR comments (10,854 chars, quality 0.75, no `alb.reddit.com` ad links); the remaining comments stay behind Reddit's lazy-loaded "more replies" links
  - unassigned light-DOM children of real shadow hosts remain omitted

- [x] SIT-027 Return clean valid Markdown for Upwork job pages		#extraction
  Upwork job pages (`upwork.com/freelance-jobs/apply/<slug>`) return only the job post as clean valid Markdown.

  DoD: `snitchmd <url>` on these pages returns only the main content as valid Markdown. Check on:
  - `https://www.upwork.com/freelance-jobs/apply/TikTok-LIVE-Data-Extraction-Automation-Developer-High-Volume-Data-Collection_~022121010459252528634`

  **Implemented:**
  - an `upwork.com` rule for `/freelance-jobs/apply/` takes `main` and drops the sidebar, the promo blocks, tooltips and "more" buttons; with a rule snitchmd no longer asks for Upwork's own Markdown (frontmatter, flattened summary, JSON-LD)
  - Markdown comes from a patched quick_html2md vendored into the Lightpanda tree: headings, lists and paragraphs no longer run into the text before them, `<div>`-like blocks are separated, `<br>` is a hard break; pre-wrap text keeps its lines. This applies to every page extracted from HTML
  - the check URL returns 5,289 chars: the title as H1, the description line by line, job facts, all 8 skills, activity and client as headings and lists, no promo; two more jobs (hourly, fixed price) give the same structure

- [x] SIT-028 Return clean valid Markdown for Reddit post pages		#extraction
  Reddit post pages (`reddit.com/r/<sub>/comments/<id>/<slug>/`) return only the post and its comments as clean valid Markdown.

  DoD: `snitchmd <url>` on these pages returns only the main content as valid Markdown. Check on:
  - `https://www.reddit.com/r/DigitalMarketing/comments/1qzyxik/breaking_down_tool_for_tiktok/`

  **Implemented:**
  - the Reddit post rule also drops the promoted post, the vote and share bars, the archive banner, the comment sort control, the hidden "Comments Section" heading, the moderator teaser and `•` separators
  - the Markdown converter collapses source whitespace as HTML shows it, so headings and link text stay on one line and indentation no longer makes code blocks; spaces at the edges of emphasis and links move outside the markers; links without text (avatars with images off, comment timestamps that the extractor removes) are left out; a text line of dashes is escaped instead of becoming a rule. This applies to every page extracted from HTML
  - the check URL returns 2,343 chars: the title as H1, flair, the post, and each comment's author followed by its text; the LGOLED post from SIT-025 returns 23 comments with authors, the feed rule still loads more than 10 posts
  - not covered: `final_url` in `--json` keeps Reddit's JS-challenge query; replies are flat, without timestamps; lazily loaded comments are missing

- [x] SIT-029 Return clean valid Markdown for Shopify App Store listings		#extraction
  Shopify App Store app pages (`apps.shopify.com/<app>`) return only the app listing as clean valid Markdown.

  DoD: `snitchmd <url>` on these pages returns only the main content as valid Markdown. Check on:
  - `https://apps.shopify.com/pricemole`
  - `https://apps.shopify.com/supermetrics`
  - `https://apps.shopify.com/1-click-bundle-builder`

  **Implemented:**
  - the app name, the pricing, rating and developer summary, the reviews summary and the support text were missing: rs-trafilatura's `NAVIGATION_CLASS` pattern `top[-_]?nav` matches the Tailwind class `lg:tw-top-navOffset--desktop` on their columns and drops them as navigation. Workaround: the HTML given to the extractor leaves out class tokens with a variant prefix (containing `:`); `--dump html` is unchanged. The proper fix belongs upstream
  - an `apps.shopify.com` rule drops the screenshot gallery, the truncated copy of the description, the Install button, the feature-tag lists under Categories (the category link stays), star digits, similar apps and the signup CTA
  - a heading inside a list item no longer ends the item, and a code block in a list item stays in it. This applies to every page extracted from HTML
  - the check URLs return 4,932, 3,732 and 3,514 chars: the app name as H1, the summary, the description once, pricing plans, reviews with replies, support, developer and launch date. Reviews pages (`/<app>/reviews`) are not targeted and come out unchanged by the rule
  - not covered: review and reply texts that the page's script cuts with ` ...` until "Show more" is clicked; per-review star ratings

- [x] SIT-030 Return clean valid Markdown for Datarade data product pages		#extraction
  Datarade product pages (`datarade.ai/data-products/<slug>`) return only the data product as clean valid Markdown.

  DoD: `snitchmd <url>` on these pages returns only the main content as valid Markdown. Check on:
  - `https://datarade.ai/data-products/google-search-engine-ranking-data-1bn-serps-monthly-100-iglg-networks`
  - `https://datarade.ai/data-products/10-000-hours-of-german-multi-speaker-conversation-audio-fu-avant-garde`
  - `https://datarade.ai/data-products/1-6m-brazilian-companies-5x-better-quality-brazilian-of-b2-xverum`

  **Implemented:**
  - a `datarade.ai` rule for `/data-products/` drops the Contact / Save buttons, the rating and verified badge, the sign-in-gated sample preview, inactive company sizes and delivery options, the struck list price (the Datarade price stays), the pricing CTA, Related Searches, the Related Products heading and the sidebar (report link, second price box, provider card)
  - new rule field `stylesheets`: loads the page's external stylesheets, so the description, shown by the site's CSS with `white-space: pre-line`, keeps its lines; `--load-resources` on the command line wins. `fetch` still loads no stylesheets without such a rule
  - new rule field `pageType` (rs-trafilatura's page types): rs-trafilatura classifies these pages as `product` (always on a page without related products) and its product profile extracts `.product-content`, a column without the H1 and the provider; the rule sets `article`. The related product cards stay in the page: rs-trafilatura drops them by their `related` id, and binaries without `pageType` keep the hero only while they are there
  - the check URLs return about 11,850, 10,767 and 12,051 chars (was 14,778, 12,962 and 23,240): the product name as H1, the provider, facts, data dictionary, description with its lines, countries, volume, pricing, sizes, quality, delivery, use cases, categories and FAQ
  - not covered: a link that wraps a heading still converts to invalid Markdown (it was in the sidebar, now removed); the FAQ keeps its "similar products" answer; the country list is one country per line

- [x] SIT-031 Return clean valid Markdown for Capterra review pages		#extraction
  Capterra review pages (`capterra.com/p/<id>/<product>/reviews/`) return only the product reviews as clean valid Markdown.

  DoD: `snitchmd <url>` on these pages returns only the main content as valid Markdown. Check on:
  - `https://www.capterra.com/p/150854/Apify/reviews/`
  - `https://www.capterra.com/p/202311/Coupler-io/reviews/`
  - `https://www.capterra.com/p/166110/Iconosquare/reviews/`

  **Implemented:**
  - a `capterra.com` rule for `/p/*/*/reviews/` (query such as `?page=2` included) drops the hero (product name, overall rating, View alternatives, verification note, Last updated), the Pros and Cons in Reviews excerpts, the sort and filter rows, reviewer avatars (initials), the Review Source label, the login prompt on gated reviews and the Similar Products sidebar. The excerpt removal never matches a container that holds review cards
  - no engine change: the output was already valid Markdown; the defect was page chrome
  - the check URLs return 14,821, 29,744 and 26,948 chars (was 19,252, 33,370 and 30,230): `# Reviews of <product>`, the Ease of use and Customer Service ratings, `## Showing most helpful reviews` with the review count, then each review (reviewer, `###` title, date, rating, answers, switched from / alternatives, vendor response); gated reviews keep their role, rating, date and the AI summary
  - not covered: the product's overall rating (it was in the hero; rs-trafilatura drops the hero on most pages once its notes are gone); adjacent alternative links run together (`[A](…)[B](…)`, the gap is CSS); line breaks inside review text are joined; per-review detailed ratings and the review-source tooltip (hover popovers); the reviewer block stands before the review's `###` title (page order); `&amp;` and U+FFFD come from the site's data

- [x] SIT-032 Return clean valid Markdown for n8n integration and workflow pages		#extraction
  n8n integration (`n8n.io/integrations/...`) and workflow template (`n8n.io/workflows/<id>-<slug>/`) pages return only their own content as clean valid Markdown.

  DoD: `snitchmd <url>` on these pages returns only the main content as valid Markdown. Check on:
  - `https://n8n.io/integrations/shopify/and/whatsapp-business-cloud/`
  - `https://n8n.io/workflows/8225-track-weekly-keyword-rankings-with-google-serp-serper-api-and-google-sheets/`
  - `https://n8n.io/workflows/5831-automate-support-qa-reviews-with-intercom-gpt-and-google-sheets/`

  **Implemented:**
  - engine: in the HTML given to the extractor, a `<header>` inside sectioning content is written as `<div>` and a `<button>` that is a heading's whole content as `<span>`. rs-trafilatura dropped every `<header>` outside `article`/`main`, which took each section's H2 with it, and every `<button>` with its text, which emptied the FAQ questions (`h3 > button`). A page-level header, headers inside `aside`/`nav` and a button beside heading text stay out as before. `--html-output` saves this extractor input
  - an `n8n.io` rule for pair pages `/integrations/*/and/*/` drops the llms.txt pointer, breadcrumbs, hero buttons, the how-to-connect section, the template teaser and cards, other integrations, tutorials, community posts, the CRM banner, the Contact Sales and Start building blocks, "Why use n8n", the logo ticker and testimonials. Before, rs-trafilatura's main extraction kept 60 chars and its fallback returned the whole page as plain paragraphs without H1, headings or links
  - an `n8n.io` rule for `/workflows/*/` drops the llms.txt pointer, Back to Templates, the truncated node icon list and the related template sections (whose cards gave headings inside links, invalid Markdown). Every removal requires the workflow canvas (`n8n-demo`), so `/workflows/categories/…` listings stay untouched
  - the check URLs return 3,830, 2,011 and 1,273 chars (was 10,588, 3,056 and 3,115): the pair page as H1, intro, "Build your own", the supported actions of both apps as tables, FAQ with its questions as H3; workflows as H1, Created by, Last update, Categories and the full description
  - not covered: single-app integration pages `/integrations/<app>/` (a different layout, mostly a grid of hundreds of integration links); the how-to-connect step and the integration details (app descriptions with docs links), dropped by rs-trafilatura because their containers' classes contain `widget`; the supported-action tab labels (Order, Product…), which are buttons, so each table's first row is its header; a one-row table would come out as run-together text (rs-trafilatura flattens it); 8225's description has no lists in the site's HTML; `Last update` repeats in the site's own text

- [x] SIT-033 Return clean valid Markdown for Freelancer project pages		#extraction
  Freelancer project pages (`freelancer.com/projects/<category>/<slug>`) return only the job post as clean valid Markdown.

  DoD: `snitchmd <url>` on these pages returns only the main content as valid Markdown. Check on:
  - `https://www.freelancer.com/projects/project-management/Skilled-Trades-Candidate-Sourcing`
  - `https://www.freelancer.com/projects/shopify-development/Set-Shopify-Bundles`
  - `https://www.freelancer.com/projects/data-scraping/youtube-business-leads-scrape`

  **Implemented:**
  - a `freelancer.com` rule for `/projects/*/*/` extracts the project's main column and drops the second copy of the budget heading, the sign-up promo ("Looking to make some money?", "Benefits of bidding on Freelancer") and the bid list with its average-bid line and the "Awarded to" card. Without the bid removal rs-trafilatura took the bids as the main content on some pages. The promo and bid removals never match a container that holds the description
  - no engine change: the output was already valid Markdown; the defects were the duplicate budget, the promo and the risk of bids
  - the check URLs return 2,228, 1,388 and 1,569 chars (was 2,438, 1,592 and 1,778): H1, budget as H2, status, posted, Paid on delivery (fixed price), description, skill tags, Project ID and About the project (proposals, remote, last active)
  - not covered: About the client in the right column (rs-trafilatura keeps only the main column, also when the rule's content spans both); country subdomains such as `vn.freelancer.com` (rule hosts match exactly); description lines starting with `-` or `1.` stay escaped text lines, as the site sends plain text

- [x] SIT-034 Return clean valid Markdown for Clay integration and template pages		#extraction
  Clay integration (`clay.com/integrations/...`) and template (`clay.com/templates/<slug>`) pages return only their own content as clean valid Markdown.

  DoD: `snitchmd <url>` on these pages returns only the main content as valid Markdown. Check on:
  - `https://www.clay.com/integrations/action/create-personalized-landing-page-prismic`
  - `https://www.clay.com/templates/auto-generate-personalized-landing-pages-for-all-prospects`
  - `https://www.clay.com/templates/automate-pre-meeting-notes-in-notion`

  **Implemented:**
  - clay.com answered with its own whole-page Markdown: frontmatter (parsed as a stray H2), the GTM banner, breadcrumbs, resource cards with doubled links, a JSON-LD code block, and on templates the sidebar twice. Two `clay.com` rules move these pages to HTML extraction, since a matching rule turns the Markdown request off
  - `/integrations/action/*/`: content is the hero (H1, intro, overview), without the blocks the site hides (`w-condition-invisible`, such as an empty Data strength). Overview fields stay flat label and value lines (type, pricing plan, data input links, data output)
  - `/templates/*/`: content is the centre column without the resources section: H1 and the description with its lists and links. The sidebar is dropped: providers (placeholder "Dynamic label" chips), use cases, roles and author
  - no engine change
  - the check URLs return 979, 605 and 488 chars (was 5,874, 4,493 and 4,348)
  - not covered: other `/integrations/...` layouts. The provider page (`/integrations/data-provider/<slug>`) has its hero inside `main` and lists the provider's actions, which the action rule's content would drop; data point pages (`/integrations/data-points/<slug>`) and the index were not checked. They keep clay's own Markdown. "Other actions with <provider>" on action pages is dropped as related links

- [x] SIT-035 Return clean valid Markdown for Apify actor pages		#extraction
  Apify actor pages (`apify.com/<author>/<actor>`) return only the actor's own content as clean valid Markdown.

  DoD: `snitchmd <url>` on these pages returns only the main content as valid Markdown. Check on:
  - `https://apify.com/foxlabs/company-enrichment`
  - `https://apify.com/foxlabs/producthunt-launch-leads`

  **Implemented:**
  - apify.com answers with its own Markdown: the actor's name, metadata and pricing, the author's README verbatim, the input and output schemas, plus platform sections that are not the actor's: "What's an Apify Actor?", "How to integrate an Actor?" (instructions addressed to AI agents), a Changelog pointer and the generated API client examples. The HTML path is worse (empty code blocks, dropped README headings), so the served Markdown is kept
  - engine: two generic rule fields. `removeSections` cuts named sections from Markdown the server sent, keeps the Markdown request, and leaves a page with no matching heading byte for byte as sent. `exactPath` matches only paths with exactly the pattern's segments. See `docs/design.md`
  - an `apify.com` rule for `/*/*/` with `exactPath` removes the four platform sections; name, metadata, pricing, README and schemas stay
  - the check URLs return 32,161 and 20,923 chars (was 36,853 and 25,442)
  - not covered: actor sub-pages (`/<author>/<actor>/api`, `/input-schema`, `/changelog`, `/examples/<slug>` and others) keep apify's full Markdown. A README with its own H1 named exactly `# Changelog` or `# API` would lose that section instead of the platform one (none of 36 sampled READMEs has an H1). Raw HTML from the author's README (banner images) stays. If apify stops serving Markdown, the page goes through the HTML path with its defects

- [x] SIT-036 Return clean valid Markdown for Shopify Community threads		#extraction
  Shopify Community threads (`community.shopify.com/t/<slug>/<id>`) return only the discussion as clean valid Markdown.

  DoD: `snitchmd <url>` on these pages returns only the main content as valid Markdown. Check on:
  - `https://community.shopify.com/t/image-alt-text-bulk-editing/416660`
  - `https://community.shopify.com/t/best-app-for-bulk-uploading-resizing-images/54918`

  **Implemented:**
  - community.shopify.com (Discourse) answers with its own Markdown: every post verbatim with its author and absolute date, plus a template around it: a topic metadata paragraph (URL, category, tags, created, post count, page), an AI-generated summary, raw `<div class="post-metadata">` wrappers around each author line, and an avatar image in each. The HTML path keeps only the last post, and with a content rule the extractor shuffles and flattens the posts, so the served Markdown is kept
  - engine: two generic rule fields for served Markdown. `removeRanges` cuts one run of blocks before a marker block (here the metadata and summary above the first post); `unwrap` cuts a pair of wrapper HTML blocks, keeps what is between them, and can cut the images there. Code, lists, quotes and post text never match; a page with no match comes out byte for byte as sent. See `docs/design.md`
  - a `community.shopify.com` rule for `/t/*/*/` with `exactPath`: the title H1, then each post's author and date lines and its body, `---` between posts. Post images and image links stay
  - the check URLs return 15,767 and 2,930 chars (was 19,400 and 4,582)
  - not covered: single-post URLs (`/t/<slug>/<id>/<n>`, one post and a "View the full topic" footer) keep the full template; posts past the first served page of long threads; other Discourse hosts such as community.shopify.dev have no rule

- [x] SIT-037 Return clean valid Markdown for G2 documentation pages		#extraction
  G2 documentation pages (`documentation.g2.com/docs/<slug>`) return only the article as clean valid Markdown.

  DoD: `snitchmd <url>` on these pages returns only the main content as valid Markdown. Check on:
  - `https://documentation.g2.com/docs/buyer-intent-data-reference`
  - `https://documentation.g2.com/`

  **Implemented:**
  - documentation.g2.com (Document360) answers the request for Markdown with its own Markdown labelled `text/plain`. snitchmd took only `text/markdown` as served Markdown, so the whole page came back inside one code block. The served Markdown is kept: the HTML path loses inline code in tables, adds Prev/Next links and on the root drops the recent-articles list
  - engine: a generic rule field `plainMarkdown` makes a `text/plain` answer to the request for Markdown count as served Markdown for matching pages; without it, or with a DOM option, `text/plain` stays plain text as before. See `docs/design.md`. The result kept for the CLI and the cache now keeps the first line's indentation of served Markdown
  - two `documentation.g2.com` rules with `plainMarkdown` and `removeRanges`: every page loses the YAML frontmatter and the llms.txt pointer above its H1; the site root (`exactPath`) also loses the tile grid, whose Markdown was malformed (icons with expiring signed URLs, `### ` inside link text, two tiles as an indented code block). A page without frontmatter or without an H1 stays as sent
  - the check URLs return 7,738 and 556 chars (was 8,045 and 3,675 inside a code block)
  - not covered: the root no longer lists its six section links (Get started with G2, G2 + integrations, Track Your Prospects, Marketing content, G2 Scoring, Reviewer Help Center). Images inside articles keep Document360's signed URLs, which expire after 15 minutes. Other Document360 sites have no rule. The consulting call-to-action paragraph inside articles is the article's own text and stays

- [x] SIT-038 Return clean valid Markdown for shopify.dev API reference pages		#extraction
  shopify.dev API reference pages (`shopify.dev/docs/api/...`) return only the reference article as clean valid Markdown.

  DoD: `snitchmd <url>` on these pages returns only the main content as valid Markdown. Check on:
  - `https://shopify.dev/docs/api/admin-graphql/latest/mutations/fileUpdate`
  - `https://shopify.dev/docs/api/admin-graphql/latest/mutations/collectionUpdate`

  **Implemented:**
  - shopify.dev answers the request for Markdown with its own Markdown: YAML frontmatter, then the article from its H1 on. The served Markdown is kept: the HTML path loses the whole Examples section and adds anchor links and repeated notes
  - a `shopify.dev` `/docs/api/` rule with the existing `removeRanges` entry `{"from": "---", "to": "# "}` cuts from the first `---` block to the first H1, which removes the frontmatter. The article stays byte for byte as sent. A page without frontmatter or without an H1 stays as sent. No engine change
  - the check URLs return 50,411 and 109,710 chars (was 52,651 and 111,839)
  - not covered: Shopify's own Markdown has double-escaped code and links in example descriptions (literal backticks and `[text](url)` shown as text), escaped HTML tags in some notes, and an empty `### <name> reference` item at the end of mutation pages. Each example keeps all its language variants, and the kind label (`mutation`, `object`) under the H1 stays. Guide pages (`/docs/apps/...`) have no rule
