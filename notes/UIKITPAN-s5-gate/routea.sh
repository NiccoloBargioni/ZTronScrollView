#!/bin/bash
# usage: routea.sh <worktree> <os tag> <udid>   route A spike on one OS, each run under the lock (uilane.sh):
# the claim rows (ControlClaimUITests), then P2 + P1 with the opt-in: route A, route A in a native page, the representable
# in a native page (the residual's baseline). Prints CLAIM / CLAIMINFO / SHEETP lines into routea-<os>.txt.
D="$(cd "$(dirname "$0")" && pwd)"; W=$1; os=$2; id=$3; out="$D/routea-$os.txt"; : > "$out"
dd="$D/dd-ra-$os"
"$D/uilane.sh" "$W" "ra-claim-$os" "$id" -derivedDataPath "$dd" -only-testing:ZTronScrollViewDemoUITests/ControlClaimUITests
P2=-only-testing:ZTronScrollViewDemoUITests/SheetParityUITests/testP2_pagerInSheetMediumTopUp
P1=-only-testing:ZTronScrollViewDemoUITests/SheetParityUITests/testP1_pagerInSheetSwipe
TEST_RUNNER_ZS_SP_VARIANT=ours TEST_RUNNER_ZS_SP_ARGS="-ZTronSheetUIKitPanN" "$D/uilane.sh" "$W" "ra-p2n-$os" "$id" -derivedDataPath "$dd" "$P2" "$P1"
TEST_RUNNER_ZS_SP_VARIANT=ours TEST_RUNNER_ZS_SP_ARGS="-ZTronSheetUIKitPanN -ZTronSheetPageNative" "$D/uilane.sh" "$W" "ra-p2nn-$os" "$id" -derivedDataPath "$dd" "$P2" "$P1"
TEST_RUNNER_ZS_SP_VARIANT=ours TEST_RUNNER_ZS_SP_ARGS="-ZTronSheetUIKitPanN -ZTronSheetPageNative -ZTronClaimRouteRepresentable" "$D/uilane.sh" "$W" "ra-p2nr-$os" "$id" -derivedDataPath "$dd" "$P2" "$P1"
for n in ra-claim ra-p2n ra-p2nn ra-p2nr; do
  f="$D/ui-$n-$os.log"; full=$(grep -o 'full log: [^ ]*' "$f" | tail -1 | cut -d' ' -f3)
  echo "== $n $(grep -E 'Executed [0-9]+ tests' "$full" | tail -1 | sed 's/^[[:space:]]*//') $(tail -1 "$f")" >> "$out"
  grep -E "^Test Case .* failed \(|error: -\[" "$full" | cut -c1-260 >> "$out"
  grep -E "^(CLAIM|CLAIMINFO|SHEETP) " "$full" >> "$out"
done
echo done >> "$out"
