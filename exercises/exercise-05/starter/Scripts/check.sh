#!/bin/sh
# Quality gate of AgenticShop. One command, one answer.
# Exits with 0 when every check passes, with 1 otherwise.
# It prints one line per check, and only the lines that explain a failure.
cd "$(dirname "$0")/.." || exit 1
logs=.build/check/logs
mkdir -p "$logs"
failed=0

pass() { echo "PASS  $1"; }
fail() { echo "FAIL  $1"; failed=1; }

# The commit the mission started from. Checks 3 and 5 compare the working tree with it, not with
# HEAD: an agent that commits its work would otherwise leave nothing to compare. Set it when you
# start the agent, as a commit id, which nobody can move:  MISSION_BASE=$(git rev-parse HEAD) claude
# Hooks inherit it from Claude Code; a command the agent runs cannot change it for them.
base=${MISSION_BASE:-HEAD}
if ! git rev-parse --verify -q "$base^{commit}" >/dev/null; then
    echo "FAIL  MISSION_BASE=$base is not a commit"
    exit 1
fi
[ "$base" = HEAD ] && echo "NOTE  comparing with HEAD; set MISSION_BASE to the commit the mission started from"
export MISSION_BASE="$base"

# Removes terminal colors and the project path, so a line reads file:line:column: message.
plain() { perl -pe 's/\e\[[0-9;]*m//g' "$1" | sed "s|$PWD/||g"; }

# 1. Every target builds, tests included, with no warning and no undeclared import.
if swift build --build-tests --scratch-path .build/check --explicit-target-dependency-import-check error \
    -Xswiftc -warnings-as-errors >"$logs/build.txt" 2>&1; then
    pass "build, tests included, warnings as errors"
else
    fail "build, tests included, warnings as errors"
    plain "$logs/build.txt" | grep -E "^[^ ].*:[0-9]+:[0-9]+: error: " | sort -u | head -15
fi

# 2. Every test passes. Skipped when the build failed, since nothing would run.
if [ $failed -eq 0 ]; then
    if swift test --scratch-path .build/check >"$logs/test.txt" 2>&1; then
        pass "tests"
    else
        fail "tests"
        # The failing expectation, then the values Swift Testing printed for each side of it.
        plain "$logs/test.txt" | grep -E "recorded an issue|^↳ {1,3}[^ ]" | grep -vE "Testing Library Version|Target Platform" | head -30
    fi
else
    echo "SKIP  tests, the build failed"
fi

# 3. No test that existed when the mission started has changed. The tests are the specification.
#    New tests are welcome, in a new file or added to an existing one. A line removed or
#    changed in a test file is not: that is a test being edited, which a person decides.
#    One diff from the mission's start to the working tree, commits included, renames off, so a
#    renamed and emptied file still counts as lines removed.
changed=$(git diff --no-renames --numstat "$base" -- 'Packages/*/Tests/*' 'App/UITests/*' | awk -F'\t' '$2 != "0" { print "  changed: " $3 }')
if [ -z "$changed" ]; then
    pass "existing tests unchanged since the mission started"
else
    fail "existing tests unchanged since the mission started"
    echo "$changed"
fi

# 4. Every requirement of every feature specification has a test named after it: disc5_ in a
#    package, test_cui4_ in the app's UI tests, since XCTest runs only methods that start with test.
missing=""
for id in $(grep -hoE '^\| [A-Z]+-[0-9]+ \|' Documentation/Features/*.md | grep -oE '[A-Z]+-[0-9]+' | sort -u); do
    name=$(echo "$id" | tr 'A-Z' 'a-z' | tr -d '-')
    grep -rqE "func (test_)?${name}_" Packages/*/Tests $(ls -d App/UITests 2>/dev/null) || missing="$missing $id"
done
if [ -z "$missing" ]; then
    pass "every requirement has a test"
else
    fail "every requirement has a test, missing$missing"
fi

# 5. The iOS app, once it is in this branch. Scripts/check-app.sh decides whether it needs to run.
if [ -x Scripts/check-app.sh ]; then
    Scripts/check-app.sh || failed=1
fi

exit $failed
