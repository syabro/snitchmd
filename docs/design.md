# Design

Evidence comes from the 2026-11-22 comparison runs across 33 sites and 6 bot detectors from one home
IP. The sites are listed in [sites.md](sites.md).

## Terms

- **prototype**: the pre-release Lightpanda build tested on 2026-11-22.

Exit codes: 0 success; 1 error (including bot challenges); 2 no main content; 22 HTTP status 400 or
higher.

## Pipeline

`snitchmd URL` runs Lightpanda's `fetch` command with patches:

1. **Network: Safari 27.** curl-impersonate's curl and BoringSSL patches, profile `safari270`, apply
   to every connection. TLS (JA3/JA4) and HTTP/2 (SETTINGS, WINDOW_UPDATE, pseudo-header order)
   match real Safari. Lightpanda builds the request headers itself; curl-impersonate's built-in
   Safari headers are disabled so headers are not sent twice.
2. **Identity: Safari.** `fetch` defaults to the Safari 27 User-Agent and omits `Sec-Ch-Ua*`
   headers, matching Safari's behavior. `safari.js` injects into every page before page scripts
   run, removing `navigator.userAgentData` and setting `navigator.vendor` to Apple.
3. **Page: Lightpanda's engine.** V8, no rendering. CLI fetch waits for the page to settle
   (`--wait-until settled`, up to 30 s). `style-index.js` patches a Lightpanda bug that React
   sites hit.
4. **Extraction: rs-trafilatura.** The rendered DOM passes to rs-trafilatura, which picks the main
   content and a quality score (0–1). Text that CSS shows with its line breaks (`white-space:
   pre-wrap` and similar) reaches it with `<br>`. Class tokens with a variant prefix (containing
   `:`, such as `lg:tw-top-navOffset--desktop`) are left out of its input: its `NAVIGATION_CLASS`
   pattern `top[-_]?nav` matches them and drops the content as navigation. In its input a
   `<header>` inside sectioning content is written as `<div>`, and a `<button>` that is a heading's
   whole content as `<span>`: rs-trafilatura drops every `<header>` outside `article`/`main` with the
   section's heading, and every `<button>` with its text, which empties accordion headings. Not
   worked around: rs-trafilatura discards any element whose class contains `widget` (substring
   match), which drops content in containers such as `code-media-widget`, it flattens a
   one-row table into run-together text, and it drops a heading whose `id` contains words such as
   `legal` or `login` (its text stays under the previous heading). A code block written as
   `<pre><div><pre><code>…` (apify.com) comes out as an empty fence. A patched copy of quick_html2md
   (`src/rust/html2md` in the Lightpanda tree) turns that content into Markdown: blocks start on
   their own line, `<br>` is a hard break, other whitespace collapses as HTML shows it, links
   without text are left out, and headings and code blocks inside a list item stay in it.
5. **Wrapper (`src/snitchmd.zig`):** handles the result cache, stderr summary, `--json`, and exit
   codes. Results with quality < 0.5 are not cached.

`mcp`, `serve` and `agent` also run steps 1 and 2. MCP's `markdown` tool runs step 4. MCP `goto`
waits up to 30 s for a bot challenge to pass.

## Decisions

### Lightpanda instead of Chromium (CloakBrowser)

- CloakBrowser 0.3.31 (Chromium 146) passes most detectors, but its network fingerprint is
  Chromium 146. Reddit redirects that fingerprint directly to a captcha (5 of 5) before JS runs.
  JS-level stealth does not bypass this check.
- CloakBrowser 0.7.x (Chromium 156) requires a license key.
- Chromium requires Docker, a ~1 GB image, and has a slow startup. Lightpanda is a single ~75 MB
  binary.
- Unpatched Lightpanda 1.0.5 with a long wait scored 27 ✓ / 1 ◐ / 5 × on 33 sites.

Trade-off: Lightpanda lacks rendering, so detectors that check WebGL, canvas, or plugins identify a
non-browser environment (sannysoft: 6 failed). Sites that enforce those checks will fail.

### Safari, not Chrome, as the network fingerprint

First request without JS (curl_cffi 0.17, same IP):

| Profile    | FT    | Quora | Reddit       |
| ---------- | ----- | ----- | ------------ |
| Safari     | ✓     | ✓     | JS challenge |
| Chrome 152 | block | ✓     | JS challenge |
| Firefox    | block | block | JS challenge |

In a test that varied network settings and headers separately, only network settings changed the
outcome; User-Agent and headers did not. Safari also omits `Sec-Ch-Ua` and `userAgentData`, so
Lightpanda does not need to emulate those Chrome-specific APIs. Adding the Safari fingerprint
changed prototype results from 28 / 2 / 3 to 30 / 2 / 1 on 33 sites (2026-11-22; FT and Quora
opened).

### Patch Lightpanda instead of wrapping it

Neither behavior is configurable by CLI flags. Lightpanda rejects any User-Agent containing
"Mozilla" and always sends `Sec-Ch-Ua: "Lightpanda"`. TLS and HTTP/2 settings require a patched
libcurl. snitchmd ships a source patch and a custom build. AGPL-3.0 permits this because the patches
are published in `patches/`.

### rs-trafilatura for Markdown

Lightpanda's `--dump markdown` outputs the full page, including menus and footers (2–5× larger
output). Lightpanda's `--strip-mode clutter` produces similar sizes, but it dropped MDN's title,
barely reduced Goodreads, and merged paragraphs. rs-trafilatura extracts the main text, outputs a
quality score, and links directly as a Rust crate without a Python runtime. Lightpanda's converter
remains available under `--dump markdown_full`.

### Wait for the page to settle

`snitchmd URL` waits for the load event and the requests and short timers started by page-load
work. Background polling and WebSockets can continue after fetch returns. When the page is a bot
challenge (Cloudflare, AWS WAF, or Vercel by their headers, or any 403 or 429), fetch keeps waiting
until the challenge's JS navigates to the real page, then waits for that page. With `--script` or
`--script-file`, fetch defaults to `done` so asynchronous work started by the script can finish.
`--wait-until` selects the wait condition explicitly. `--wait-ms` sets the time limit.

### Site rules as data, not code

Site-specific fixes (a wait for lazily loaded content, clutter to drop) live in `rules.json`, which
snitchmd downloads from the repository once a day. A broken site gets fixed without a binary
release. A rule never fails a page: an unmet `waitFor` ends at `--wait-ms` and a `content` selector
that matches nothing falls back to the whole page. `remove` also reaches into shadow trees, where
Reddit renders its ads. The cache key includes a digest of the rules file, so a new or changed rule
invalidates cached results.

Rule fields: `host`, `path`, `exactPath`, `waitFor` (`selector`, `minCount`), `content`, `remove`,
`stylesheets`, `pageType`, `removeSections`, `removeRanges`, `unwrap` and `plainMarkdown`. `path` matches by prefix: `/r/*/` also matches
`/r/x/comments/…`. `exactPath: true` makes the path match only with exactly the pattern's segments,
so `/*/*/` matches `/author/actor` and not `/author/actor/api`. `removeSections` lists ATX heading
lines (`## Title`); from Markdown the server sent itself it cuts each section from that heading to
the next heading of the same or a higher level. Entries are taken in order, each at its first
top-level heading after the previous entry's match; headings inside code, HTML blocks, lists and
quotes do not count (the text is parsed with pulldown-cmark). The kept text is cut from the source,
not rewritten, so a page with no matching heading comes out byte for byte as sent. Unlike the
other fields it needs no DOM and keeps the request for Markdown; on an HTML answer it does nothing.
`removeRanges` and `unwrap` cut template blocks from such Markdown the same way, comparing source
lines of top-level blocks (blocks inside lists, quotes, code or a longer HTML block never match).
A `removeRanges` entry `{from, to}` cuts once, from the first block whose first line starts with
`from` up to the first block starting with `to`, and only when `from` comes first: on a Discourse
thread it takes the metadata paragraph and the generated summary above the first post. On
documentation.g2.com and shopify.dev API reference pages the entry `{"from": "---", "to": "# "}`
cuts from the first block starting with `---` up to the first H1: there the YAML frontmatter comes
directly before the H1. It does not parse YAML: a `# ` line inside the frontmatter ends the cut
early, and a page without frontmatter whose first H1 follows a `---` break loses the blocks between
them. A page with no H1 comes out as sent. An `unwrap`
entry `{open, close, removeImages}` cuts each HTML block that is exactly `open` and the next block
that is exactly `close`, keeps what is between them, and with `removeImages` cuts the images there
(post avatars; `--include-images` does not bring them back). They run after `removeSections`.
`plainMarkdown: true` makes a `text/plain` answer to the request for Markdown count as Markdown
the server sent, so the fields above apply to it. Document360 sites label the Markdown they
negotiate `text/plain`; without the field such text reaches the extractor as one `<pre>` and comes
back as a single code block. Only a matching rule turns this on: other `text/plain` pages, and any
page fetched with a DOM option, stay plain text.
`fetch` does not load external stylesheets, so text that the site's
CSS shows with its line breaks (`white-space: pre-line`) reaches the extractor as one line.
`stylesheets: true` loads them for the matching pages; `--load-resources` on the command line wins
over it. `pageType` (`article`, `forum`, `product`, `collection`, `listing`, `documentation`,
`service`) replaces rs-trafilatura's page classifier: on Datarade product pages it guesses
`product`, and that profile extracts `.product-content`, a column without the page's H1. An
unknown `pageType` value makes the file invalid. Older binaries ignore the fields they do not
know; a rule left with no known field changes nothing for them.

## Findings

### Fingerprint gaps left

TLS (JA3, JA4, peetprint) and HTTP/2 (akamai) match Safari 27 exactly (tls.peet.ws). Headers still
differ from real Safari: snitchmd sends `sec-fetch-user: ?1`, does not send `priority`, and orders
`accept-encoding` differently. No site in the tests was seen to block on these.

### Reddit

- Reddit decides on the first request, before JS: either an 8 KB page with a trivial JS challenge
  (Lightpanda solves it) or a 167 KB "Prove your humanity" page with reCAPTCHA.
- The HTTP/2 layer decides: curl_cffi `chrome146` and `chrome151` receive the captcha over HTTP/2
  and the JS challenge over HTTP/1.1. Safari, Firefox, and `chrome152` profiles receive the JS
  challenge.
- Cookies `csv` and `edgebucket` from a solved JS challenge prevent the captcha fallback. Every
  snitchmd run starts as a fresh visitor without cookies; use `--cookie` to pass saved ones.
- A subreddit feed has 27 posts in the DOM once the page settles, but the Markdown dump shows only
  the first 3 until the feed loads its second `faceplate-batch`. The Reddit rule waits for it.

### DataDome (NYTimes, The Athletic, WSJ)

- NYTimes and The Athletic block at the initial request. Tests with curl_cffi showed that both TLS
  and headers must match simultaneously. Safari was not tested here.
  - Chrome TLS/HTTP2 with User-Agent `Lightpanda/1.0`: 403
  - Plain curl TLS with Chrome User-Agent and headers: 403
  - Chrome TLS/HTTP2 with Chrome User-Agent: 200
- After ~25 daily requests to nytimes.com from a single IP, DataDome blocked all traffic, including
  real Chromium.
- snitchmd 2.1 on 2026-11-25 opened NYTimes and WSJ.

### The IP

The test home IP is shared via CGNAT (two routers; traceroute routes through the ISP's 10.x network).
Reputation is shared: WSJ, HN, and Bloomberg results varied by time of day rather than client tool.
Bloomberg (PerimeterX) blocked intermittently regardless of client.

### Things that did not help

- `--http-version 1.1` on FT and Quora: 0 of 2 on both.
- User-Agent `OpenAI File Downloader` (claimed by can1357 at
  x.com/can1357/status/2090837707069014224 to bypass anti-bot blocks): opened nothing new, closed X
  and The Atlantic.
- curl_cffi's Firefox profile: blocked on FT and Quora, where real Firefox 160 passes.

### Lightpanda capabilities and behavior

- `fetch --json` reports `bot_challenge` (`cloudflare`, `aws_waf`, `vercel`) and `page_status`
  (JS errors, skipped resources, missing APIs).
- In its default mode (extracting Markdown without scripts, selectors, injected code, or a matching
  site rule other than one with only `removeSections`, `removeRanges`, `unwrap` and `plainMarkdown`), `snitchmd URL` requests Markdown directly
  (`Accept: text/markdown`). If the server returns Markdown (such as cloudflare.com), snitchmd
  passes it through as is, minus the sections and blocks a matching rule's `removeSections`,
  `removeRanges` and `unwrap` name. A `text/plain` answer counts as Markdown only with a matching
  rule's `plainMarkdown`.
- No `window.chrome`, plugins, WebGL, service workers, `navigator.getBattery`, `getUserMedia`.

## Alternatives

Results on the test sites from [sites.md](sites.md), one home IP. snitchmd 2.1 ran on
2026-11-25, the other tools on 2026-11-22.

| Tool                                    | Sites | Content | Empty page | Blocked |
| --------------------------------------- | ----- | ------- | ---------- | ------- |
| snitchmd 2.1                            | 33    | 29      | 3          | 1       |
| CloakBrowser 0.3.31                     | 31    | 25      | 1          | 5       |
| Lightpanda 1.0.5, long wait             | 33    | 27      | 1          | 5       |
| Obscura 0.2.7 `--stealth`               | 33    | 24      | 2          | 5       |
| Firecrawl Local, no cloud               | 31    | 24      | 1          | 5       |
| Lightpanda, UA `OpenAI File Downloader` | 33    | 18      | 4          | 11      |

- Content: the page's content was extracted.
- Empty page: the page loaded, but without the content (a loading shell, a login wall).
- CloakBrowser and Firecrawl Local did not run NYTimes and The Athletic, so they have 31 sites.
- Obscura's 33 sites include NYTimes and The Athletic without a reliable result.
- Firecrawl Local also failed once with an empty response.
- curl_cffi `safari` (one request, no JS) got content on 13 of 33 sites.
- Real Firefox 160 headless was spot-checked only: FT, Quora and Reddit open.

- **Obscura 0.2.7 `--stealth`**
  - Engine: Rust and V8, network fingerprint of Chrome 145.
  - Drawback: does not pass the Cloudflare, AWS WAF and Tumblr JS challenges, even with a 35-second
    wait. Stops inside the Turnstile iframe.

- **Firecrawl Local**
  - Mode: `--browser always`, cloud off.
  - Drawback: plain automated Chromium, `webdriver: true`, CDP visible. The anti-bot part runs in
    their cloud.
  - Privacy: by default (`FIRECRAWL_CLOUD=auto`) URLs are sent to that cloud.

- **CloakBrowser 0.3.31**
  - Engine: patched Chromium 146.
  - Drawback: Reddit gives a captcha by network fingerprint. Needs Docker.

- **curl_cffi, `safari` profile**
  - Engine: none, one HTTP request.
  - Drawback: no JS, so JS challenges and pages built by JS fail.

- **Real Firefox 160, headless**
  - Drawback: needs Firefox. Gives no DOM and no Markdown in that setup.

- **Lightpanda with User-Agent `OpenAI File Downloader`**
  - Source: can1357's claim (x.com/can1357/status/2090837707069014224) that this User-Agent bypasses
    bot detection.
  - Drawback: the claimed bypass did not reproduce from this IP.

## Open questions

- The specific HTTP/2 frame or setting that triggers Reddit's captcha rule remains unidentified.
  Fresh sessions without cookies receive more captcha challenges.
- Only the quality score flags login walls and soft blocks returned with HTTP status 200.
- Open bugs: Flickr emoji panic (not seen on 2026-11-25); Wikipedia table bloat in rs-trafilatura.

# Tasks

- [ ] DSG-002 Log in once and fetch auth-walled pages		#auth !high
  Pages behind a login (X, LinkedIn, Patreon, Substack paywalls) come back with their content.

  `--cookie` and `--cookie-jar` already load and save cookies, but snitchmd has no window to log in
  through, so there is no way to get those cookies.

  DoD: a documented way to log in to a site once, after which `snitchmd --cookie <file> URL` returns
  the logged-in page.

- [x] DSG-024 Wait 30 s only on bot challenges in CLI fetch		#cli !high
  Ordinary pages finish in `snitchmd URL` as soon as they settle, while bot-challenge pages still get the full 30 s window to pass.

  `patches/lightpanda.patch` currently sets `--wait-ms` to `30_000` globally with `--wait-until done`. Any normal site that keeps background JS timers, keepalive requests, or WebSockets open (for example GitHub, Wikipedia, IMDb, Docker Docs) finishes loading in under a second and then waits out the full 30 s cap.

  Separate normal page settlement from bot-challenge waiting in CLI `fetch`, matching the two-stage approach MCP `goto` already uses (`waitOutBotChallenge`): settle normal pages quickly by default, and give up to 30 s only when a bot challenge (`_bot_challenge != null`) is detected. Keep explicit `--wait-ms` and `--wait-until` flags overriding the defaults.

  DoD:
  - ordinary sites with background JS activity (such as `https://github.com/oven-sh/bun` and `https://en.wikipedia.org/wiki/Markdown`) return in seconds instead of hitting the 30 s cap
  - JS bot-challenge sites from `docs/sites.md` (Stack Overflow, Reddit, IMDb, Tumblr, Quora) still pass within the 30 s challenge window
  - explicit `--wait-ms` and `--wait-until` CLI flags still work as overrides
  - `docs/design.md` is updated to match the implemented wait behavior

  **Verified:** With the default wait and `--no-cache`, the Bun repository returned in 1.96 s
  (previously 30.24 s), and the Wikipedia Markdown article in 0.50 s (previously 30.22 s).
  GitHub's Markdown matched byte for byte. Wikipedia differed only in eight footnote link labels.
  The challenge-site acceptance check is still open.
