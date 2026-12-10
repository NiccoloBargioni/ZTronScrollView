#!/bin/bash
S=/private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-uikitpan-u3-u5-dcb75f/34c1f1b4-8fac-4854-ba61-c95c1266c2b5/scratchpad
M=/Users/admin/Documents/ZTronScrollView/.claude/worktrees/uikitpan-u3-u5-dcb75f
T=ZTronScrollViewDemoUITests/UIKitPanUITests
for l in "27 FA1AC2F8-3DEB-446A-B254-37FEA19467B5" "265 4B43FD9D-B62E-4ACE-97E0-B9B3E4C0E3C2" "185 3C0C5B20-9428-48CF-B4BC-2C43A80110ED" "175 594890C8-E1BE-4113-8856-6C37372144D7"; do set -- $l
  $S/uilane.sh $M pg-$1 $2 -derivedDataPath $S/dd-main-$1 -only-testing:$T/testSliderDragMovesOnlyTheSlider -only-testing:$T/testWheelPickerAbsorbsTheDrag -only-testing:$T/testWheelPickerWithoutAbsorbMeasure -only-testing:$T/testFillerDragScrollsTheZTronView -only-testing:$T/testPageDragScrollsThePage
  L=$(grep -a "full log:" $S/ui-pg-$1.log | sed 's/.*full log: *//')
  { echo "== $1"; grep -a -E "Test Case .*(passed|failed)|UKPAN .*(controls info|wheel-no-absorb)|error:|Executed" "$L" | grep -v "^ *[0-9]* |" | sort -u; } > $S/pg-$1.txt
done
