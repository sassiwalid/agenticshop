#!/bin/sh
# PostToolUse hook, for Edit and Write in Claude Code.
# After an edit to a Swift file, build the package and its tests. If the build fails,
# exit with 2. Claude Code then shows the errors to the agent before its next step.
# It sees the edit tools only. A file changed by a shell command, sed -i for instance, is not
# built here; the gate in before-stop.sh still catches it before the agent stops.
input=$(cat)
# printf, not echo: the sh of macOS turns the \n inside the JSON into real newlines, and jq refuses them.
file=$(printf '%s' "$input" | jq -r '.tool_input.file_path // empty')
# Codex reports an edit as apply_patch, with the patch in tool_input.command and no file_path.
# Its documentation says so; this branch was not run with Codex.
if [ -z "$file" ] && printf '%s' "$input" | jq -r '.tool_input.command // empty' | grep -q '\.swift'; then
    file=patch.swift
fi
case "$file" in
    *.swift) ;;
    *) exit 0 ;;
esac
cd "${CLAUDE_PROJECT_DIR:-.}" || exit 0
mkdir -p .build
if swift build --build-tests --scratch-path .build/hook >.build/hook-build.txt 2>&1; then
    exit 0
fi
echo "The build fails after this edit." >&2
perl -pe 's/\e\[[0-9;]*m//g' .build/hook-build.txt | sed "s|$PWD/||g" \
    | grep -E "^[^ ].*:[0-9]+:[0-9]+: error: " | sort -u | head -15 >&2
exit 2
