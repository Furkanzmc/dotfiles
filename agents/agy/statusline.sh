#!/usr/bin/env bash
# Read JSON session data passed via stdin
input=$(cat)

# Extract fields (requires jq)
MODEL=$(echo "$input" | jq -r '.model.display_name // .model.id // "unknown"')
DIR=$(echo "$input" | jq -r '.workspace.current_dir // .cwd // "."')
DIR_NAME=$(basename "$DIR")
CTX_PCT=$(echo "$input" | jq -r '.context_window.used_percentage // 0' | cut -d. -f1)

# Get current git branch if inside a repository
BRANCH=""
if git -C "$DIR" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  BRANCH_NAME=$(git -C "$DIR" branch --show-current 2>/dev/null || git -C "$DIR" rev-parse --short HEAD 2>/dev/null)
  [ -n "$BRANCH_NAME" ] && BRANCH=" | 🌿 $BRANCH_NAME"
fi

# Format output with ANSI colors
printf "\033[36m📁 %s\033[0m%s | \033[33m🧠 %s%%\033[0m | \033[35m🤖 %s\033[0m\n" \
  "$DIR_NAME" "$BRANCH" "$CTX_PCT" "$MODEL"

