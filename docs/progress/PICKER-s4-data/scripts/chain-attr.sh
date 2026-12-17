#!/bin/bash
# Attribution of the two 18.5 reds of chain-s2 (modifier on, sheet proxy gate off): HEAD ae2733f (wt-s2) against base e29c02a (wt-base),
# same clone, same flags. Waits for the sweep repeats to finish first, then one lane at a time under the machine-wide lock (uilane.sh).
S=/private/tmp/claude-501/s/817649778206/scratchpad/p4
P=$S/logs/chain-attr.progress; : > "$P"
until grep -q '^exit=' "$S/logs/ui-sweepD-27.log" 2>/dev/null; do sleep 30; done
echo "sweep done, start $(date '+%T')" >> "$P"
unset TEST_RUNNER_ZS_EXTRA_ARGS
U=$(grep "^185 " "$S/devices-ui.txt" | cut -d' ' -f2)
T=ZTronScrollViewDemoUITests; SH=$T/SheetUITests
Y=(-only-testing:$SH/testY1_mediumUpwardDragExpandsThenTheContentScrolls -only-testing:$SH/testY2_atLargeTheContentScrollsAndATopDragNeverMovesTheSheet
   -only-testing:$SH/testY3_theRecipeAtLargeStillCollapsesTheSheet -only-testing:$SH/testY3c_aSheetThatCannotMoveLeavesThePullToTheRecipe
   -only-testing:$SH/testY4_equivalentToNativeC1AndC2)
F=(-only-testing:$T/UIKitControlsUITests/testWheelsPagerFillerSwipePages)
"$S/uilane.sh" "$S/wt-s2" attrHpF-185 "$U" "$S/dd-s2p" --picker "${F[@]}" -test-iterations 6; echo "attrHpF done $(date '+%T')" >> "$P"
"$S/uilane.sh" "$S/wt-s2" attrHpY-185 "$U" "$S/dd-s2p" --picker "${Y[@]}" -test-iterations 2; echo "attrHpY done $(date '+%T')" >> "$P"
"$S/uilane.sh" "$S/wt-s2" attrHdY-185 "$U" "$S/dd-s2" "${Y[@]}"; echo "attrHdY done $(date '+%T')" >> "$P"
"$S/uilane.sh" "$S/wt-base" attrBpY-185 "$U" "$S/dd-basep" --picker "${Y[@]}" -test-iterations 2; echo "attrBpY done $(date '+%T')" >> "$P"
"$S/uilane.sh" "$S/wt-base" attrBpF-185 "$U" "$S/dd-basep" --picker "${F[@]}" -test-iterations 6; echo "attrBpF done $(date '+%T')" >> "$P"
echo ALLDONE >> "$P"
