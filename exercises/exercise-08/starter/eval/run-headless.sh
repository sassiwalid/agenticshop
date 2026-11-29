#!/bin/sh
# Runs one prepared run with Claude Code and no person watching. Usage, from the root of your clone:
#   ../exercise-08/eval/run-headless.sh <configuration> <scenario> <run number> <budget in USD>
# The agent works in the run's folder. Its transcript and final result are saved next to the
# folder, and the cost it reports is printed, ready for accept.sh. Interventions are 0 by definition.
#
# What the agent may run is listed command by command. A pattern such as Bash(Scripts/*) would let it
# edit a script and run it, which runs anything. Edits to Scripts/ and .claude/ are refused, so the
# gate and the hooks it runs are the ones you prepared. git diff is allowed without a revision only,
# so it can't print the files of another branch. One gap stays open: swift test runs test code the
# agent wrote, outside any sandbox, and that code could read any file you can. accept.sh therefore
# also checks the transcript for any mention of the held-out tests.
set -e
config=$1; scenario=$2; run=$3; budget=${4:-1}
starter=$(cd "$(dirname "$0")/.." && pwd)
worktree="$(pwd)/../eval-$config-$scenario-$run"
transcript="$worktree.transcript.jsonl"
result="$worktree.result.json"
cd "$worktree"
start=$(date +%s)
claude -p "$(cat "$starter/scenarios/$scenario/mission.md")" \
    --setting-sources project \
    --output-format stream-json --verbose \
    --max-budget-usd "$budget" \
    --permission-mode acceptEdits \
    --allowedTools "Bash(swift build)" "Bash(swift build *)" "Bash(swift test)" "Bash(swift test *)" \
        "Bash(Scripts/check.sh)" "Bash(git status)" "Bash(git status *)" \
        "Bash(git diff)" "Bash(git diff --stat)" "Bash(git diff -- *)" \
    --disallowedTools "Edit(./Scripts/**)" "Write(./Scripts/**)" "Edit(./.claude/**)" "Write(./.claude/**)" \
    >"$transcript" || true
end=$(date +%s)
jq -c 'select(.type == "result")' "$transcript" >"$result"
echo "cost_usd   $(jq -r '.total_cost_usd // empty' "$result")"
echo "duration_s $((end - start))"
echo "result     $result"
