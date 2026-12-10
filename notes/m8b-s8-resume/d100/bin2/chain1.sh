#!/bin/bash
# d100-ui2 step 1: ShortCollapseUITests (every row incl. T19b) at HEAD on 27.0, 27.0 f, 17.5, 18.6, 26.5; one lane at a
# time, the UI lock released between lanes (90 s gap). LANES overrides the list ("label runtime devtype forced;...").
source "/Users/admin/Library/Application Support/Claude/side-session-notes/local_f8af3d20-fa63-46a8-9079-ddf859cc4879/m8b-s8-resume/d100/bin2/lib.sh"
B="$N/bin2"; O="${OUT:-$N/ui2}"
S=ZTronScrollViewDemoUITests/ShortCollapseUITests
LANES="${LANES:-s-27 iOS-27-0 iPhone-18-Pro 0;s-27f iOS-27-0 iPhone-18-Pro 1;s-175 iOS-17-5 iPhone-15-Pro 0;s-186 iOS-18-6 iPhone-16-Pro 0;s-265 iOS-26-5 iPhone-17-Pro 0}"
IFS=';' read -ra LS <<< "$LANES"
first=1
for spec in "${LS[@]}"; do
  set -- $spec
  [ $first = 1 ] || pause 90
  first=0
  bash "$B/uilane2.sh" "$1" "$2" "$3" "$4" "$O" ${TESTS:-$S}
  prog "lane $1 ($(sed -n 's/^RC \([0-9]*\).*sha \([0-9a-f]*\).*/rc \1 at \2/p' "$O/$1.status")): $(grep -a 'Executed' "$O/$1.summary" | tail -1 | sed 's/^[[:space:]]*//')"
done
echo DONE > "$O/${DONEFILE:-chain1.done}"
