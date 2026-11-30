#!/usr/bin/env bash
# Installs the latest snitchmd release binary into /usr/local/bin or ~/.local/bin,
# and copies SKILL.md into the skill directory of each agent whose config directory exists,
# refreshing any copy installed earlier.
# Usage: install.sh [--uninstall]
set -euo pipefail

RELEASES="https://github.com/syabro/snitchmd/releases/latest/download"
SKILL_URL="https://raw.githubusercontent.com/syabro/snitchmd/master/skills/snitchmd/SKILL.md"
LOCAL_BIN="$HOME/.local/bin"
SYSTEM_TARGET="/usr/local/bin/snitchmd"
LOCAL_TARGET="$LOCAL_BIN/snitchmd"
# AGENT_DIRS[i] is the config directory of agent AGENT_NAMES[i] and SKILL_DIRS[i]
# is where it reads skills; keep the three lists in the same order.
# ~/.agents/skills is the shared location that Codex reads (Cursor reads it too).
AGENT_NAMES=(
  "Claude Code"
  "Codex"
  "Cursor"
)
AGENT_DIRS=(
  "$HOME/.claude"
  "$HOME/.codex"
  "$HOME/.cursor"
)
SKILL_DIRS=(
  "$HOME/.claude/skills"
  "$HOME/.agents/skills"
  "$HOME/.cursor/skills"
)

uninstall() {
  for target in "$SYSTEM_TARGET" "$LOCAL_TARGET"; do
    if [[ -e "$target" ]]; then
      rm -f "$target" && echo "Removed $target"
    fi
  done
  for dir in "${SKILL_DIRS[@]}"; do
    if [[ -d "$dir/snitchmd" ]]; then
      rm -rf "$dir/snitchmd" && echo "Removed $dir/snitchmd"
    fi
  done
  echo "Optional cleanup: rm -rf \"\${XDG_CACHE_HOME:-\$HOME/.cache}/snitchmd\""
}

install_skill() {
  # Install for each agent that is set up, and refresh any copy installed
  # earlier, so no stale skill stays discoverable.
  local agents=()
  for i in "${!AGENT_DIRS[@]}"; do
    if [[ -d "${AGENT_DIRS[$i]}" || -f "${SKILL_DIRS[$i]}/snitchmd/SKILL.md" ]]; then
      agents+=("$i")
    else
      echo "Skipped skill for ${AGENT_NAMES[$i]}: ${AGENT_DIRS[$i]} not found."
    fi
  done
  if [[ ${#agents[@]} -eq 0 ]]; then
    echo "No supported agent found; the skill was not installed."
    return 0
  fi

  local skill_tmp skill_file
  skill_tmp="$(mktemp)"
  if curl -fsSL "$SKILL_URL" -o "$skill_tmp"; then
    for i in "${agents[@]}"; do
      skill_file="${SKILL_DIRS[$i]}/snitchmd/SKILL.md"
      if ! mkdir -p "${SKILL_DIRS[$i]}/snitchmd" || ! cp "$skill_tmp" "$skill_file"; then
        echo "Skipped skill for ${AGENT_NAMES[$i]}: could not write $skill_file." >&2
      elif [[ -d "${AGENT_DIRS[$i]}" ]]; then
        echo "Installed skill for ${AGENT_NAMES[$i]} to $skill_file"
      else
        echo "Refreshed the skill installed earlier at $skill_file"
      fi
    done
  else
    for i in "${agents[@]}"; do
      echo "Skipped skill for ${AGENT_NAMES[$i]}: failed to download SKILL.md." >&2
    done
  fi
  rm -f "$skill_tmp"
}

if [[ "${1:-}" == "--uninstall" ]]; then
  uninstall
  exit 0
fi

case "$(uname -s)-$(uname -m)" in
  Darwin-arm64) asset="snitchmd-darwin-arm64" ;;
  Darwin-x86_64) asset="snitchmd-darwin-x86_64" ;;
  Linux-x86_64) asset="snitchmd-linux-x86_64" ;;
  Linux-aarch64) asset="snitchmd-linux-arm64" ;;
  *)
    echo "snitchmd: no prebuilt binary for $(uname -s) $(uname -m); build from source (see README)." >&2
    exit 1
    ;;
esac

if [[ -d /usr/local/bin && -w /usr/local/bin ]]; then
  target="$SYSTEM_TARGET"
else
  mkdir -p "$LOCAL_BIN"
  target="$LOCAL_TARGET"
  case ":$PATH:" in
    *":$LOCAL_BIN:"*) ;;
    *) echo "snitchmd: add $LOCAL_BIN to PATH if snitchmd is not found after install." >&2 ;;
  esac
fi

tmp="$(mktemp)"
trap 'rm -f "$tmp"' EXIT
curl -fSL "$RELEASES/$asset" -o "$tmp"
chmod +x "$tmp"
mv "$tmp" "$target"
echo "Installed to $target."
install_skill
echo "Run: snitchmd https://example.com"
