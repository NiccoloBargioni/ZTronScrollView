#!/bin/bash
# usage: routeb.sh <worktree> <os tag> <udid>   D102 (route A in sheets) checks, each under the lock, with coverage:
# ControlClaimUITests (whole class: root rows switch to the anchor, sheet rows keep route A), then P2 / P1 with the claim's
# opt-in (route A), the same with -ZTronClaimRoute anchor (the §8 baseline), and native. Prints CLAIM / SHEETP lines.
D="$(cd "$(dirname "$0")" && pwd)"; W=$1; os=$2; id=$3; out="$D/routeb-$os.txt"; : > "$out"
dd="$D/dd-rb-$os"
"$D/uilane.sh" "$W" "rb-claim-$os" "$id" -derivedDataPath "$dd" -enableCodeCoverage YES \
  -only-testing:ZTronScrollViewDemoUITests/ControlClaimUITests
P2=-only-testing:ZTronScrollViewDemoUITests/SheetParityUITests/testP2_pagerInSheetMediumTopUp
P1=-only-testing:ZTronScrollViewDemoUITests/SheetParityUITests/testP1_pagerInSheetSwipe
TEST_RUNNER_ZS_SP_VARIANT=ours TEST_RUNNER_ZS_SP_ARGS=-ZTronSheetUIKitPanN \
  "$D/uilane.sh" "$W" "rb-p2n-$os" "$id" -derivedDataPath "$dd" -enableCodeCoverage YES "$P2" "$P1"
TEST_RUNNER_ZS_SP_VARIANT=ours TEST_RUNNER_ZS_SP_ARGS="-ZTronSheetUIKitPanN -ZTronClaimRoute anchor" \
  "$D/uilane.sh" "$W" "rb-p2a-$os" "$id" -derivedDataPath "$dd" -enableCodeCoverage YES "$P2" "$P1"
TEST_RUNNER_ZS_SP_VARIANT=native "$D/uilane.sh" "$W" "rb-p2native-$os" "$id" -derivedDataPath "$dd" "$P2" "$P1"
for n in rb-claim rb-p2n rb-p2a rb-p2native; do
  f="$D/ui-$n-$os.log"; full=$(grep -o 'full log: [^ ]*' "$f" | tail -1 | cut -d' ' -f3)
  echo "== $n $(grep -E 'Executed [0-9]+ tests' "$full" | tail -1 | sed 's/^[[:space:]]*//') $(tail -1 "$f")" >> "$out"
  grep -E "^Test Case .* failed \(|error: -\[" "$full" | cut -c1-260 >> "$out"
  grep -E "^(CLAIM|SHEETP) " "$full" >> "$out"
  cp "$full" "$D/full-$n-$os.log" 2>/dev/null
done
echo done >> "$out"
