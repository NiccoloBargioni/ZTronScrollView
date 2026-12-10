#!/bin/bash
# d100-seams UI chain: waits for the hosted lanes, then the item 75 proof (5 iterations under load) and the regression suites.
source "/Users/admin/Library/Application Support/Claude/side-session-notes/local_f8af3d20-fa63-46a8-9079-ddf859cc4879/m8b-s8-resume/d100/seams-bin/lib.sh"
SB="$N/seams-bin"; O="$G/out"
export DDUNIT="$G/dd" DDUI="$G/dd"
until grep -q DONE "$O/h4-27.status" 2>/dev/null && grep -q DONE "$O/h4-175.status" 2>/dev/null; do sleep 30; done
T="ZTronScrollViewDemoUITests/HeaderUITests/testHeaderButtonCatchDuringBounceDoesNotFire"
LOAD=24 XARGS="-test-iterations 5" bash "$SB/uilane3.sh" u75-27 iOS-27-0 iPhone-18-Pro 0 "$O" "$T"
LOAD=24 XARGS="-test-iterations 5" bash "$SB/uilane3.sh" u75-175 iOS-17-5 iPhone-15-Pro 0 "$O" "$T"
R="ZTronScrollViewDemoUITests/HeaderUITests ZTronScrollViewDemoUITests/RefreshUITests ZTronScrollViewDemoUITests/ShortCollapseUITests ZTronScrollViewDemoUITests/InteractionGateUITests"
bash "$SB/uilane3.sh" r-27 iOS-27-0 iPhone-18-Pro 0 "$O" $R
bash "$SB/uilane3.sh" r-175 iOS-17-5 iPhone-15-Pro 0 "$O" $R
bash "$SB/uilane3.sh" r-27f iOS-27-0 iPhone-18-Pro 1 "$O" $R
echo CHAIN-DONE > "$O/chain-ui.status"
