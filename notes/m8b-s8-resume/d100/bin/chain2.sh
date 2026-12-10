#!/bin/bash
B="/Users/admin/Library/Application Support/Claude/side-session-notes/local_f8af3d20-fa63-46a8-9079-ddf859cc4879/m8b-s8-resume/d100/bin"
O="/Users/admin/Library/Application Support/Claude/side-session-notes/local_f8af3d20-fa63-46a8-9079-ddf859cc4879/m8b-s8-resume/d100/ui"
SE="/Users/admin/Library/Application Support/Claude/side-session-notes/local_f8af3d20-fa63-46a8-9079-ddf859cc4879/m8b-s8-resume/d100/seam"
S=ZTronScrollViewDemoUITests/ShortCollapseUITests
"$B/seamlane.sh" seam-27 iOS-27-0 iPhone-18-Pro "$SE/27" "$B/seam.txt"
sleep 90
"$B/seamlane.sh" seam-27f iOS-27-0 iPhone-18-Pro "$SE/27f" "$B/seam-f.txt"
sleep 90
"$B/seamlane.sh" seam-175 iOS-17-5 iPhone-15-Pro "$SE/175" "$B/seam.txt"
echo DONE > "$O/chain2.done"
