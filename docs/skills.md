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
