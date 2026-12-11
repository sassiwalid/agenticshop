#!/bin/bash
# PostToolUse on Edit|Write: format the Swift file Claude just changed, and send back what formatting couldn't fix.
set -u
INPUT=$(cat)
FILE=$(printf '%s' "$INPUT" | jq -r '.tool_input.file_path // ""')
case "$FILE" in *.swift) ;; *) exit 0 ;; esac
CONFIG="$CLAUDE_PROJECT_DIR/.swift-format"
[ -f "$CONFIG" ] || exit 0
BEFORE=$(shasum < "$FILE")
swift format --in-place --configuration "$CONFIG" "$FILE" 2>/dev/null
AFTER=$(shasum < "$FILE")
LINT=$(swift format lint --configuration "$CONFIG" "$FILE" 2>&1)
REWRITTEN=$([ "$BEFORE" = "$AFTER" ] && echo no || echo yes)
printf '%s\n' "$(date '+%H:%M:%S') $FILE rewritten=$REWRITTEN warnings=$(printf '%s' "$LINT" | grep -c 'warning')" >> "$CLAUDE_PROJECT_DIR/.claude/format.log"
if [ -n "$LINT" ]; then
  echo "swift format left these warnings in $FILE. Fix them in the code:" >&2
  echo "$LINT" >&2
  exit 2
fi
exit 0