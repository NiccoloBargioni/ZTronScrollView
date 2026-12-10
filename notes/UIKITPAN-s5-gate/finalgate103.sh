#!/bin/bash
# usage: finalgate103.sh <worktree>   D103 at its commit, fresh derived data only (no lane of an older build is merged):
# 1. the coverage gate's unit suites with coverage on 17.5 / 18.5 / 27.0 (no lock; before any UI lane boots a clone);
# 2. route103.sh on 17.5 and 18.5, and the --picker lane of UIKitControlsUITests on 17.5 (under the lock);
# 3. matrix103.sh: the whole demo UI suite (preferred, --forced) + the --uikit subset on 17.5 / 18.5 / 26.5 / 27.0;
# 4. scripts/coverage-uikit.sh (merge only) over all of it, and the scope gate. Writes finalgate103.txt.
D="$(cd "$(dirname "$0")" && pwd)"; W=$1; out="$D/finalgate103.txt"; : > "$out"
C175=594890C8-E1BE-4113-8856-6C37372144D7; C185=3C0C5B20-9428-48CF-B4BC-2C43A80110ED; C27=FA1AC2F8-3DEB-446A-B254-37FEA19467B5
SU=()
for s in TouchObserverCoreTests TouchObserverSpatialEquivalenceTests UIKitObserverGatingTests UIKitObserverShellTests UIKitPanCoreTests \
         PickerProbeRuleTests PickerAbsorbModifierTests PickerDeclineTests PickerProbeRouteTests SheetDetectorTests SheetPathTests \
         SheetProxyCoreTests SheetRefreshBridgeTests UIKitPanPathTests UIKitPanShellTests ControlClaimCoreTests ControlClaimShellTests \
         ControlClaimRouteTests ControlClaimDeclineTests ReaderTests; do
  SU+=(-only-testing:ZTronScrollViewTests/$s)
done
dds=()
for lane in "175 $C175" "185 $C185" "27 $C27"; do
  set -- $lane; os=$1; id=$2
  (cd "$W" && ZS_DEST="platform=iOS Simulator,id=$id" scripts/test.sh -derivedDataPath "$D/dd-ngate-$os" -enableCodeCoverage YES \
    "${SU[@]}") > "$D/gate103-unit-$os.log" 2>&1
  echo "gate103-unit-$os: exit $? $(grep -a 'Test run with' "$D/gate103-unit-$os.log" | tail -1)" >> "$out"
  xcrun simctl shutdown "$id" 2>/dev/null
  dds+=(--dd "$D/dd-ngate-$os")
done
"$D/route103.sh" "$W" 175 "$C175"; cat "$D/route103-175.txt" >> "$out"
"$D/uilane.sh" "$W" r103-pickerlane-175 "$C175" --picker -derivedDataPath "$D/dd-r103p-175" -enableCodeCoverage YES \
  -only-testing:ZTronScrollViewDemoUITests/UIKitControlsUITests
f="$D/ui-r103-pickerlane-175.log"; full=$(grep -o 'full log: [^ ]*' "$f" | tail -1 | cut -d' ' -f3); cp "$full" "$D/full-r103-pickerlane-175.log" 2>/dev/null
echo "== r103-pickerlane-175 $(grep -E 'Executed [0-9]+ tests' "$full" | tail -1 | sed 's/^[[:space:]]*//') $(tail -1 "$f")" >> "$out"
grep -E "^Test Case .* failed \(" "$full" | cut -c1-200 >> "$out"
"$D/route103.sh" "$W" 185 "$C185"; cat "$D/route103-185.txt" >> "$out"
"$D/matrix103.sh" "$W"; cat "$D/matrix103-summary.txt" >> "$out"
for os in 175 185 265 27; do for m in nmx nmxf nmxu; do dds+=(--dd "$D/dd-$m-$os"); done; done
dds+=(--dd "$D/dd-r103-175" --dd "$D/dd-r103-185" --dd "$D/dd-r103p-175")
(cd "$W" && scripts/coverage-uikit.sh "${dds[@]}") > "$D/gate103-coverage.txt" 2>&1
echo "coverage: exit $? $(tail -1 "$D/gate103-coverage.txt")" >> "$out"
(cd "$W" && scripts/check-uikit-scope.sh) > "$D/gate103-scope.txt" 2>&1
echo "scope: exit $? $(tail -1 "$D/gate103-scope.txt")" >> "$out"
echo done >> "$out"
