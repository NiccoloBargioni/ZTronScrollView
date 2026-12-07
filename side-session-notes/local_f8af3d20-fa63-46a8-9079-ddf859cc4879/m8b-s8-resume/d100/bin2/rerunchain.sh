#!/bin/bash
# d100-ui2 hosted re-runs alone (fix-27 ran at load 296, suites interleaved): after unitchain, each D100 suite with a red
# in fix-27 alone on 27.0 from wt-fix (HeaderFittingScrollHostedTests: endRefreshingWhileCollapsedMovesNothing
# preferred .followsUIKit, theSeamHoldsThroughTheLiftKinkInEveryAnimation preferred .preserve; HeaderFittingContentTests:
# anAnimatedOptionChangeMovesTheContentOnly preferred).
source "/Users/admin/Library/Application Support/Claude/side-session-notes/local_f8af3d20-fa63-46a8-9079-ddf859cc4879/m8b-s8-resume/d100/bin2/lib.sh"
B="$N/bin2"; O="$N/unit2"
until [ -f "$O/unitchain.done" ]; do sleep 20; done
until [ "$(sysctl -n vm.loadavg | awk '{print int($2)}')" -lt 30 ]; do sleep 60; done
DDUNIT="$G/dd-fix" bash "$B/unit3.sh" rr1-27 iOS-27-0 iPhone-18-Pro "$O" "$G/wt-fix" ZTronScrollViewTests/HeaderFittingScrollHostedTests < /dev/null
prog "hosted rr1-27 (wt-fix, HeaderFittingScrollHostedTests alone): $(grep -a 'Test run with' "$O/rr1-27.log" | tail -1)"
until [ "$(sysctl -n vm.loadavg | awk '{print int($2)}')" -lt 30 ]; do sleep 60; done
DDUNIT="$G/dd-fix" bash "$B/unit3.sh" rr2-27 iOS-27-0 iPhone-18-Pro "$O" "$G/wt-fix" ZTronScrollViewTests/HeaderFittingContentTests < /dev/null
prog "hosted rr2-27 (wt-fix, HeaderFittingContentTests alone): $(grep -a 'Test run with' "$O/rr2-27.log" | tail -1)"
echo DONE > "$O/rerunchain.done"
