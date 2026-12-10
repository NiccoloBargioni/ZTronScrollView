#!/bin/bash
# usage: gate-r2.sh <worktree>   residue 2 + the coverage fixes, at their commit, fresh derived data (dd-r2*):
# 1. the coverage gate's unit suites with coverage on 17.5 / 18.5 / 27.0;
# 2. under the lock: UIKitPanUITests on 27.0 and 26.5 (the filler row), the --uikit subset on 17.5 and 18.5, the --picker lane on 17.5, router2.sh on 17.5 (each lane's own profile);
# 3. scripts/coverage-uikit.sh (merge only) over these: the changed files must be 100 % (the others keep D103's gate); the scope gate.
D="$(cd "$(dirname "$0")" && pwd)"; W=$1; out="$D/gate-r2.txt"; : > "$out"
C175=594890C8-E1BE-4113-8856-6C37372144D7; C185=3C0C5B20-9428-48CF-B4BC-2C43A80110ED; C27=FA1AC2F8-3DEB-446A-B254-37FEA19467B5
prune() { rm -rf "$1/Build/Intermediates.noindex" "$1/Index.noindex"; echo "pruned $(basename "$1"): $(du -sh "$1" | cut -f1), free $(df -h / | awk 'NR==2{print $4}')" >> "$D/disk103.txt"; }
UIKIT=(-only-testing:ZTronScrollViewDemoUITests/UIKitObserverUITests -only-testing:ZTronScrollViewDemoUITests/PanUITests
       -only-testing:ZTronScrollViewDemoUITests/ZoomUITests -only-testing:ZTronScrollViewDemoUITests/UIKitPanUITests
       -only-testing:ZTronScrollViewDemoUITests/ControlClaimUITests -only-testing:ZTronScrollViewDemoUITests/UIKitControlsUITests)
SU=()
for s in TouchObserverCoreTests TouchObserverSpatialEquivalenceTests UIKitObserverGatingTests UIKitObserverShellTests UIKitPanCoreTests \
         PickerProbeRuleTests PickerAbsorbModifierTests PickerDeclineTests PickerProbeRouteTests SheetDetectorTests SheetPathTests \
         SheetProxyCoreTests SheetRefreshBridgeTests UIKitPanPathTests UIKitPanShellTests ControlClaimCoreTests ControlClaimShellTests \
         ControlClaimRouteTests ControlClaimDeclineTests ReaderTests; do
  SU+=(-only-testing:ZTronScrollViewTests/$s)
done
summ() { f="$D/ui-$1.log"; full=$(grep -o 'full log: [^ ]*' "$f" | tail -1 | cut -d' ' -f3); cp "$full" "$D/full-$1.log" 2>/dev/null
  echo "== $1: $(grep -E 'Executed [0-9]+ tests' "$full" | tail -1 | sed 's/^[[:space:]]*//') | $(grep -E "^Test Case .* failed \(" "$full" | sed -E 's/.*\.([A-Za-z]+ test[A-Za-z0-9_]+).*/\1/' | sort -u | tr '\n' ',') | $(tail -1 "$f")" >> "$out"; }
dds=()
C265=4B43FD9D-B62E-4ACE-97E0-B9B3E4C0E3C2; PAN=-only-testing:ZTronScrollViewDemoUITests/UIKitPanUITests
unit() { os=$1; id=$2
  (cd "$W" && ZS_DEST="platform=iOS Simulator,id=$id" scripts/test.sh -derivedDataPath "$D/dd-r2u-$os" -enableCodeCoverage YES \
    "${SU[@]}") > "$D/gate-r2-unit-$os.log" 2>&1
  echo "gate-r2-unit-$os: exit $? $(grep -a 'Test run with' "$D/gate-r2-unit-$os.log" | tail -1)" >> "$out"
  xcrun simctl shutdown "$id" 2>/dev/null; prune "$D/dd-r2u-$os"; }
# The first UI lane takes the lock at once (UIKitPanUITests on 27.0: the filler row's harness fix); the unit lanes (no lock)
# run beside it on the other clones, one xcodebuild test per device.
( "$D/uilane.sh" "$W" r2k-27 "$C27" -derivedDataPath "$D/dd-r2k-27" -enableCodeCoverage YES "$PAN" ) &
ui=$!
unit 175 "$C175"; unit 185 "$C185"
wait $ui; summ r2k-27; prune "$D/dd-r2k-27"
unit 27 "$C27"
"$D/uilane.sh" "$W" r2k-265 "$C265" -derivedDataPath "$D/dd-r2k-265" -enableCodeCoverage YES "$PAN"
summ r2k-265; prune "$D/dd-r2k-265"
"$D/uilane.sh" "$W" r2x-175 "$C175" --uikit -derivedDataPath "$D/dd-r2x-175" -enableCodeCoverage YES "${UIKIT[@]}"
summ r2x-175; prune "$D/dd-r2x-175"
"$D/uilane.sh" "$W" r2x-185 "$C185" --uikit -derivedDataPath "$D/dd-r2x-185" -enableCodeCoverage YES "${UIKIT[@]}"
summ r2x-185; prune "$D/dd-r2x-185"
"$D/uilane.sh" "$W" r2p-175 "$C175" --picker -derivedDataPath "$D/dd-r2p-175" -enableCodeCoverage YES \
  -only-testing:ZTronScrollViewDemoUITests/UIKitControlsUITests
summ r2p-175; prune "$D/dd-r2p-175"
"$D/router2.sh" "$W" 175 "$C175"; cat "$D/router2-175.txt" >> "$out"; prune "$D/dd-rr2-175"
for d in dd-r2u-175 dd-r2u-185 dd-r2u-27 dd-r2k-27 dd-r2k-265 dd-r2x-175 dd-r2x-185 dd-r2p-175 dd-rr2-175; do dds+=(--dd "$D/$d"); done
(cd "$W" && scripts/coverage-uikit.sh "${dds[@]}") > "$D/gate-r2-coverage.txt" 2>&1
echo "coverage (all files; judge the changed ones): exit $? $(tail -1 "$D/gate-r2-coverage.txt")" >> "$out"
grep -E '^(OK|FAIL) |^  uncovered' "$D/gate-r2-coverage.txt" | grep -E 'ControlClaim\.swift|ControlClaimCore\.swift|PickerProbeRoute\.swift|ZTronWindowRoot\.swift' >> "$out"
(cd "$W" && scripts/check-uikit-scope.sh) > "$D/gate-r2-scope.txt" 2>&1
echo "scope: exit $? $(tail -1 "$D/gate-r2-scope.txt")" >> "$out"
echo done >> "$out"
