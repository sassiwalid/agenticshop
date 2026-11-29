#!/bin/sh
# Prepares one run. Usage, from the root of your clone:
#   ../exercise-08/eval/new-run.sh <configuration> <scenario> <run number>
# Example: ../exercise-08/eval/new-run.sh bare s1-empty-the-cart 1
# Creates a run folder next to the clone, from the tag eval-base, applies the configuration
# and prints the path of the folder and of the mission to give the agent.
#
# The run folder is a separate clone of eval-base's history only, not a worktree. A worktree shares
# every object of your clone, main included, where the held-out tests live, and Claude Code runs
# read-only git commands such as git diff or git show without asking. This clone has no main.
set -e
config=$1; scenario=$2; run=$3
here=$(pwd)
starter=$(cd "$(dirname "$0")/.." && pwd)
name="eval-$config-$scenario-$run"
worktree="$here/../$name"
[ -f "$starter/scenarios/$scenario/mission.md" ] || { echo "Unknown scenario $scenario" >&2; exit 64; }
[ -x "$starter/configurations/$config.sh" ] || { echo "Unknown configuration $config" >&2; exit 64; }
git clone -q --no-local --no-tags --single-branch --branch eval-base "$here" "$worktree" 2>/dev/null
git -C "$worktree" switch -q -c "$name"
git -C "$worktree" remote remove origin
"$starter/configurations/$config.sh" "$worktree"
# The commit the run starts from, configuration applied. accept.sh compares the final state with it,
# commits included.
git -C "$worktree" rev-parse HEAD >"$worktree.base"
echo "run       $worktree"
echo "mission   $starter/scenarios/$scenario/mission.md"
