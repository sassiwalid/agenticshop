#!/bin/bash
# Cold builds of AgenticShop's app at the same time, one per folder given, each with an empty DerivedData.
# Usage: Scripts/concurrent-builds.sh <folder> [<folder> ...]
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
[ $# -gt 0 ] || { echo "usage: $0 <folder> [<folder> ...]" >&2; exit 1; }
OUT="${TMPDIR:-/tmp}/concurrent-builds"
mkdir -p "$OUT"

START=$(date +%s)
i=0
for DIR in "$@"; do
  rm -rf "$OUT/$#-$i"
  (
    cd "$DIR" || exit 1
    /usr/bin/time -p ${BUILD_SLOTS:+"$HERE/build-slot.sh"} xcodebuild build -project App/AgenticShopApp.xcodeproj -scheme AgenticShopApp \
      -destination 'generic/platform=iOS Simulator' -derivedDataPath "$OUT/$#-$i" -quiet \
      > "$OUT/$#-$i.log" 2>&1
    echo "exit=$?" >> "$OUT/$#-$i.log"
  ) &
  i=$((i + 1))
done
wait
END=$(date +%s)

echo "$# build(s) at once, all done after $((END - START)) s"
i=0
for DIR in "$@"; do
  printf '  %-28s %s s  %s\n' "$(basename "$DIR")" \
    "$(awk '/^real/ {print $2}' "$OUT/$#-$i.log")" "$(grep '^exit=' "$OUT/$#-$i.log")"
  i=$((i + 1))
done