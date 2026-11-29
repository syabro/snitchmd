# Skills

# Tasks

- [ ] SKL-017 Detect each agent before installing the skill
  A configured client can receive the snitchmd skill even on its first skill installation.

  Use each client’s configuration directory to decide whether to install and its skill discovery path to decide where. Verify both paths separately for Claude Code, Cursor, and Codex.

  DoD: if `~/.claude` exists but `~/.claude/skills` does not, install to `~/.claude/skills/snitchmd/SKILL.md`. Verify the equivalent first-install case for Cursor and Codex. Do not create configuration directories for absent clients.

- [ ] SKL-018 Report where the skill was installed or why it was skipped
  The installer output tells the user which clients can use the skill and why others did not receive it.

  User decision: keep installation non-interactive.

  DoD: print the destination path on success and a reason for each skipped client. Provide an explicit result even when no supported client is detected.

- [ ] SKL-019 Describe automatic skill use in Claude Code
  The landing page tells Claude Code users how to use the skill without promising a manual slash command.

  DoD: replace the landing page’s `/snitchmd` wording with a concrete example: ask Claude Code to read a web page, and it can select the `snitchmd` skill automatically. With `user-invocable: false`, `/snitchmd` is not a manual slash command. No flag change is required.

- [ ] SKL-021 Update the stale Docker skill page on `skills.sh`
  The `skills.sh` catalog entry matches the current single-binary setup in `skills/snitchmd/SKILL.md`.

  `https://www.skills.sh/syabro/snitchmd/snitchmd` displays a cached `v1` `SKILL.md` describing the retired Docker + CloakBrowser pipeline. Check how `skills.sh` refreshes indexed repositories (for example via `npx skills add https://github.com/syabro/snitchmd --skill snitchmd` or upstream support) and refresh the listing.

  DoD: `https://www.skills.sh/syabro/snitchmd/snitchmd` displays current `skills/snitchmd/SKILL.md` without Docker or CloakBrowser references, or documents the upstream blocker if `skills.sh` does not re-fetch updated skills.
