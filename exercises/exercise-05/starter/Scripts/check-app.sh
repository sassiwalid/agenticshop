#!/bin/sh
# The iOS app's part of the gate. Scripts/check.sh calls it when the app is in this branch.
# A simulator run costs about a minute, so it runs only when something under App/ changed since
# MISSION_BASE (the start of the mission, HEAD by default; see check.sh), or when CHECK_APP=1. SIMULATOR names a simulator that exists on this Mac, as listed by
# `xcrun simctl list devices available`. Each UI test gets at most a minute, so a stuck
# simulator fails the gate instead of hanging it.
cd "$(dirname "$0")/.." || exit 1
[ -f App/project.yml ] || exit 0
base=${MISSION_BASE:-HEAD}
app_changed="$(git diff --name-only "$base" -- App)$(git ls-files --others --exclude-standard -- App)"
if [ "${CHECK_APP:-0}" != 1 ] && [ -z "$app_changed" ]; then
    echo "SKIP  app, nothing under App/ changed"
    exit 0
fi
simulator=${SIMULATOR:-iPhone 18 Pro}
logs=.build/check/logs
mkdir -p "$logs"
if ! Scripts/setup.sh >"$logs/setup.txt" 2>&1; then
    echo "FAIL  app, Scripts/setup.sh could not generate the project"
    cat "$logs/setup.txt"
    exit 1
fi
if xcodebuild test -project App/AgenticShopApp.xcodeproj -scheme AgenticShopApp \
    -destination "platform=iOS Simulator,name=$simulator" \
    -derivedDataPath .build/AppDerivedData \
    -test-timeouts-enabled YES -default-test-execution-time-allowance 60 >"$logs/app.txt" 2>&1; then
    echo "PASS  app builds and its UI tests pass on $simulator"
else
    echo "FAIL  app builds and its UI tests pass on $simulator"
    # Without -quiet, xcodebuild prints each failing assertion with its file and line. The log is
    # long; only the lines that say where and why reach the agent.
    perl -pe 's/\e\[[0-9;]*m//g' "$logs/app.txt" | sed "s|$PWD/||g" \
        | grep -E "^[^ ].*:[0-9]+(:[0-9]+)?: error: |^xcodebuild: error|encountered an error" \
        | sort -u | head -20
    exit 1
fi
