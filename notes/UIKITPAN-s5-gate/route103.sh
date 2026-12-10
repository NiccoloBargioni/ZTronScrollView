#!/bin/bash
# usage: route103.sh <worktree> <os tag> <udid>   D103 rows, each under the lock, with coverage, own derived data (dd-r103-<os>):
# P2 / P1 with the claim's opt-in (route A), with the picker opt-in, with both, with a key overlay window, with
# -ZTronClaimRoute anchor (the §8 baseline; covers the DEBUG launch branch), and native. Prints SHEETP lines into route103-<os>.txt.
D="$(cd "$(dirname "$0")" && pwd)"; W=$1; os=$2; id=$3; out="$D/route103-$os.txt"; : > "$out"
dd="$D/dd-r103-$os"
P2=-only-testing:ZTronScrollViewDemoUITests/SheetParityUITests/testP2_pagerInSheetMediumTopUp
P1=-only-testing:ZTronScrollViewDemoUITests/SheetParityUITests/testP1_pagerInSheetSwipe
lane() { name=$1; args=$2; shift 2
  TEST_RUNNER_ZS_SP_VARIANT=ours TEST_RUNNER_ZS_SP_ARGS="$args" \
    "$D/uilane.sh" "$W" "$name-$os" "$id" -derivedDataPath "$dd" -enableCodeCoverage YES "$P2" "$P1"; }
lane r103-claim "-ZTronSheetUIKitPanN"
lane r103-picker "-ZTronPickersAbsorb"
lane r103-both "-ZTronSheetUIKitPanN -ZTronPickersAbsorb"
lane r103-overlay "-ZTronSheetUIKitPanN -ZTronPickersAbsorb -ZTronOverlayWindow"
lane r103-anchor "-ZTronSheetUIKitPanN -ZTronClaimRoute anchor"
TEST_RUNNER_ZS_SP_VARIANT=native "$D/uilane.sh" "$W" "r103-native-$os" "$id" -derivedDataPath "$dd" -enableCodeCoverage YES "$P2" "$P1"
for n in r103-claim r103-picker r103-both r103-overlay r103-anchor r103-native; do
  f="$D/ui-$n-$os.log"; full=$(grep -o 'full log: [^ ]*' "$f" | tail -1 | cut -d' ' -f3)
  echo "== $n $(grep -E 'Executed [0-9]+ tests' "$full" | tail -1 | sed 's/^[[:space:]]*//') $(tail -1 "$f")" >> "$out"
  grep -E "^Test Case .* failed \(|error: -\[" "$full" | cut -c1-260 >> "$out"
  grep -E "^(CLAIM|SHEETP) " "$full" >> "$out"
  cp "$full" "$D/full-$n-$os.log" 2>/dev/null
done
echo done >> "$out"
