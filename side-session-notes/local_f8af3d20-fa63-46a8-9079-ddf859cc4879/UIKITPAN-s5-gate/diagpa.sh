#!/bin/bash
S=/private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-uikitpan-u3-u5-dcb75f/34c1f1b4-8fac-4854-ba61-c95c1266c2b5/scratchpad
for l in "175 594890C8-E1BE-4113-8856-6C37372144D7" "185 3C0C5B20-9428-48CF-B4BC-2C43A80110ED"; do set -- $l
  $S/uilane.sh $S/wt-claim dpa-$1 $2 -derivedDataPath $S/dd-claim-$1 -only-testing:ZTronScrollViewDemoUITests/ClaimDiagUITests/testPageCells -only-testing:ZTronScrollViewDemoUITests/ClaimDiagUITests/testAncestorCells
  L=$(grep -a "full log:" $S/ui-dpa-$1.log | sed 's/.*full log: *//'); grep -a "^DIAGC\|error:\|Executed" "$L" | grep -v "^ *[0-9]* |" > $S/diagpa-$1.txt
done
