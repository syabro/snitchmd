#!/usr/bin/env bats
# Behavioral tests for every rule in rules.json against live pages.
# Binary under test: $SNITCHMD (default dist/snitchmd). Needs network.
# Set RUN_PROTECTED=1 to include WAF/DataDome targets (amazon, goodreads, wsj).

bats_require_minimum_version 1.5.0

root="$(cd "$BATS_TEST_DIRNAME/.." && pwd)"
snitchmd="${SNITCHMD:-$root/dist/snitchmd}"

setup_file() {
  mkdir -p "$BATS_FILE_TMPDIR/cfg/snitchmd"
  cp "$root/rules.json" "$BATS_FILE_TMPDIR/cfg/snitchmd/rules.json"
}

fetch_with_rules() {
  XDG_CONFIG_HOME="$BATS_FILE_TMPDIR/cfg" run --separate-stderr "$snitchmd" --no-cache "$1"
  echo "$stderr" | tail -n 3
  [ "$status" -eq 0 ]
  [[ "$stderr" != *"site rule content"* ]]
}

@test "reddit feed waits for second batch and drops ad links" {
  fetch_with_rules "https://www.reddit.com/r/programming/"
  posts="$({ grep -o '/r/programming/comments/[^ )]*' <<<"$output" || true; } | sort -u | wc -l)"
  [ "$posts" -ge 10 ]
  [[ "$output" != *"alb.reddit.com"* ]]
}

@test "reddit post returns comments and drops ad links" {
  fetch_with_rules "https://www.reddit.com/r/LGOLED/comments/1wv889y/lg_c2_webos_26_root_glasshouse_installation/"
  [[ "$output" == *"I managed to root my C2 today"* ]]
  [[ "$output" == *"What’s the benefit besides removing ads on YouTube?"* ]]
  [[ "$output" == *"Don't do it if you are 5. You'll brick the TV."* ]]
  [[ "$output" == *"Worked on my C5, version 43.12.73."* ]]
  [[ "$output" == *"Root it and block all OTA updates."* ]]
  [[ "$output" != *"alb.reddit.com"* ]]
}

@test "reddit post returns only the post and comments as clean Markdown" {
  fetch_with_rules "https://www.reddit.com/r/DigitalMarketing/comments/1qzyxik/breaking_down_tool_for_tiktok/"
  [[ "$output" == $'# Breaking Down Tool for TikTok\n\n'* ]]
  [[ "$output" == *$'\n\nI discovered that manually searching for influencers'* ]]
  [[ "$output" == *$'[ZebWang](https://www.reddit.com/user/ZebWang/)\n\nOP\n\nDoes anyone have any additional thoughts'* ]]
  for chrome in "Sort by" "Open comment sort options" "Comments Section" "0:00" "Read More" "Vote" "•" "[](" "[ "; do
    [[ "$output" != *"$chrome"* ]]
  done
}

@test "shopify app listing returns only the listing as clean Markdown" {
  fetch_with_rules "https://apps.shopify.com/pricemole"
  [[ "$output" == $'# PriceMole: Competitor Tracking\n\nPricing\n\n'* ]]
  for part in $'\n\nRating\n\n' $'\n\nDeveloper\n\n' $'\n\n## Pricing\n\n' $'\n\n## Reviews (' $'\n\n## Support\n\n' $'\n\nLaunched\n\n'; do
    [[ "$output" == *"$part"* ]]
  done
  for chrome in "Featured images gallery" "... more" "feature_handles" "More apps like this" "Want to add an app" "[Install]"; do
    [[ "$output" != *"$chrome"* ]]
  done
}

@test "datarade data product returns only the product as clean Markdown" {
  fetch_with_rules "https://datarade.ai/data-products/google-search-engine-ranking-data-1bn-serps-monthly-100-iglg-networks"
  [[ "$output" == $'# Google Search Engine Ranking Data - 1Bn+ SERPs Monthly'*$'\n\n[IGLG Networks](/data-providers/iglg-networks/profile)\n\n'* ]]
  for part in $'\n\nCore Data Extraction Capabilities\\\n' $'\n\n## Pricing\n\n' '$225 / 1000000 SERPs' $'\n\n## Frequently asked questions\n\n'; do
    [[ "$output" == *"$part"* ]]
  done
  # Small Business is an inactive company size on this product.
  for chrome in "Contact Provider" "Save for later" "Sign In To Preview Data" "xxxxxxxxxx" "Verified Data Provider" "Request detailed pricing" "Related Products" "Related Searches" "Report this product" "Trusted by" "Small Business" '$250' "[#"; do
    [[ "$output" != *"$chrome"* ]]
  done
}

@test "capterra review page returns only the reviews as clean Markdown" {
  fetch_with_rules "https://www.capterra.com/p/202311/Coupler-io/reviews/"
  [[ "$output" == $'# Reviews of Coupler.io\n\n'* ]]
  for part in $'\n\n## Showing most helpful reviews\n\n' $'\n\nShowing 1-25 of ' $'\n\n### "'; do
    [[ "$output" == *"$part"* ]]
  done
  # Whole lines only: review text may mention the same words.
  chrome="$(grep -cxF -e "Last updated" -e "## Pros and Cons in Reviews" -e "Sort by:" -e "Review Source" \
    -e "Log in to unlock the full review, detailed ratings, and pros & cons" -e "Unlock full review" -e "Similar Products" <<<"$output" || true)"
  [ "$chrome" -eq 0 ]
  [[ "$output" != *"[View alternatives]("* && "$output" != *$'\nProvider data verified'* ]]
}

@test "n8n integration page returns the intro, supported actions and FAQ as clean Markdown" {
  fetch_with_rules "https://n8n.io/integrations/shopify/and/whatsapp-business-cloud/"
  [[ "$output" == $'# Shopify and WhatsApp Business Cloud integration\n\n'* ]]
  for part in $'\n\n## Shopify supported actions\n\n' $'\n\n| Create ' $'\n\n## FAQ about ' $'\n\n### '; do
    [[ "$output" == *"$part"* ]]
  done
  broken="$(grep -cE '^(\[#|\]\()' <<<"$output" || true)"
  [ "$broken" -eq 0 ]
  chrome="$(grep -cxF -e "Trusted by teams building smarter workflows." -e "Supercharge your CRM" <<<"$output" || true)"
  [ "$chrome" -eq 0 ]
  [[ "$output" != *"llms.txt"* && "$output" != *"## Why use n8n"* && "$output" != *"## Other integrations"* ]]
}

@test "n8n workflow template returns only the template as clean Markdown" {
  fetch_with_rules "https://n8n.io/workflows/5831-automate-support-qa-reviews-with-intercom-gpt-and-google-sheets/"
  [[ "$output" == $'# Automate support QA reviews with Intercom, GPT and Google Sheets\n\nCreated by\n\n'* ]]
  [[ "$output" == *$'\n\nCategories\n\n'* ]]
  # The description follows the metadata: its own sections and list items.
  description="${output#*$'\n\nCategories\n\n'}"
  [[ "$description" == *$'\n\n## '* && "$description" == *$'\n- '* ]]
  [ "${#description}" -gt 500 ]
  broken="$(grep -cE '^(\[#|\]\()' <<<"$output" || true)"
  [ "$broken" -eq 0 ]
  [[ "$output" != *"llms.txt"* && "$output" != *"[Back to Templates]"* && "$output" != *"## More templates"* ]]
}

@test "freelancer project page returns only the job post as clean Markdown" {
  fetch_with_rules "https://www.freelancer.com/projects/shopify-development/Set-Shopify-Bundles"
  [[ "$output" == $'# Set Up 20 Shopify Bundles\n\n## '* ]]
  [ "$(grep -c '^## ' <<<"$output")" -eq 1 ]
  [[ "$output" == *$'\n\nProject ID: '* && "$output" == *$'\n\n### About the project\n\n'* ]]
  # The description, its first and last paragraph.
  [[ "$output" == *$'\n\nI need the first twenty bundle '* && "$output" == *$'\n\nI need 1 example done before I can proceed with the milestone.\n\n'* ]]
  # Whole lines only: the description may mention the same words.
  chrome="$(grep -cxF -e "### Looking to make some money?" -e "### Benefits of bidding on Freelancer" \
    -e "It's free to sign up and bid on jobs" -e "Apply for similar jobs" <<<"$output" || true)"
  [ "$chrome" -eq 0 ]
  # Bids start with the bidder's profile link; the bid list opens with the average bid.
  bids="$(grep -cE '^\[@|freelancers are bidding on average|^Awarded to' <<<"$output" || true)"
  [ "$bids" -eq 0 ]
}

@test "clay integration action returns the hero and overview as clean Markdown" {
  fetch_with_rules "https://www.clay.com/integrations/action/create-personalized-landing-page-prismic"
  [[ "$output" == $'# Create Personalized Landing Page with Prismic\n\nThis action '* ]]
  [ "$(grep -c '^#' <<<"$output")" -eq 1 ]
  [[ "$output" == *$'\n\ndata input\n\n['*'](/integrations/data-points/'* && "$output" == *$'\n\nData output\n\n'* ]]
  # Clay's own Markdown answer: frontmatter, JSON-LD fence, banner, crumbs, cards.
  [[ "$output" != *'```'* && "$output" != *"@context"* && "$output" != *"GTM engineering"* ]]
  [[ "$output" != *"[All integrations]"* && "$output" != *"Other actions with"* && "$output" != *"Clay University"* ]]
  [[ "$output" != *"Data strength"* ]]
  [ "$(grep -c '^---$' <<<"$output" || true)" -eq 0 ]
}

@test "clay template returns only the template description as clean Markdown" {
  fetch_with_rules "https://www.clay.com/templates/automate-pre-meeting-notes-in-notion"
  [[ "$output" == $'# Automate pre-meeting notes in Notion\n\n'* ]]
  [ "$(grep -c '^#' <<<"$output")" -eq 1 ]
  [[ "$output" == *$'\n1. '* && "$output" == *"[Claybook]("* ]]
  [[ "$output" != *'```'* && "$output" != *"@context"* && "$output" != *"GTM engineering"* ]]
  [[ "$output" != *"[All templates]"* && "$output" != *"Learn with our resources"* && "$output" != *"Clay University"* ]]
  [[ "$output" != *"Dynamic label"* && "$output" != *"Duplicate this template"* ]]
  [ "$(grep -c '^---$' <<<"$output" || true)" -eq 0 ]
}

@test "apify actor page returns its own Markdown without platform sections" {
  fetch_with_rules "https://apify.com/foxlabs/producthunt-launch-leads"
  [[ "$output" == '# Product Hunt Launch Leads'*$'Actor\n\n'* ]]
  # Heading lines outside fenced code blocks.
  headings="$(awk '/^(```|~~~)/ { fence = !fence; next } !fence && /^#/' <<<"$output")"
  grep -qx '# README' <<<"$headings"
  grep -qx '# Actor input Schema' <<<"$headings"
  grep -qx '### ❓ Frequently Asked Questions (FAQ)' <<<"$headings"
  [ -z "$(grep -xE "## What's an Apify Actor\?|## How to integrate an Actor\?|# Changelog|# API|## MCP server setup|## OpenAPI specification" <<<"$headings" || true)" ]
  [[ "$output" == *'```json'* && "$output" != *"mcpServers"* ]]
}

@test "apify actor input schema page returns its own Markdown with fenced code" {
  fetch_with_rules "https://apify.com/apify/web-scraper/input-schema"
  [[ "$output" == '# Web Scraper (`apify/web-scraper`) Actor'* ]]
  headings="$(awk '/^(```|~~~)/ { fence = !fence; next } !fence && /^#/' <<<"$output")"
  grep -qx '# Actor input Schema' <<<"$headings"
  [ -z "$(grep -xE "## What's an Apify Actor\?|## How to integrate an Actor\?|# Changelog|# API" <<<"$headings" || true)" ]
  fences="$(grep -c '^```' <<<"$output" || true)"
  [ "$fences" -ge 10 ] && [ $((fences % 2)) -eq 0 ]
}

@test "apify actor API page keeps the API section with fenced code" {
  fetch_with_rules "https://apify.com/foxlabs/company-enrichment/api"
  [[ "$output" == '# Company Data Enrichment'*$'Actor\n\n'* ]]
  headings="$(awk '/^(```|~~~)/ { fence = !fence; next } !fence && /^#/' <<<"$output")"
  grep -qx '# API' <<<"$headings"
  [ -z "$(grep -xE "## What's an Apify Actor\?|## How to integrate an Actor\?|# Changelog" <<<"$headings" || true)" ]
  [[ "$output" == *$'\n```javascript\nimport { ApifyClient } from '* && "$output" == *$'\n```python\n'* ]]
}

@test "shopify community thread returns the discussion as clean Markdown" {
  fetch_with_rules "https://community.shopify.com/t/best-app-for-bulk-uploading-resizing-images/54918"
  [[ "$output" == $'# Best App for Bulk Uploading & Resizing Images?\n\n**Author:** [@WeStan](https://community.shopify.com/u/WeStan)\\\n**Post date:** ['* ]]
  [[ "$output" == *$'\n\nI’m currently in the process of preparing hundreds of listings'* ]]
  # Every post keeps its author line, followed by its date line.
  authors="$(grep -c '^\*\*Author:\*\* \[@[^]]*\](https://community.shopify.com/u/[^)]*)\\$' <<<"$output" || true)"
  dated="$(grep -A1 '^\*\*Author:\*\* ' <<<"$output" | grep -c '^\*\*Post date:\*\* \[' || true)"
  [ "$authors" -ge 3 ] && [ "$dated" -eq "$authors" ]
  for chrome in "<div" "</div>" "AI-generated summary" "**URL:**" "**Posts on this page:**" "avatars.discourse-cdn.com" "/user_avatar/"; do
    [[ "$output" != *"$chrome"* ]]
  done
}

@test "shopify community reply permalink returns the reply it names" {
  fetch_with_rules "https://community.shopify.com/t/best-app-for-bulk-uploading-resizing-images/54918/2"
  [[ "$(grep -m1 '^\*\*Author:\*\*' <<<"$output")" == *"[@JoesIdeas]"* ]]
  [[ "$output" == *"I’ve used [Photo Resize app]"* ]]
}

@test "meta.discourse.org thread returns every post of the page" {
  fetch_with_rules "https://meta.discourse.org/t/understanding-discourse-for-new-users/96331"
  [[ "$output" == $'# Understanding Discourse for new users\n\n**Author:** [@Discourse](https://meta.discourse.org/u/Discourse)\\\n'* ]]
  authors="$(grep -c '^\*\*Author:\*\* \[@[^]]*\](https://meta.discourse.org/u/[^)]*)\\$' <<<"$output" || true)"
  [ "$authors" -ge 3 ]
  for chrome in "<div" "</div>" "**URL:**" "**Posts on this page:**" "/user_avatar/"; do
    [[ "$output" != *"$chrome"* ]]
  done
}

@test "g2 documentation article returns the article as clean Markdown" {
  fetch_with_rules "https://documentation.g2.com/docs/buyer-intent-data-reference"
  [[ "$stderr" == *"quality=null"* ]]
  [[ "$output" == $'# Buyer Intent data reference\n\nBuyer Intent data gives insight into software-buyer activity'* ]]
  tables="$(grep -c '^| --- |' <<<"$output" || true)"
  [ "$tables" -ge 7 ]
  [[ "$output" == *'| `signal_type` |'* ]]
  for chrome in '```' "title: " "Documentation Index" "llms.txt"; do
    [[ "$output" != *"$chrome"* ]]
  done
}

@test "g2 documentation home returns the intro and recent articles as clean Markdown" {
  fetch_with_rules "https://documentation.g2.com/"
  [[ "$stderr" == *"quality=null"* ]]
  [[ "$output" == $'# G2\n\n## G2 Documentation\n\nGuides for building your G2 presence'* ]]
  [[ "$output" == *$'\n### Recently Created Articles\n\n- ['* ]]
  recent="$(grep -c '^- \[[^]]*\](/docs/[^)]*)$' <<<"$output" || true)"
  [ "$recent" -ge 3 ]
  indented="$(grep -c '^    ' <<<"$output" || true)"
  [ "$indented" -eq 0 ]
  for chrome in '```' "title: " "Documentation Index" "llms.txt" "[![" "cdn.document360.io"; do
    [[ "$output" != *"$chrome"* ]]
  done
}

@test "shopify.dev API reference returns the reference as clean Markdown" {
  fetch_with_rules "https://shopify.dev/docs/api/admin-graphql/latest/mutations/collectionUpdate"
  [[ "$stderr" == *"quality=null"* ]]
  [[ "$output" == $'# collectionUpdate\n\nmutation\n\n'* ]]
  for section in "## Arguments" "## CollectionUpdatePayload returns" "## Examples"; do
    [[ "$output" == *$'\n'"$section"$'\n'* ]]
  done
  examples="$(grep -c '^\* ### ' <<<"$output" || true)"
  [ "$examples" -ge 5 ]
  queries="$(grep -c '^  ```graphql$' <<<"$output" || true)"
  [ "$queries" -ge 5 ]
  frontmatter="$(grep -cE '^(title|description|api_version|source_url):' <<<"$output" || true)"
  [ "$frontmatter" -eq 0 ]
}

@test "cloudflare developer docs page returns its served Markdown from the H1" {
  fetch_with_rules "https://developers.cloudflare.com/workers/"
  [[ "$stderr" == *"quality=null"* ]]
  [[ "$output" == $'# Cloudflare Workers\n\nA serverless platform'* ]]
  for chrome in "title: " "Skip to content" "llms.txt"; do
    [[ "$output" != *"$chrome"* ]]
  done
}

@test "x profile returns bio, pinned post, and recent posts" {
  fetch_with_rules "https://x.com/can1357"
  [[ "$output" == *"I break software for a living"* ]]
  [[ "$output" == *"x86-64 instruction set"* ]]
  statuses="$({ grep -o '/can1357/status/[0-9]*' <<<"$output" || true; } | sort -u | wc -l)"
  [ "$statuses" -ge 3 ]
}

@test "x status returns tweet text" {
  fetch_with_rules "https://x.com/can1357/status/2090837707069014224"
  [[ "$output" == *"UA spoofing is back on baby"* ]]
}

@test "wikipedia en drops navbox bloat on Red_panda" {
  fetch_with_rules "https://en.wikipedia.org/wiki/Red_panda"
  [ "${#output}" -lt 400000 ]
  [[ "$output" == *"Red panda"* ]]
  [[ "$output" == *"Habitat"* ]]
  [[ "$output" != *"Taxon identifiers"* ]]
}

@test "wikipedia en keeps navbox on template pages" {
  fetch_with_rules "https://en.wikipedia.org/wiki/Template:Carnivora"
  [[ "$output" == *"Carnivora"* ]]
  [[ "$output" == *"Ailuridae"* ]]
}

@test "wikipedia ru extracts article cleanly" {
  fetch_with_rules "https://ru.wikipedia.org/wiki/%D0%9C%D0%B0%D0%BB%D0%B0%D1%8F_%D0%BF%D0%B0%D0%BD%D0%B4%D0%B0"
  [ "${#output}" -lt 400000 ]
  [[ "$output" == *"Малая панда"* ]]
  [[ "$output" == *"Ареал"* ]]
  [[ "$output" != *"Ссылки на внешние ресурсы"* ]]
  [[ "$output" != *"Большая датская"* ]]
}

@test "linkedin company extracts main content behind login modal" {
  fetch_with_rules "https://www.linkedin.com/company/microsoft/"
  [[ "$output" == *"Microsoft"* ]]
  [[ "$output" == *"Redmond, Washington"* ]]
}

@test "facebook post drops related reels carousel" {
  fetch_with_rules "https://www.facebook.com/facebook/posts/1733195668852446"
  [[ "$output" == *"rainbow forming"* ]]
  [[ "$output" != *"?s=ifu"* ]]
}

@test "upwork job page returns the job post without promo blocks" {
  fetch_with_rules "https://www.upwork.com/freelance-jobs/apply/TikTok-LIVE-Data-Extraction-Automation-Developer-High-Volume-Data-Collection_~022121010459252528634"
  [[ "$output" == "# TikTok LIVE Data Extraction"* ]]
  [[ "$output" == *$'Job Type: Fixed-price project with potential ongoing work\\\nExperience Level:'* ]]
  [[ "$output" == *$'\n##### Skills and Expertise\n'* ]]
  [[ "$output" == *$'\nScrapy\n'* ]]
  [[ "$output" == *$'\n##### About the client\n'* ]]
  [[ "$output" != *"Explore similar jobs"* ]]
  [[ "$output" != *"About Upwork"* ]]
  [[ "$output" != *"This range includes"* ]]
  [[ "$output" != *"@context"* ]]
}

@test "washington post drops top navigation bar" {
  fetch_with_rules "https://www.washingtonpost.com/"
  head_chunk="${output:0:200}"
  [[ "$head_chunk" != *"https://www.washingtonpost.com/politics/"* ]]
  [[ "$head_chunk" != *"https://www.wpintelligence.com/"* ]]
  [ "${#output}" -gt 5000 ]
}

@test "delta flight deals overview returns the deal cards and destinations without terms" {
  fetch_with_rules "https://www.delta.com/us/en/flight-deals/overview"
  [[ "$output" == $'# Flight Deals & Destinations\n\n'* ]]
  [[ "$output" == *"](/us/en/flight-deals/current-flight-deals)"* && "$output" == *"](/us/en/flight-deals/premium-cabin-flight-deals)"* ]]
  [[ "$output" == *$'\n## Explore Destinations\n'* ]]
  cities="$({ grep -o '(/us/en/flight-deals/[^)]*/flights-to-[^)]*)' <<<"$output" || true; } | sort -u | wc -l)"
  [ "$cities" -ge 30 ]
  for chrome in "Terms & Conditions" "Travel Planning" "INTERACTIVE ROUTE MAP" "Go See With SkyMiles"; do
    [[ "$output" != *"$chrome"* ]]
  done
}

@test "nike catalog returns the product cards with links and prices" {
  fetch_with_rules "https://www.nike.com/w/mens-shoes-nik1zy7ok"
  # Each card: name linked to its product page, then subtitle and price lines.
  products="$({ grep -oE '^\[[^]]+\]\(https://www\.nike\.com/t/[^)]+\)' <<<"$output" || true; } | sort -u | wc -l)"
  prices="$(grep -cxE '\$[0-9]+(\.[0-9]{2})?' <<<"$output" || true)"
  [ "$products" -ge 20 ]
  [ "$prices" -ge 20 ]
  [[ "$output" != *"We had an issue with your request"* ]]
}

@test "amazon product page returns title and bullets (WAF)" {
  [ "${RUN_PROTECTED:-}" = "1" ] || skip "set RUN_PROTECTED=1 to run WAF/DataDome tests"
  fetch_with_rules "https://www.amazon.com/dp/B0BSHF7WHW"
  [[ "$output" == *"MacBook Pro"* ]]
  [[ "$output" == *"About this item"* ]]
}

@test "amazon slugged product page returns title and bullets (WAF)" {
  [ "${RUN_PROTECTED:-}" = "1" ] || skip "set RUN_PROTECTED=1 to run WAF/DataDome tests"
  fetch_with_rules "https://www.amazon.com/Apple-2023-MacBook-Pro-Laptop/dp/B0BSHF7WHW"
  [[ "$output" == *"MacBook Pro"* ]]
  [[ "$output" == *"About this item"* ]]
}

@test "amazon search returns the product results without filters and popovers (WAF)" {
  [ "${RUN_PROTECTED:-}" = "1" ] || skip "set RUN_PROTECTED=1 to run WAF/DataDome tests"
  fetch_with_rules "https://www.amazon.com/s?k=mechanical+keyboard"
  # Each result: title linked to its product page, rating, price linked to the same page.
  titles="$(grep -cE '^\[## .*$' <<<"$output" || true)"
  products="$({ grep -oE '\]\(/[^)]*/dp/[A-Z0-9]{10}/' <<<"$output" || true; } | sort -u | wc -l)"
  ratings="$(grep -cxE '[1-5]\.[0-9]' <<<"$output" || true)"
  prices="$(grep -cE '^\[[^]]*[0-9]\.[0-9]{2}[^]]*\]\(/' <<<"$output" || true)"
  [ "$titles" -ge 10 ]
  [ "$products" -ge 10 ]
  [ "$ratings" -ge 10 ]
  [ "$prices" -ge 10 ]
  for chrome in "javascript:" "Price, product page" "Global Recycled Standard" "Products highlighted as" "Related searches" "Need help?" "/sspa/" "#s-skipLink"; do
    [[ "$output" != *"$chrome"* ]]
  done
  [ "$(grep -c '](/s?k=' <<<"$output" || true)" -eq 0 ]
}

@test "trustpilot company page returns the review list" {
  fetch_with_rules "https://www.trustpilot.com/review/www.amazon.com"
  # One review per line: reviewer, country, their review count, then title, text and date.
  reviews="$(grep -cE '•[0-9,]+ reviews?' <<<"$output" || true)"
  [ "$reviews" -ge 15 ]
  dates="$(grep -cE '(January|February|March|April|May|June|July|August|September|October|November|December) [0-9]{1,2}, 20[0-9]{2}' <<<"$output" || true)"
  [ "$dates" -ge 15 ]
  # The title and text make each line long; header and footer alone are short.
  long="$(grep -cE '^.{150,}$' <<<"$output" || true)"
  [ "$long" -ge 15 ]
  for chrome in "Write a review" "How Trustpilot labels reviews" "UsefulShare" "Most recent"; do
    [[ "$output" != *"$chrome"* ]]
  done
}

@test "goodreads book page returns title, author, and synopsis (WAF)" {
  [ "${RUN_PROTECTED:-}" = "1" ] || skip "set RUN_PROTECTED=1 to run WAF/DataDome tests"
  fetch_with_rules "https://www.goodreads.com/book/show/5470.1984"
  [[ "$output" == *"# 1984"* ]]
  [[ "$output" == *"George Orwell"* ]]
  [[ "$output" == *"1984 has come"* ]]
}

@test "wsj drops doubleclick tracking links (DataDome)" {
  [ "${RUN_PROTECTED:-}" = "1" ] || skip "set RUN_PROTECTED=1 to run WAF/DataDome tests"
  fetch_with_rules "https://www.wsj.com/"
  [[ "$output" != *"ad.doubleclick.net"* ]]
  [ "${#output}" -gt 10000 ]
}
