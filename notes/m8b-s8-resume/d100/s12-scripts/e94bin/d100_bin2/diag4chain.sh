#!/bin/bash
# d100-ui2 diagnosis: fix2-27 (c9ae40a, a fresh 2-suite process) ran the content body once per pull-behavior twin flip
# (4 of 4 cases) and failed HeaderPullBehaviorTests.aRuntimeChangeIsColdAndDrawnAtOnce preferred; before-27 (9035d46 +
# inert diag) ran none. Two samples of each, alternating, with a _printChanges() content probe.
source "/private/tmp/claude-501/s/040398301381/scratchpad/s12/e94bin/d100_bin2/lib.sh"
B="/private/tmp/claude-501/s/040398301381/scratchpad/s12/e94bin/d100_bin2"; O="$N/unit2"
for k in a b; do
  DDUNIT="$G/dd-fix" bash "$B/unit3.sh" fix3$k-27 iOS-27-0 iPhone-18-Pro "$O" "$G/wt-fix" ZTronScrollViewTests/HeaderSlotInputTests ZTronScrollViewTests/HeaderPullBehaviorTests < /dev/null
  prog "hosted fix3$k-27 (wt-fix + printing probe): $(grep -a 'Test run with' "$O/fix3$k-27.log" | tail -1)"
  DDUNIT="$G/dd-diagunit" bash "$B/unit3.sh" before3$k-27 iOS-27-0 iPhone-18-Pro "$O" "$G/wt-diag" ZTronScrollViewTests/HeaderSlotInputBeforeTests ZTronScrollViewTests/HeaderPullBehaviorTests < /dev/null
  prog "hosted before3$k-27 (wt-diag 9035d46 + inert diag + printing probe): $(grep -a 'Test run with' "$O/before3$k-27.log" | tail -1)"
done
echo DONE > "$O/diag4chain.done"
