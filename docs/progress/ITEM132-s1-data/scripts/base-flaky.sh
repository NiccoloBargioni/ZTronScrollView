#!/bin/bash
# ITEM132: ContentGatePulseTests + PickerDeclineTests alone, 3 runs at the base 849c4dc (wt-b), 27.0 clone u27.
S=/private/tmp/claude-501/s/856592541423/scratchpad
for i in 1 2 3; do
  "$S/scripts/unitlane.sh" "$S/wt-b" "base$i-27" "$(grep '^u27 ' $S/devices.txt | cut -d' ' -f2)" "$S/dd-unitb" \
    -only-testing:ZTronScrollViewTests/ContentGatePulseTests -only-testing:ZTronScrollViewTests/PickerDeclineTests
  echo "base$i $(grep -E 'Test run with' $S/logs/unit-base$i-27.log | tail -1)" >> $S/logs/base-flaky.progress
done
