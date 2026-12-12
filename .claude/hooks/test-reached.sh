#!/bin/bash
# Stop: run the tests of the targets the Swift files changed in this session can reach, once, before Claude stops.
set -u
INPUT=$(cat)
SESSION=$(printf '%s' "$INPUT" | jq -r '.session_id')
ACTIVE=$(printf '%s' "$INPUT" | jq -r '.stop_hook_active // false')
LIST="$CLAUDE_PROJECT_DIR/.claude/changed/$SESSION"
LOG="$CLAUDE_PROJECT_DIR/.claude/tests.log"
[ -s "$LIST" ] || exit 0
cd "$CLAUDE_PROJECT_DIR" || exit 0
PACKAGE=$(swift package dump-package 2>/dev/null) || exit 0

# From each file to the target whose folder contains it.
FILES=$(sort -u "$LIST" | sed "s|^$CLAUDE_PROJECT_DIR/||")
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

if [ -z "$TESTS" ]; then
  printf '%s\n' "$(date '+%H:%M:%S') changed: $CHANGED outside: $OUTSIDE no tests" >> "$LOG"
  rm -f "$LIST"
  exit 0
fi

START=$(date +%s)
OUTPUT=$(swift test --filter "$TESTS" 2>&1)
STATUS=$?
printf '%s\n' "$(date '+%H:%M:%S') changed: $CHANGED outside: $OUTSIDE tests: $TESTS exit=$STATUS $(( $(date +%s) - START ))s stop_hook_active=$ACTIVE" >> "$LOG"

if [ $STATUS -eq 0 ]; then
  rm -f "$LIST"
  exit 0
fi
if [ "$ACTIVE" = "true" ]; then
  # Claude already had one chance after a failure. Let it stop rather than loop.
  exit 0
fi
echo "The tests your changes reach fail (swift test --filter '$TESTS'). Fix them before you finish:" >&2
printf '%s\n' "$OUTPUT" | grep -E 'error:|✘|failed' | tail -20 >&2
exit 2