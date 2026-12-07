#!/bin/bash
B="/Users/admin/Library/Application Support/Claude/side-session-notes/local_f8af3d20-fa63-46a8-9079-ddf859cc4879/m8b-s8-resume/d100/bin"
O="/Users/admin/Library/Application Support/Claude/side-session-notes/local_f8af3d20-fa63-46a8-9079-ddf859cc4879/m8b-s8-resume/d100/ui"
SE="/Users/admin/Library/Application Support/Claude/side-session-notes/local_f8af3d20-fa63-46a8-9079-ddf859cc4879/m8b-s8-resume/d100/seam"
until [ -f "$O/chain2.done" ]; do sleep 30; done
sleep 90
U=ZTronScrollViewDemoUITests
"$B/uilane.sh" reg-27 iOS-27-0 iPhone-18-Pro 0 "$O" $U/HeaderUITests $U/RefreshUITests $U/ContentOverlayUITests $U/InteractionGateUITests $U/ShortCollapseUITests/testT19bBeginRefreshingWhileCollapsed
sleep 90
"$B/seamlane.sh" seam-27h iOS-27-0 iPhone-18-Pro "$SE/27h" "$B/seam-hold.txt"
sleep 90
"$B/uilane.sh" reg-175 iOS-17-5 iPhone-15-Pro 0 "$O" $U/HeaderUITests $U/RefreshUITests $U/ContentOverlayUITests $U/InteractionGateUITests $U/ShortCollapseUITests/testT19bBeginRefreshingWhileCollapsed
echo DONE > "$O/chain3.done"
