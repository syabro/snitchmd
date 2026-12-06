revise

1. **P1 — Make retention checks independent of removal selectors.** The plan defines expected text as original review content “minus the rule’s removals”. This cannot detect over-deletion by selectors such as `[id^="review-"] .z-10`. Deleted review text would also disappear from the expected set.

   Change the plan to collect required review fields before applying removals. Exclude only independently identified avatars, controls and popovers. Add a negative control that deletes one review answer and requires the retention check to fail. Truncating the output does not exercise this blind spot.

2. **P1 — Specify consistent artifacts for all three verification URLs.** Fresh Markdown cannot reliably be checked against planning-time HTML after reviews change. Furthermore, live `--html-output` contains the DOM after rule removals, so it cannot establish that those removals preserved everything.

   In 3rdparty/lightpanda/src/lightpanda.zig, removal precedes output generation.

   ```zig
   try removeMatching(frame, opts.rule.remove);
   ```

   The existing tests/rules.bats helper also captures only Markdown.

   ```bash
   XDG_CONFIG_HOME="$BATS_FILE_TMPDIR/cfg" run --separate-stderr "$snitchmd" --no-cache "$1"
   ```

   Amend the plan to preserve Coupler.io Markdown and HTML during its existing Bats fetch. Run deterministic retention checks against the exact saved inputs used to produce each offline result. For changed live pages, require a same-response pre-removal baseline or explicitly report removal retention as unverified. Keep the total at nine domain fetches.

3. **P2 — Remove assumptions about review wording from live assertions.** “No line of exactly two letters” also rejects legitimate answers such as “No” or “OK”. Requiring ten titled reviews and an AI summary assumes a particular ungated/gated mixture, not merely correct extraction.

   Keep exact avatar and gated-card assertions in the fixture. For live output, derive expected title and summary counts from the corresponding captured DOM. Do not classify arbitrary two-letter review text as junk.