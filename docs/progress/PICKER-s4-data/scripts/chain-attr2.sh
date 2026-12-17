#!/bin/bash
# Bound the 18.5 filler-swipe red of s2p-185 (1 in 8 runs at ae2733f): the whole UIKitControlsUITests suite x3 at HEAD with the modifier
# on (the failing run's context), then the row alone x20 at HEAD and x20 at base e29c02a, same clone, same flags. One lane at a time (uilane.sh).
S=/private/tmp/claude-501/s/817649778206/scratchpad/p4
P=$S/logs/chain-attr2.progress; : > "$P"
unset TEST_RUNNER_ZS_EXTRA_ARGS
U=$(grep "^185 " "$S/devices-ui.txt" | cut -d' ' -f2)
T=ZTronScrollViewDemoUITests
F=(-only-testing:$T/UIKitControlsUITests/testWheelsPagerFillerSwipePages)
"$S/uilane.sh" "$S/wt-s2" attrHpC-185 "$U" "$S/dd-s2p" --picker -only-testing:$T/UIKitControlsUITests -test-iterations 3; echo "attrHpC done $(date '+%T')" >> "$P"
"$S/uilane.sh" "$S/wt-s2" attrHpF20-185 "$U" "$S/dd-s2p" --picker "${F[@]}" -test-iterations 20; echo "attrHpF20 done $(date '+%T')" >> "$P"
"$S/uilane.sh" "$S/wt-base" attrBpF20-185 "$U" "$S/dd-basep" --picker "${F[@]}" -test-iterations 20; echo "attrBpF20 done $(date '+%T')" >> "$P"
echo ALLDONE >> "$P"
