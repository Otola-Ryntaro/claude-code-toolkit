#!/usr/bin/env bash
# claude-code-toolkit installer
# Copies skills/ and commands/ into ~/.claude/

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CLAUDE_HOME="${CLAUDE_HOME:-$HOME/.claude}"

SKILLS_SRC="$SCRIPT_DIR/skills"
COMMANDS_SRC="$SCRIPT_DIR/commands"
SKILLS_DST="$CLAUDE_HOME/skills"
COMMANDS_DST="$CLAUDE_HOME/commands"

echo "==> Installing into $CLAUDE_HOME"
mkdir -p "$SKILLS_DST" "$COMMANDS_DST"

confirm_overwrite() {
  local target="$1"
  if [[ -e "$target" ]]; then
    read -r -p "    overwrite $target ? [y/N] " ans
    [[ "$ans" =~ ^[Yy]$ ]]
  else
    return 0
  fi
}

# Skills
for skill_dir in "$SKILLS_SRC"/*/; do
  [[ -d "$skill_dir" ]] || continue
  name="$(basename "$skill_dir")"
  dst="$SKILLS_DST/$name"
  echo "--> Skill: $name"
  if confirm_overwrite "$dst"; then
    rm -rf "$dst"
    cp -r "$skill_dir" "$dst"
    echo "    installed: $dst"
  else
    echo "    skipped: $dst"
  fi
done

# Commands
for cmd_file in "$COMMANDS_SRC"/*.md; do
  [[ -f "$cmd_file" ]] || continue
  name="$(basename "$cmd_file")"
  dst="$COMMANDS_DST/$name"
  echo "--> Command: $name"
  if confirm_overwrite "$dst"; then
    cp "$cmd_file" "$dst"
    echo "    installed: $dst"
  else
    echo "    skipped: $dst"
  fi
done

echo ""
echo "Done. Restart Claude Code to pick up the new skills/commands."
