#!/bin/bash
# d76:swiftui: runs a spec file of "label wait args..." lines through shot.sh on one simulator (no lock: lossless
# simctl screenshots of an app we launch). Lines starting with # are skipped. Records the load per shot.
udid="$1"; out="$2"; spec="$3"
T="$(cd "$(dirname "$0")" && pwd)"
mkdir -p "$out"
while read -r label wait rest; do
  [ -z "$label" ] && continue
  case "$label" in \#*) continue ;; esac
  # shellcheck disable=SC2086
  "$T/shot.sh" "$udid" "$out" "$label" "$wait" $rest
done < "$spec"
echo "SHOTS DONE $(date +%T)" >> "$out/shots.txt"
