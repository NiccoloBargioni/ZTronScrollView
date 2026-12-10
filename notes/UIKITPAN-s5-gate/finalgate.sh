#!/bin/bash
# usage: finalgate.sh <worktree>   the 4-OS demo UI matrix (matrix.sh, under the lock), then the coverage gate's unit suites with
# coverage on 17.5 / 18.5 / 27.0, then scripts/coverage-uikit.sh (merge only) over all of it plus the D102 17.5 lane
# (dd-rb-175: the scene source and the -ZTronClaimRoute branch), and the scope gate. Writes finalgate.txt.
D="$(cd "$(dirname "$0")" && pwd)"; W=$1; out="$D/finalgate.txt"; : > "$out"
"$D/matrix.sh" "$W"
cat "$D/matrix-summary.txt" >> "$out"
SU=()
for s in TouchObserverCoreTests TouchObserverSpatialEquivalenceTests UIKitObserverGatingTests UIKitObserverShellTests UIKitPanCoreTests \
         PickerProbeRuleTests PickerAbsorbModifierTests SheetDetectorTests SheetPathTests SheetProxyCoreTests SheetRefreshBridgeTests \
         UIKitPanPathTests UIKitPanShellTests ControlClaimCoreTests ControlClaimShellTests ControlClaimRouteTests; do
  SU+=(-only-testing:ZTronScrollViewTests/$s)
done
dds=()
for lane in "175 594890C8-E1BE-4113-8856-6C37372144D7" "185 3C0C5B20-9428-48CF-B4BC-2C43A80110ED" "27 FA1AC2F8-3DEB-446A-B254-37FEA19467B5"; do
  set -- $lane; os=$1; id=$2
  (cd "$W" && ZS_DEST="platform=iOS Simulator,id=$id" scripts/test.sh -derivedDataPath "$D/dd-gate-$os" -enableCodeCoverage YES \
    "${SU[@]}") > "$D/gate-unit-$os.log" 2>&1
  echo "gate-unit-$os: $(tail -1 "$D/gate-unit-$os.log")" >> "$out"
  xcrun simctl shutdown "$id" 2>/dev/null
  dds+=(--dd "$D/dd-gate-$os")
done
for os in 175 185 265 27; do for m in mx mxf mxu; do dds+=(--dd "$D/dd-$m-$os"); done; done
dds+=(--dd "$D/dd-rb-175")
(cd "$W" && scripts/coverage-uikit.sh "${dds[@]}") > "$D/gate-coverage.txt" 2>&1
echo "coverage: exit $? $(tail -1 "$D/gate-coverage.txt")" >> "$out"
(cd "$W" && scripts/check-uikit-scope.sh) > "$D/gate-scope.txt" 2>&1
echo "scope: exit $? $(tail -1 "$D/gate-scope.txt")" >> "$out"
echo done >> "$out"
