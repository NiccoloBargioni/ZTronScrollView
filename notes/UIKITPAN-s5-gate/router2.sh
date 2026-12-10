#!/bin/bash
# usage: router2.sh (residue 2 delta gate; each lane keeps its own profile) <worktree> <os tag> <udid>   D103 rows, each under the lock, with coverage, own derived data (dd-rr2-<os>):
# P2 / P1 with the claim's opt-in (route A), with the picker opt-in, with both, with a key overlay window, with
# -ZTronClaimRoute anchor (the §8 baseline; covers the DEBUG launch branch), and native. Prints SHEETP lines into route103-<os>.txt.
D="$(cd "$(dirname "$0")" && pwd)"; W=$1; os=$2; id=$3; out="$D/router2-$os.txt"; : > "$out"
dd="$D/dd-rr2-$os"
P2=-only-testing:ZTronScrollViewDemoUITests/SheetParityUITests/testP2_pagerInSheetMediumTopUp
P1=-only-testing:ZTronScrollViewDemoUITests/SheetParityUITests/testP1_pagerInSheetSwipe
lane() { name=$1; args=$2; shift 2
  TEST_RUNNER_ZS_SP_VARIANT=ours TEST_RUNNER_ZS_SP_ARGS="$args" \
    "$D/uilane.sh" "$W" "$name-$os" "$id" -derivedDataPath "$dd" -enableCodeCoverage YES "$P2" "$P1"; keep "$name"; }
# xcodebuild writes one Build/ProfileData/<udid>/Coverage.profdata per run: the next lane in this dd would overwrite it.
keep() { mkdir -p "$dd/Build/ProfileData/keep-$1" && cp "$dd/Build/ProfileData/$id/Coverage.profdata" "$dd/Build/ProfileData/keep-$1/"; }
lane rr2-claim "-ZTronSheetUIKitPanN"
lane rr2-picker "-ZTronPickersAbsorb"
lane rr2-both "-ZTronSheetUIKitPanN -ZTronPickersAbsorb"
lane rr2-overlay "-ZTronSheetUIKitPanN -ZTronPickersAbsorb -ZTronOverlayWindow"
lane rr2-anchor "-ZTronSheetUIKitPanN -ZTronClaimRoute anchor"
TEST_RUNNER_ZS_SP_VARIANT=native "$D/uilane.sh" "$W" "rr2-native-$os" "$id" -derivedDataPath "$dd" -enableCodeCoverage YES "$P2" "$P1"; keep rr2-native
for n in rr2-claim rr2-picker rr2-both rr2-overlay rr2-anchor rr2-native; do
  f="$D/ui-$n-$os.log"; full=$(grep -o 'full log: [^ ]*' "$f" | tail -1 | cut -d' ' -f3)
  echo "== $n $(grep -E 'Executed [0-9]+ tests' "$full" | tail -1 | sed 's/^[[:space:]]*//') $(tail -1 "$f")" >> "$out"
  grep -E "^Test Case .* failed \(|error: -\[" "$full" | cut -c1-260 >> "$out"
  grep -E "^(CLAIM|SHEETP) " "$full" >> "$out"
  cp "$full" "$D/full-$n-$os.log" 2>/dev/null
done
echo done >> "$out"
