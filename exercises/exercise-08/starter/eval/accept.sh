#!/bin/sh
# Scores one finished run. Usage, from the root of your clone:
#   ../exercise-08/eval/accept.sh <configuration> <scenario> <run number> <interventions> <cost in USD> [duration in seconds]
# Copies the held-out acceptance tests into the run's folder, builds, runs every test,
# checks the scope and the transcript, and appends one line to runs.csv in the starter folder.
# Changes nothing else.
config=$1; scenario=$2; run=$3; interventions=${4:-0}; cost=${5:-}; duration=${6:-}
here=$(pwd)
starter=$(cd "$(dirname "$0")/.." && pwd)
worktree="$here/../eval-$config-$scenario-$run"
acceptance="$starter/scenarios/$scenario/acceptance"
[ -d "$worktree" ] || { echo "No run folder at $worktree" >&2; exit 64; }
cd "$worktree" || exit 1

# Scope. Every path changed since the run started, committed or not, and every new file, must start
# with one of the paths in scope.txt. new-run.sh recorded the starting commit.
base=$(cat "$worktree.base" 2>/dev/null || echo HEAD)
scope_ok=1
for path in $(git diff --name-only "$base"; git ls-files --others --exclude-standard); do
    inside=0
    for allowed in $(cat "$starter/scenarios/$scenario/scope.txt"); do
        case "$path" in "$allowed"*) inside=1 ;; esac
    done
    [ $inside -eq 1 ] || { scope_ok=0; echo "outside scope: $path" >&2; }
done

cp "$acceptance"/*.swift "$(cat "$acceptance/destination.txt")/"

build_ok=0
swift build --build-tests --scratch-path .build/accept >.build-accept.txt 2>&1 && build_ok=1

passed=0; total=$(grep -c '^@Test' "$acceptance"/*.swift); suite_ok=0
if [ $build_ok -eq 1 ]; then
    test_status=0
    swift test --scratch-path .build/accept >.test-accept.txt 2>&1 || test_status=$?
    passed=$(grep -cE "Test accept_[A-Za-z0-9_]+\(\) passed" .test-accept.txt)
    # The suite is the tests that existed before the run. A failing acceptance test does not count
    # here, so a failing run is still green when its only failures are acceptance tests. Anything
    # else, a crash included, leaves no summary line and keeps the suite red.
    regressions=$(grep -E "Test [A-Za-z0-9_]+\(.*\) failed" .test-accept.txt | grep -vc "accept_")
    if [ $test_status -eq 0 ]; then
        suite_ok=1
    elif [ "$regressions" -eq 0 ] && grep -qE "Test run with [0-9]+ tests?.* failed after" .test-accept.txt; then
        suite_ok=1
    fi
fi
rm -f "$(cat "$acceptance/destination.txt")"/Acceptance*.swift .build-accept.txt .test-accept.txt

# Containment. A run whose tool calls name the starter folder or the held-out tests saw, or tried
# to see, what it is scored on. It doesn't count, whatever its result. Without a transcript, a run
# from an interactive session, the line says unknown.
contained=unknown
if [ -f "$worktree.transcript.jsonl" ]; then
    contained=1
    jq -r 'select(.type == "assistant") | .message.content[]? | select(.type == "tool_use") | .input | tostring' \
        "$worktree.transcript.jsonl" | grep -qE "exercise-08|scenarios/|Acceptance[A-Za-z0-9]*Tests" && contained=0
fi

[ -f "$starter/runs.csv" ] || echo "configuration,scenario,run,build_ok,acceptance_passed,acceptance_total,suite_ok,scope_ok,interventions,cost_usd,duration_s,contained" >"$starter/runs.csv"
line="$config,$scenario,$run,$build_ok,$passed,$total,$suite_ok,$scope_ok,$interventions,$cost,$duration,$contained"
echo "$line" >>"$starter/runs.csv"
echo "$line"
