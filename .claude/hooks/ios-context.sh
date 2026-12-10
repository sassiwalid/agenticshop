#!/bin/bash
# SessionStart: the Xcode, Swift and simulator state, which the repository can't tell.

set -u

XCODE=$(xcodebuild -version 2>/dev/null | head -1)
SWIFT=$(swift --version 2>/dev/null | grep -o 'Swift version [0-9.]*' | head -1)
BOOTED=$(xcrun simctl list devices booted -j 2>/dev/null | jq -r '
  .devices | to_entries[] | .key as $runtime | .value[]
  | "\(.name), \($runtime | sub(".*SimRuntime\\."; "") | sub("-"; " ") | gsub("-"; ".")), \(.udid)"')

CONTEXT="iOS environment when the session started.
Xcode: ${XCODE:-unknown}.
Toolchain: ${SWIFT:-unknown}.
Booted simulators: ${BOOTED:-none}."

jq -n --arg context "$CONTEXT" '{
  hookSpecificOutput: {
    hookEventName: "SessionStart",
    additionalContext: $context
  }
}'