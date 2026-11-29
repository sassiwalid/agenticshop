#!/bin/sh
# Prepares a checkout to build the iOS app: generates App/AgenticShopApp.xcodeproj from
# App/project.yml. Run it once per clone or worktree, and again after project.yml changes.
# It does nothing when the project is already up to date, so a hook can call it every time.
cd "$(dirname "$0")/.." || exit 1
if ! command -v xcodegen >/dev/null 2>&1; then
    echo "XcodeGen is missing. Install it with: brew install xcodegen" >&2
    exit 1
fi
xcodegen generate --spec App/project.yml --use-cache --quiet
