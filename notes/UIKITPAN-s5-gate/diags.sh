#!/bin/bash
S=/private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-uikitpan-u3-u5-dcb75f/34c1f1b4-8fac-4854-ba61-c95c1266c2b5/scratchpad
$S/uilane.sh $S/wt-claim ds-175 594890C8-E1BE-4113-8856-6C37372144D7 -derivedDataPath $S/dd-claim-175 -only-testing:ZTronScrollViewDemoUITests/ClaimDiagUITests/testFlickStateCells
L=$(grep -a "full log:" $S/ui-ds-175.log | sed 's/.*full log: *//'); grep -a "^DIAGC\|error:\|Executed" "$L" | grep -v "^ *[0-9]* |"
