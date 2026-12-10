
#!/bin/bash

set -u

INPUT=$(cat)
PROMPT=$(printf '%s' "$INPUT" | jq -r '.prompt // ""')
PROMPT=$(printf '%s' "$PROMPT" | tr '[:upper:]' '[:lower:]')

if [[ "$PROMPT" == *cart* ]]; then
    CONTEXT="The current request concerns ShoppingCart. Check the module instructions and existing tests before making changes."

    jq -n --arg context "$CONTEXT" '{
      hookSpecificOutput: {
        hookEventName: "UserPromptSubmit",
        additionalContext: $context
      }
    }'
fi

exit 0

