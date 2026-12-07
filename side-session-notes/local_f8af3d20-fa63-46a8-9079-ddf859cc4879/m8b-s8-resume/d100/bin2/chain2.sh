#!/bin/bash
# d100-ui2 step 2 (d100-ui's chain3): regression UI lanes reg-27 / reg-175 (HeaderUITests, RefreshUITests,
# ContentOverlayUITests, InteractionGateUITests, ShortCollapseUITests T19b) and seam-27h (bin2/seam-hold.txt on 27.0, seam
# lock + UI lock), one lane at a time with 90 s gaps.
source "/Users/admin/Library/Application Support/Claude/side-session-notes/local_f8af3d20-fa63-46a8-9079-ddf859cc4879/m8b-s8-resume/d100/bin2/lib.sh"
B="$N/bin2"; O="$N/ui2"; SE="$N/seam2"
U=ZTronScrollViewDemoUITests
REG="$U/HeaderUITests $U/RefreshUITests $U/ContentOverlayUITests $U/InteractionGateUITests $U/ShortCollapseUITests/testT19bBeginRefreshingWhileCollapsed"
step() { case "$1" in
  reg-27) bash "$B/uilane2.sh" reg-27 iOS-27-0 iPhone-18-Pro 0 "$O" $REG
          prog "lane reg-27 ($(sed -n 's/^RC \([0-9]*\).*sha \([0-9a-f]*\).*/rc \1 at \2/p' "$O/reg-27.status")): $(grep -a 'Executed' "$O/reg-27.summary" | tail -1 | sed 's/^[[:space:]]*//')" ;;
  reg-175) bash "$B/uilane2.sh" reg-175 iOS-17-5 iPhone-15-Pro 0 "$O" $REG
          prog "lane reg-175 ($(sed -n 's/^RC \([0-9]*\).*sha \([0-9a-f]*\).*/rc \1 at \2/p' "$O/reg-175.status")): $(grep -a 'Executed' "$O/reg-175.summary" | tail -1 | sed 's/^[[:space:]]*//')" ;;
  seam-27h) bash "$B/seamlane2.sh" seam-27h iOS-27-0 iPhone-18-Pro "$SE/27h" "$B/seam-hold.txt"
          prog "seam lane seam-27h: $(grep -c '^END' "$SE/27h/seam-27h.status") scenario(s) ($(grep '^END' "$SE/27h/seam-27h.status" | tr '\n' ' '))" ;;
esac; }
first=1
for s in ${STEPS:-reg-27 seam-27h reg-175}; do
  [ $first = 1 ] || pause 90
  first=0
  step "$s"
done
echo DONE > "$O/chain2.done"
