#!/bin/bash
B="/Users/admin/Library/Application Support/Claude/side-session-notes/local_f8af3d20-fa63-46a8-9079-ddf859cc4879/m8b-s8-resume/d100/bin"
O="/Users/admin/Library/Application Support/Claude/side-session-notes/local_f8af3d20-fa63-46a8-9079-ddf859cc4879/m8b-s8-resume/d100/ui"
S=ZTronScrollViewDemoUITests/ShortCollapseUITests
"$B/uilane.sh" s-27f iOS-27-0 iPhone-18-Pro 1 "$O" $S
sleep 90
"$B/uilane.sh" s-175 iOS-17-5 iPhone-15-Pro 0 "$O" $S
sleep 90
"$B/uilane.sh" s-186 iOS-18-6 iPhone-16-Pro 0 "$O" $S
sleep 90
"$B/uilane.sh" s-265 iOS-26-5 iPhone-17-Pro 0 "$O" $S
echo CHAIN1DONE > "$O/chain1.done"
