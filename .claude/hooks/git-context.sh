
#!/bin/bash

set -u

PROJECT_DIR="${CLAUDE_PROJECT_DIR:-$PWD}"

cd "$PROJECT_DIR" || exit 0

UPSTREAM=$(git rev-parse --abbrev-ref --symbolic-full-name '@{upstream}' 2>/dev/null || true)

if [ -z "$UPSTREAM" ]; then
    CONTEXT="Git remote tracking: No upstream configured for the current branch."
else
    CONTEXT="Git remote tracking: Current branch tracks $UPSTREAM."
fi

jq -n --arg context "$CONTEXT" '{
  hookSpecificOutput: {
    hookEventName: "SessionStart",
    additionalContext: $context
  }
}'
