#!/bin/bash
# d100-ui2 hosted chain at the fix 6f18e00 (wt-fix): the D100 suites with a red in fix-27 alone on 27.0, the two changed
# suites in a fresh 2-suite process on 17.5, the 27 header / refresh suites on 17.5, then on 27.0. Each step waits (at most
# 20 min) for a 1-min load < 30 first.
source "/private/tmp/claude-501/s/040398301381/scratchpad/s12/e94bin/d100_bin2/lib.sh"
B="/private/tmp/claude-501/s/040398301381/scratchpad/s12/e94bin/d100_bin2"; O="$N/unit2"
lowload() { local t=$((SECONDS + 1200)); until [ "$(sysctl -n vm.loadavg | awk '{print int($2)}')" -lt 30 ] || [ $SECONDS -ge $t ]; do sleep 30; done; }
step() { local label="$1" rt="$2" dt="$3"; shift 3
  [ -f "$G/stop.hchain" ] && { prog "hchain stopped before $label"; exit 0; }
  lowload
  DDUNIT="$G/dd-fix" bash "$B/unit3.sh" "$label" "$rt" "$dt" "$O" "$G/wt-fix" "$@" < /dev/null
  prog "hosted $label (wt-fix $(git -C "$G/wt-fix" rev-parse --short HEAD)): $(grep -a 'Test run with' "$O/$label.log" | tail -1) [$(grep -a '^LOCKED' "$O/$label.status")]"
}
step rr1-27 iOS-27-0 iPhone-18-Pro ZTronScrollViewTests/HeaderFittingScrollHostedTests
step rr2-27 iOS-27-0 iPhone-18-Pro ZTronScrollViewTests/HeaderFittingContentTests
step fixs-175 iOS-17-5 iPhone-15-Pro ZTronScrollViewTests/HeaderSlotInputTests ZTronScrollViewTests/HeaderPullBehaviorTests
step fix-175 iOS-17-5 iPhone-15-Pro $(cat "$G/fix-suites.txt")
step fix-27b iOS-27-0 iPhone-18-Pro $(cat "$G/fix-suites.txt")
echo DONE > "$O/hchain.done"
