#!/bin/bash
# recheck2.sh <worktree>: 17.5 sD30 native vs claim x3 + P2 with SwiftUI's own controls; 18.5 P2 with the opt-in.
D="$(cd "$(dirname "$0")" && pwd)"; W=$1; out="$D/recheck2.txt"; : > "$out"
A=594890C8-E1BE-4113-8856-6C37372144D7; B=3C0C5B20-9428-48CF-B4BC-2C43A80110ED
P2=-only-testing:ZTronScrollViewDemoUITests/SheetParityUITests/testP2_pagerInSheetMediumTopUp
"$D/uilane.sh" "$W" "r2-d30-175" "$A" -derivedDataPath "$D/dd-rc-175" -test-iterations 3 \
  -only-testing:ZTronScrollViewDemoUITests/ControlClaimUITests/testPageSlider30DegreeDrag
TEST_RUNNER_ZS_SP_VARIANT=native TEST_RUNNER_ZS_SP_ARGS="-ZTronSheetPageControl slider" "$D/uilane.sh" "$W" "r2-nslider-175" "$A" -derivedDataPath "$D/dd-rc-175" "$P2"
TEST_RUNNER_ZS_SP_VARIANT=native TEST_RUNNER_ZS_SP_ARGS="-ZTronSheetPageControl toggle" "$D/uilane.sh" "$W" "r2-ntoggle-175" "$A" -derivedDataPath "$D/dd-rc-175" "$P2"
TEST_RUNNER_ZS_SP_VARIANT=ours TEST_RUNNER_ZS_SP_ARGS="-ZTronSheetUIKitPanN -ZTronSheetPageControl slider" "$D/uilane.sh" "$W" "r2-nslider-ours-175" "$A" -derivedDataPath "$D/dd-rc-175" "$P2"
TEST_RUNNER_ZS_SP_VARIANT=ours TEST_RUNNER_ZS_SP_ARGS=-ZTronSheetUIKitPanN "$D/uilane.sh" "$W" "r2-p2n-185" "$B" -derivedDataPath "$D/dd-rc-185" "$P2"
TEST_RUNNER_ZS_SP_VARIANT=native "$D/uilane.sh" "$W" "r2-p2native-185" "$B" -derivedDataPath "$D/dd-rc-185" "$P2"
for n in r2-d30-175 r2-nslider-175 r2-ntoggle-175 r2-nslider-ours-175 r2-p2n-185 r2-p2native-185; do
  f="$D/ui-$n.log"; full=$(grep -o 'full log: [^ ]*' "$f" | tail -1 | cut -d' ' -f3)
  echo "== $n $(grep -E 'Executed [0-9]+ tests' "$full" | tail -1 | sed 's/^[[:space:]]*//') $(tail -1 "$f")" >> "$out"
  grep -E "^Test Case .* failed \(|error: -\[" "$full" | cut -c1-260 >> "$out"
  grep -E "^CLAIM " "$full" >> "$out"
  grep -E "^SHEETP " "$full" | sed -E 's/(top=[0-9]+ topMin=[0-9]+ topMax=[0-9]+ h=[0-9]+).*det\.sel=([a-z]+) det\.dets=([a-z,]+).*/\1 sel=\2 dets=\3/' >> "$out"
done
echo done >> "$out"
