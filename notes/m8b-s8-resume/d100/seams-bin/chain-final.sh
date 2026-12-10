#!/bin/bash
export DDUNIT=/private/tmp/claude-501/s/811058051006/scratchpad/s11/seams-work/dd DDUI=/private/tmp/claude-501/s/811058051006/scratchpad/s11/seams-work/dd
O=/private/tmp/claude-501/s/811058051006/scratchpad/s11/seams-work/out
XARGS="-run-tests-until-failure -test-iterations 5" bash "/Users/admin/Library/Application Support/Claude/side-session-notes/local_f8af3d20-fa63-46a8-9079-ddf859cc4879/m8b-s8-resume/d100/seams-bin/uilane3.sh" u75e-27 iOS-27-0 iPhone-18-Pro 0 "$O" "ZTronScrollViewDemoUITests/HeaderUITests/testHeaderButtonCatchDuringBounceDoesNotFire"
XARGS="-run-tests-until-failure -test-iterations 5" bash "/Users/admin/Library/Application Support/Claude/side-session-notes/local_f8af3d20-fa63-46a8-9079-ddf859cc4879/m8b-s8-resume/d100/seams-bin/uilane3.sh" u75e-175 iOS-17-5 iPhone-15-Pro 0 "$O" "ZTronScrollViewDemoUITests/HeaderUITests/testHeaderButtonCatchDuringBounceDoesNotFire"
bash "/Users/admin/Library/Application Support/Claude/side-session-notes/local_f8af3d20-fa63-46a8-9079-ddf859cc4879/m8b-s8-resume/d100/seams-bin/uilane3.sh" hdr-27 iOS-27-0 iPhone-18-Pro 0 "$O" ZTronScrollViewDemoUITests/HeaderUITests ZTronScrollViewDemoUITests/ShortCollapseUITests
echo DONE > "$O/chain-final.status"
