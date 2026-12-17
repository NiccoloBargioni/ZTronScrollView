#!/bin/bash
# Final verification, unit part, at the fix round's head (from wt-s2, created by chain-s2.sh): the whole unit scheme on
# 26.5 (twice: the DBG-s9 feedback-loop guard tripped once at 706bcbc), 27.0, 18.5, 17.5; then PickerAbsorbModifierTests x5
# on 27.0 and 17.5 (its run-time switching test saw 2 -> 6 content bodies once under load in the fix round). No UI lock.
S=/private/tmp/claude-501/s/817649778206/scratchpad/p4
P=$S/logs/chain-s2u.progress; : > "$P"
id() { grep "^$1 " "$S/devices.txt" | cut -d' ' -f2; }
until [ -d "$S/wt-s2/Sources" ]; do sleep 10; done
for run in 265a 27 265b 185 175; do
  os=${run%[ab]}
  "$S/unitlane.sh" "$S/wt-s2" "s2u-$run" "$(id $os)" "$S/dd-s2u"; echo "s2u-$run done $(date '+%T')" >> "$P"
done
for os in 27 175; do
  "$S/unitlane.sh" "$S/wt-s2" "s2m-$os" "$(id $os)" "$S/dd-s2u" -only-testing:ZTronScrollViewTests/PickerAbsorbModifierTests -test-iterations 5
  echo "s2m-$os done $(date '+%T')" >> "$P"
done
echo ALLDONE >> "$P"
