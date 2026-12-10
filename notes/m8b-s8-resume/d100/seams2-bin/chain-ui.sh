#!/bin/bash
B="/Users/admin/Library/Application Support/Claude/side-session-notes/local_f8af3d20-fa63-46a8-9079-ddf859cc4879/m8b-s8-resume/d100/seams2-bin"; O=/private/tmp/claude-501/s/811058051006/scratchpad/s11/s2work/out
T=ZTronScrollViewDemoUITests
ROW="$T/HeaderUITests/testHeaderButtonCatchDuringBounceDoesNotFire"
GATE1="$T/InteractionGateUITests/testCatchDuringDecelerationDoesNotFireButton"
GATE2="$T/InteractionGateUITests/testNativeCatchDuringDecelerationDoesNotFireButton"
LOAD=24 XARGS="-run-tests-until-failure -test-iterations 5" bash "$B/uilane3.sh" u75-27 iOS-27-0 iPhone-18-Pro 0 "$O" "$ROW" "$GATE1" "$GATE2"
LOAD=24 XARGS="-run-tests-until-failure -test-iterations 5" bash "$B/uilane3.sh" u75-175 iOS-17-5 iPhone-15-Pro 0 "$O" "$ROW" "$GATE1" "$GATE2"
S="$T/HeaderUITests $T/RefreshUITests $T/ShortCollapseUITests $T/InteractionGateUITests"
bash "$B/uilane3.sh" r-27 iOS-27-0 iPhone-18-Pro 0 "$O" $S
bash "$B/uilane3.sh" r-175 iOS-17-5 iPhone-15-Pro 0 "$O" $S
bash "$B/uilane3.sh" r-27f iOS-27-0 iPhone-18-Pro 1 "$O" $S
echo DONE > "$O/chain-ui.status"
