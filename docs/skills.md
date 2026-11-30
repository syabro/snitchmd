# Skills

## Installing the skill

`install.sh` installs `SKILL.md` for every agent whose config directory exists:

| Agent | Config directory | Skill goes to |
|---|---|---|
| Claude Code | `~/.claude` | `~/.claude/skills/snitchmd/` |
| Codex | `~/.codex` | `~/.agents/skills/snitchmd/` |
| Cursor | `~/.cursor` | `~/.cursor/skills/snitchmd/` |

A missing skills directory is created. Config directories are never created. A copy left by an earlier install is refreshed even if its agent is gone. `install.sh --uninstall` removes the skill from all three locations.

The installer prints one line per agent: where the skill was installed or refreshed, or why it was skipped. A missing config directory is reported on stdout; a failed download or a `SKILL.md` that could not be written goes to stderr. With no agent found it says so. These lines are informational: the installer's exit status reflects the binary install, not the skill. Installation never asks questions.

# Tasks

- [x] SKL-017 Detect each agent before installing the skill
  A configured client can receive the snitchmd skill even on its first skill installation.

  Use each client’s configuration directory to decide whether to install and its skill discovery path to decide where. Verify both paths separately for Claude Code, Cursor, and Codex.

  DoD: if `~/.claude` exists but `~/.claude/skills` does not, install to `~/.claude/skills/snitchmd/SKILL.md`. Verify the equivalent first-install case for Cursor and Codex. Do not create configuration directories for absent clients.

  **Implemented:**
  - The skill is installed when the agent's config directory exists, even on its first skill installation
  - Codex gets the skill in `~/.agents/skills`, the location it reads
  - Copies from earlier installs are refreshed, so no stale skill stays visible
  - Checked in isolated home folders for each agent alone, no agents, and an old leftover copy

- [x] SKL-018 Report where the skill was installed or why it was skipped
  The installer output tells the user which clients can use the skill and why others did not receive it.

  User decision: keep installation non-interactive.

  DoD: print the destination path on success and a reason for each skipped client. Provide an explicit result even when no supported client is detected.

  **Implemented:**
  - Each agent gets a line: the installed `SKILL.md` path, or the reason it was skipped
  - Download and write failures are reported per agent, and the other agents still get the skill
  - A machine with no supported agent gets an explicit "not installed" line

- [x] SKL-019 Describe automatic skill use in Claude Code
  The landing page tells Claude Code users how to use the skill without promising a manual slash command.

  DoD: replace the landing page’s `/snitchmd` wording with a concrete example: ask Claude Code to read a web page, and it can select the `snitchmd` skill automatically. With `user-invocable: false`, `/snitchmd` is not a manual slash command. No flag change is required.

  **Implemented:**
  - The "Ready for AI agents" block no longer mentions `/snitchmd`
  - It shows the real use: ask Claude Code to “read example.com”, and it picks the skill on its own
  - Checked at desktop, tablet and phone widths in both themes: no overflow, the block keeps the height of its neighbours

- [x] SKL-021 Update the stale Docker skill page on `skills.sh`
  The `skills.sh` catalog entry matches the current single-binary setup in `skills/snitchmd/SKILL.md`.

  `https://www.skills.sh/syabro/snitchmd/snitchmd` displays a cached `v1` `SKILL.md` describing the retired Docker + CloakBrowser pipeline. Check how `skills.sh` refreshes indexed repositories (for example via `npx skills add https://github.com/syabro/snitchmd --skill snitchmd` or upstream support) and refresh the listing.

  DoD: `https://www.skills.sh/syabro/snitchmd/snitchmd` displays current `skills/snitchmd/SKILL.md` without Docker or CloakBrowser references, or documents the upstream blocker if `skills.sh` does not re-fetch updated skills.

  **Implemented:**
  - The `skills` CLI rejected `SKILL.md` because the unquoted description contained `text: prints`, invalid in strict YAML; the description is now quoted
  - The page refreshes when `npx skills add https://github.com/syabro/snitchmd --skill snitchmd` sends its install telemetry; with `DISABLE_TELEMETRY` or `DO_NOT_TRACK` set, nothing is sent and the page stays stale
  - `https://www.skills.sh/syabro/snitchmd/snitchmd` now shows the current single-binary `SKILL.md`, with no Docker or CloakBrowser text
