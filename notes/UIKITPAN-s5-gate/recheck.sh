#!/bin/bash
# usage: recheck.sh <worktree> <os tag> <udid>   the 17.5 reds alone (3 iterations) + the P2 pager-sheet detents check
# (ours, ours + the claim's opt-in, native), each under the lock. Prints CLAIM / SHEETP lines into recheck-<os>.txt.
D="$(cd "$(dirname "$0")" && pwd)"; W=$1; os=$2; id=$3; out="$D/recheck-$os.txt"; : > "$out"
dd="$D/dd-rc-$os"
"$D/uilane.sh" "$W" "rc-claim-$os" "$id" -derivedDataPath "$dd" -test-iterations 3 \
  -only-testing:ZTronScrollViewDemoUITests/ControlClaimUITests/testPageSlider30DegreeDrag \
  -only-testing:ZTronScrollViewDemoUITests/ControlClaimUITests/testAncestorGestureWithTheOptOutMatchesNative
P2=-only-testing:ZTronScrollViewDemoUITests/SheetParityUITests/testP2_pagerInSheetMediumTopUp
P1=-only-testing:ZTronScrollViewDemoUITests/SheetParityUITests/testP1_pagerInSheetSwipe
TEST_RUNNER_ZS_SP_VARIANT=ours "$D/uilane.sh" "$W" "rc-p2ours-$os" "$id" -derivedDataPath "$dd" "$P2" "$P1"
TEST_RUNNER_ZS_SP_VARIANT=ours TEST_RUNNER_ZS_SP_ARGS=-ZTronSheetUIKitPanN "$D/uilane.sh" "$W" "rc-p2n-$os" "$id" -derivedDataPath "$dd" "$P2" "$P1"
TEST_RUNNER_ZS_SP_VARIANT=native "$D/uilane.sh" "$W" "rc-p2native-$os" "$id" -derivedDataPath "$dd" "$P2" "$P1"
for n in rc-claim rc-p2ours rc-p2n rc-p2native; do
  f="$D/ui-$n-$os.log"; full=$(grep -o 'full log: [^ ]*' "$f" | tail -1 | cut -d' ' -f3)
  echo "== $n $(grep -E 'Executed [0-9]+ tests' "$full" | tail -1 | sed 's/^[[:space:]]*//') $(tail -1 "$f")" >> "$out"
  grep -E "^Test Case .* failed \(|error: -\[" "$full" | cut -c1-260 >> "$out"
  grep -E "^(CLAIM|SHEETP) " "$full" >> "$out"
done
echo done >> "$out"
