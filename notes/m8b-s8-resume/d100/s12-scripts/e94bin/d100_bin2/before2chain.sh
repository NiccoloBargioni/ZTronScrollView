#!/bin/bash
# d100-ui2: the fix's layout guard at 9035d46 (wt-diag: HeaderSlotInputBeforeTests.theSlotsHoldPointersOnly), after rerunchain.
source "/private/tmp/claude-501/s/040398301381/scratchpad/s12/e94bin/d100_bin2/lib.sh"
B="/private/tmp/claude-501/s/040398301381/scratchpad/s12/e94bin/d100_bin2"; O="$N/unit2"
until [ -f "$O/rerunchain.done" ]; do sleep 20; done
DDUNIT="$G/dd-diagunit" bash "$B/unit3.sh" before2-27 iOS-27-0 iPhone-18-Pro "$O" "$G/wt-diag" ZTronScrollViewTests/HeaderSlotInputBeforeTests < /dev/null
prog "hosted before2-27 (wt-diag 9035d46+diag, the layout guard before the fix): $(grep -a 'Test run with' "$O/before2-27.log" | tail -1); $(grep -a 'D100 slots before' "$O/before2-27.full.log" | head -1)"
echo DONE > "$O/before2chain.done"
