#!/bin/bash
# d100-ui2 hosted chain: before-27 (wt-diag = 9035d46 + diag: the behavioural test before the fix), fix2-27 (wt-fix:
# HeaderSlotInputTests + HeaderPullBehaviorTests), fix-175 (wt-fix: the 27 header / refresh suites on 17.5).
source "/private/tmp/claude-501/s/040398301381/scratchpad/s12/e94bin/d100_bin2/lib.sh"
B="/private/tmp/claude-501/s/040398301381/scratchpad/s12/e94bin/d100_bin2"; O="$N/unit2"
until grep -q "^RELEASED" "$O/fix-27.status" 2>/dev/null; do sleep 20; done
DDUNIT="$G/dd-diagunit" bash "$B/unit3.sh" before-27 iOS-27-0 iPhone-18-Pro "$O" "$G/wt-diag" ZTronScrollViewTests/HeaderSlotInputBeforeTests ZTronScrollViewTests/HeaderPullBehaviorTests < /dev/null
prog "hosted before-27 (wt-diag 9035d46+diag): $(tail -3 "$O/before-27.log" | grep -a "Test run\|passed\|failed" | head -1)"
DDUNIT="$G/dd-fix" bash "$B/unit3.sh" fix2-27 iOS-27-0 iPhone-18-Pro "$O" "$G/wt-fix" ZTronScrollViewTests/HeaderSlotInputTests ZTronScrollViewTests/HeaderPullBehaviorTests < /dev/null
prog "hosted fix2-27 (wt-fix): $(tail -3 "$O/fix2-27.log" | grep -a "Test run\|passed\|failed" | head -1)"
DDUNIT="$G/dd-fix" bash "$B/unit3.sh" fix-175 iOS-17-5 iPhone-15-Pro "$O" "$G/wt-fix" $(cat "$G/fix-suites.txt") < /dev/null
prog "hosted fix-175 (wt-fix): $(tail -3 "$O/fix-175.log" | grep -a "Test run\|passed\|failed" | head -1)"
echo DONE > "$O/unitchain.done"
