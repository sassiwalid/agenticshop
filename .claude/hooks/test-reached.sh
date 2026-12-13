#!/bin/bash
# Stop: run the tests of the targets the uncommitted Swift changes can reach, before Claude stops.
set -u
INPUT=$(cat)
SESSION=$(printf '%s' "$INPUT" | jq -r '.session_id')
ACTIVE=$(printf '%s' "$INPUT" | jq -r '.stop_hook_active // false')
LOG="$CLAUDE_PROJECT_DIR/.claude/tests.log"
cd "$CLAUDE_PROJECT_DIR" || exit 0

# Every Swift file that differs from the last commit, plus the new ones, whatever tool wrote them.
FILES=$( { git diff --name-only HEAD; git ls-files --others --exclude-standard; } | grep '\.swift$' | sort -u)
[ -n "$FILES" ] || exit 0

# Skip if these exact changes already passed in this session.
STATE=$(printf '%s\n' "$FILES" | while read -r f; do printf '%s\n' "$f"; cat "$f" 2>/dev/null; done | shasum | cut -d' ' -f1)
PASSED="$CLAUDE_PROJECT_DIR/.claude/tested/$SESSION"
[ "$(cat "$PASSED" 2>/dev/null)" = "$STATE" ] && exit 0

PACKAGE=$(swift package dump-package 2>/dev/null) || exit 0

# From each file to the target whose folder contains it.
CHANGED=$(printf '%s\n' "$FILES" | while read -r f; do
  printf '%s' "$PACKAGE" | jq -r --arg f "$f" '.targets[] | select(.path as $p | $p != null and ($f | startswith($p + "/"))) | .name'
done | sort -u | tr '\n' ' ')
OUTSIDE=$(printf '%s\n' "$FILES" | while read -r f; do
  printf '%s' "$PACKAGE" | jq -e --arg f "$f" 'any(.targets[]; .path as $p | $p != null and ($f | startswith($p + "/")))' >/dev/null || printf '%s ' "$f"
done)

# From the changed targets to every test target that depends on one of them, directly or not.
TESTS=$(printf '%s' "$PACKAGE" | jq -r --arg changed "$CHANGED" '
  ($changed | split(" ") | map(select(. != ""))) as $c
  | (reduce .targets[] as $t ({}; .[$t.name] = [$t.dependencies[]?.byName[0]? // empty])) as $g
  | def reach($n): [$n] + ([$g[$n][]? | reach(.)] | add // []);
  [.targets[] | select(.type == "test") | select(any(reach(.name)[]; . as $x | $c | index($x))) | .name]
  | unique | join("|")')

mkdir -p "$(dirname "$PASSED")"
if [ -z "$TESTS" ]; then
  printf '%s\n' "$(date '+%H:%M:%S') changed: $CHANGED outside: $OUTSIDE no tests" >> "$LOG"
  printf '%s' "$STATE" > "$PASSED"
  exit 0
fi

START=$(date +%s)
SLOT=""; [ -x "$CLAUDE_PROJECT_DIR/Scripts/build-slot.sh" ] && SLOT="$CLAUDE_PROJECT_DIR/Scripts/build-slot.sh"
OUTPUT=$($SLOT swift test --filter "$TESTS" 2>&1)
STATUS=$?
printf '%s\n' "$(date '+%H:%M:%S') changed: $CHANGED outside: $OUTSIDE tests: $TESTS exit=$STATUS $(( $(date +%s) - START ))s stop_hook_active=$ACTIVE" >> "$LOG"

if [ $STATUS -eq 0 ]; then
  printf '%s' "$STATE" > "$PASSED"
  exit 0
fi
if [ "$ACTIVE" = "true" ]; then
  # Claude already had one chance after a failure. Let it stop rather than loop.
  exit 0
fi
echo "The tests your changes reach fail (swift test --filter '$TESTS'). Fix them before you finish:" >&2
printf '%s\n' "$OUTPUT" | grep -E 'error:|✘|failed' | tail -20 >&2
exit 2
