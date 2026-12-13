#!/bin/bash
# Runs a command once it holds one of BUILD_SLOTS slots shared by every folder on the Mac (4 by default).
# Usage: Scripts/build-slot.sh <command> [<argument> ...]
SLOTS=${BUILD_SLOTS:-4}
DIR=/tmp/agenticshop-build-slots
mkdir -p "$DIR"
while true; do
  for i in $(seq 1 "$SLOTS"); do
    lockf -s -t 0 "$DIR/slot-$i" "$@"
    STATUS=$?
    [ "$STATUS" -ne 75 ] && exit "$STATUS"
  done
  sleep 1
done