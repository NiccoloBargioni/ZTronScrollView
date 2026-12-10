#!/bin/bash
B="/Users/admin/Library/Application Support/Claude/side-session-notes/local_f8af3d20-fa63-46a8-9079-ddf859cc4879/m8b-s8-resume/d100/fu-bin"; O=/private/tmp/claude-501/s/811058051006/scratchpad/s11/fu-work/out
T=ZTronScrollViewDemoUITests
until grep -q "^DONE" "$O/full-175.status" 2>/dev/null; do sleep 30; done
S="$T/ProofUITests $T/HeaderUITests $T/ShortCollapseUITests $T/SeamLabUITests/testAppear"
bash "$B/uilane3.sh" ui-27 iOS-27-0 iPhone-18-Pro 0 "$O" $S
bash "$B/uilane3.sh" ui-175 iOS-17-5 iPhone-15-Pro 0 "$O" $S
echo DONE > "$O/chain-ui.status"
