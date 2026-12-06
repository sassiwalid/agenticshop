#!/bin/sh

input=$(cat)

printf '%s\n' "$input" | jq -c '{
  hook_event_name,
  tool_name,
  tool_input
}' >> "$CLAUDE_PROJECT_DIR/.claude/skill-usage.log"

exit 0