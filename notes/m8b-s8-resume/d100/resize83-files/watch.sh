#!/bin/bash
# watch.sh <status file> <worktree substring>: kills the lane's xcodebuild once its log shows the finished test run (xcodebuild hangs at exit on this Mac).
st="$1"; wt="$2"
until grep -q "^DONE" "$st" 2>/dev/null; do
  rf=$(pgrep -f "$wt/scripts/run-filtered.sh" | head -1)
  if [ -n "$rf" ]; then
    xb=$(pgrep -P "$rf" | head -1)
    if [ -n "$xb" ]; then
      lg=$(lsof -p "$xb" 2>/dev/null | grep ztronscroll-log | awk '{print $NF}' | head -1)
      if [ -n "$lg" ] && grep -aq "Test run with [0-9]* tests\? in [0-9]* suites\? \(passed\|failed\)" "$lg"; then
        cp "$lg" "${st%.status}.full.log"; sleep 5; kill "$xb"; sleep 20
      fi
    fi
  fi
  sleep 10
done
