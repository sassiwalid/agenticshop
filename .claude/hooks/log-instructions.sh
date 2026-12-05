#!/bin/sh
input=$(cat)

printf '%s\n' "$input" | jq -c '{
  load_reason,
  file_path,
  trigger_file_path,
  globs
}' >> "$CLAUDE_PROJECT_DIR/.claude/loads.log"

exit 0
