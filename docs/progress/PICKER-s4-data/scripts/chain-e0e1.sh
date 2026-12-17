#!/bin/bash
# E0 / E1 of PICKER-default-on.md section 5: today's modifier (--picker) on 18.5 / 26.5 / 27.0, then the same with the
# anchor-free route forced (-ZTronClaimRoute sheetCheck). Sequential UI lanes under the lock; no code edits.
S=/private/tmp/claude-501/s/817649778206/scratchpad/p4
WT=$S/wt-e0; DD=$S/dd-picker
id() { grep "^$1 " "$S/devices-ui.txt" | cut -d' ' -f2; }
SUITES=(-only-testing:ZTronScrollViewDemoUITests/UIKitControlsUITests -only-testing:ZTronScrollViewDemoUITests/MixedTopologyUITests)
for os in 185 265 27; do
  "$S/uilane.sh" "$WT" "e0-$os" "$(id $os)" "$DD" --picker "${SUITES[@]}"
  echo "e0-$os done $(date '+%T')" >> "$S/logs/chain-e0e1.progress"
done
export TEST_RUNNER_ZS_EXTRA_ARGS="-ZTronClaimRoute sheetCheck"
for os in 185 265 27; do
  "$S/uilane.sh" "$WT" "e1-$os" "$(id $os)" "$DD" --picker "${SUITES[@]}"
  echo "e1-$os done $(date '+%T')" >> "$S/logs/chain-e0e1.progress"
done
echo ALLDONE >> "$S/logs/chain-e0e1.progress"
