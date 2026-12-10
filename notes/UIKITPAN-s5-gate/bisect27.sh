#!/bin/bash
# usage: bisect27.sh   the 26+ filler regression: UIKitPanUITests filler + page rows on 27.0 at ca8b44a, 7407ea1, 969b38d
D="$(cd "$(dirname "$0")" && pwd)"; id=FA1AC2F8-3DEB-446A-B254-37FEA19467B5
T=(-only-testing:ZTronScrollViewDemoUITests/UIKitPanUITests/testFillerDragScrollsTheZTronView
   -only-testing:ZTronScrollViewDemoUITests/UIKitPanUITests/testPageDragScrollsThePage -test-iterations 3)
for c in 7407ea1 969b38d ca8b44a; do
  "$D/uilane.sh" "$D/wt-bis-$c" "bis-$c" "$id" -derivedDataPath "$D/dd-bis-$c" "${T[@]}"
  f="$D/ui-bis-$c.log"; full=$(grep -o 'full log: [^ ]*' "$f" | tail -1 | cut -d' ' -f3)
  printf '%s: %s | failed: %s | %s\n' "$c" "$(grep -cE "^Test Case .* passed \(" "$full")" \
    "$(grep -E "^Test Case .* failed \(" "$full" | sed -E 's/.*\.([A-Za-z]+ test[A-Za-z0-9_]+).*/\1/' | tr '\n' ',')" "$(tail -1 "$f")" >> "$D/bisect27.txt"
  grep -h 'UKPAN 27.0 preferred controls info' "$full" | sed -E 's/.*"y", value: "([0-9-]+)".*/y=\1/' | head -3 | tr '\n' ' ' >> "$D/bisect27.txt"
  grep -h 'UKPAN 27.0 preferred controls info' "$full" | sed -E 's/.*"oy", value: "([0-9-]+)".*/oy=\1/' | head -6 | tr '\n' ' ' >> "$D/bisect27.txt"; echo >> "$D/bisect27.txt"
  rm -rf "$D/dd-bis-$c/Build/Intermediates.noindex" "$D/dd-bis-$c/Index.noindex"
done
echo done >> "$D/bisect27.txt"
