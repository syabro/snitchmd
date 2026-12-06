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

- [ ] SIT-027 Clean up Markdown extraction on Upwork job pages		#extraction
  Fetching an Upwork job URL returns a single clean copy of the job description and listing metadata.

  `snitchmd --no-cache https://www.upwork.com/freelance-jobs/apply/TikTok-LIVE-Data-Extraction-Automation-Developer-High-Volume-Data-Collection_~022121010459252528634` currently returns 21,586 characters (`title=""`, `quality=null`, served via Upwork's `text/markdown` response) with heavy noise:
  - the full job description appears three times (in the YAML frontmatter `description`, in the `Summary` body, and inside a trailing `schema.org` `JobPosting` JSON-LD block)
  - the JSON-LD block dumps an `applicantLocationRequirements` array of ~240 countries
  - similar-jobs cards and Upwork marketing/signup blocks follow the listing ("Explore similar jobs on Upwork", "How it works", "About Upwork", "Find the best freelance jobs", "Trusted by", login/signup CTAs)

  DoD:
  - `snitchmd --no-cache https://www.upwork.com/freelance-jobs/apply/TikTok-LIVE-Data-Extraction-Automation-Developer-High-Volume-Data-Collection_~022121010459252528634` returns the job title, job description once, and listing metadata (budget/terms, skills, activity, client info)
  - the output excludes the duplicated frontmatter and JSON-LD copies, the country list dump, similar-jobs cards, and Upwork marketing/signup sections

- [ ] SIT-028 Clean up Reddit post Markdown formatting and ad/UI clutter		#extraction
  Reddit post URLs output valid Markdown paragraphs, headings, and links for the post and comments.

  `snitchmd --no-cache https://www.reddit.com/r/DigitalMarketing/comments/1qzyxik/breaking_down_tool_for_tiktok/` extracts the post and comments (`quality=0.75`, 3,073 chars), but the Markdown is malformed and includes non-content noise:
  - raw HTML indentation and newlines split headings (`#\n    Breaking Down Tool for TikTok`), stretch links across multiple lines with empty `[](...)` / `[  ](...)` anchors, and indent every post paragraph by 6 spaces (turning the post body into indented code blocks in Markdown renderers)
  - an inline promoted video ad (`MetaforDevelopers`, `0:00 / 0:00`) between the post and comments slips past the current `a[href^="https://alb.reddit.com/"]` rule
  - comment-section UI chrome leaks into the text (`Sort by:`, `Open comment sort options`, `Comments Section`, `Vote`)
  - `final_url` retains Reddit's JS-challenge query parameters (`?solution=...&js_challenge=1&jsc_token=...&jsc_orig_r=`)

  DoD:
  - `snitchmd --no-cache https://www.reddit.com/r/DigitalMarketing/comments/1qzyxik/breaking_down_tool_for_tiktok/` outputs a valid single-line heading, unindented Markdown paragraphs, and intact links for the post and comments
  - the output excludes the promoted video ad block and comment-section UI chrome (`Sort by`, `Open comment sort options`, `Vote`)
  - existing Reddit post and feed behavior (`SIT-020`, `SIT-025`) keeps working without regression
