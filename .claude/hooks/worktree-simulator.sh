#!/bin/bash
# SessionStart: each worktree gets its own simulator, named after the worktree.

set -u

ROOT=$(git -C "${CLAUDE_PROJECT_DIR:-$PWD}" rev-parse --show-toplevel 2>/dev/null) || exit 0
case "$ROOT" in
  */.claude/worktrees/*) NAME="agent-$(basename "$ROOT")" ;;
  *) exit 0 ;;
esac

UDID=$(xcrun simctl list devices -j | jq -r --arg n "$NAME" \
  '[.devices[][] | select(.name == $n and .isAvailable)][0].udid // empty')
if [ -z "$UDID" ]; then
  UDID=$(xcrun simctl create "$NAME" "iPhone 18 Pro") || exit 0
fi
xcrun simctl boot "$UDID" 2>/dev/null

CONTEXT="This worktree has its own simulator: $NAME ($UDID).
Build, install and test with -destination 'id=$UDID'. Never choose a simulator by name.
Run xcodebuild and xcrun simctl as standalone commands from the worktree root: no cd, no &&, no pipe. Pass -project App/AgenticShopApp.xcodeproj. Only standalone commands run outside the sandbox."

jq -n --arg context "$CONTEXT" '{
  hookSpecificOutput: {
    hookEventName: "SessionStart",
    additionalContext: $context
  }
}'