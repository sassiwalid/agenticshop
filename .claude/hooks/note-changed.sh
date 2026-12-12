#!/bin/bash
# PostToolUse on Edit|Write: note each Swift file Claude changes, one list per session.
set -u
INPUT=$(cat)
FILE=$(printf '%s' "$INPUT" | jq -r '.tool_input.file_path // ""')
SESSION=$(printf '%s' "$INPUT" | jq -r '.session_id')
case "$FILE" in *.swift) ;; *) exit 0 ;; esac
mkdir -p "$CLAUDE_PROJECT_DIR/.claude/changed"
printf '%s\n' "$FILE" >> "$CLAUDE_PROJECT_DIR/.claude/changed/$SESSION"
exit 0