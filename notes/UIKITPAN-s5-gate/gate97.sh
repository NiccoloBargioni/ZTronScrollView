#!/bin/bash
# usage: gate97.sh <worktree>   open item 97's fixes (1)-(3) (ControlClaim.swift, ControlClaimCore.swift), fresh derived data:
# 0. unit, the 20 UIKit suites with coverage, on 27.0 first (stop if red);
# 1. under the lock: the --uikit subset on 17.5, beside it the unit lane on 18.5;
# 2. unit 17.5; --uikit on 18.5; router2.sh on 17.5 (P2 / P1 sheet rows: route A in a pager sheet, each lane its own profile);
# 3. scripts/coverage-uikit.sh (merge only): the two changed files must be 100 %; the scope gate.
D="$(cd "$(dirname "$0")" && pwd)"; W=$1; out="$D/gate97.txt"; : > "$out"
C175=21A6164C-1812-4DE0-91A2-D9301A1D8E86; C185=BA5A2555-89DD-4DD7-A93D-FC164EBBBEB1; C27=BFA03354-63A9-461E-9847-B1A213762EAF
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
unit() { os=$1; id=$2
  (cd "$W" && ZS_DEST="platform=iOS Simulator,id=$id" scripts/test.sh -derivedDataPath "$D/dd-u-$os" -enableCodeCoverage YES \
    "${SU[@]}") > "$D/unit-$os.log" 2>&1
  rc=$?
  echo "unit-$os: exit $rc $(grep -a 'Test run with' "$D/unit-$os.log" | tail -1)" >> "$out"
  grep -a -E '✘|recorded an issue' "$D/unit-$os.log" | head -20 >> "$out"
  xcrun simctl shutdown "$id" 2>/dev/null
  return $rc; }
summ() { f="$D/ui-$1.log"; full=$(grep -o 'full log: [^ ]*' "$f" | tail -1 | cut -d' ' -f3); cp "$full" "$D/full-$1.log" 2>/dev/null
  echo "== $1: $(grep -E 'Executed [0-9]+ tests' "$full" | tail -1 | sed 's/^[[:space:]]*//') | $(grep -E "^Test Case .* failed \(" "$full" | sed -E 's/.*\.([A-Za-z]+ test[A-Za-z0-9_]+).*/\1/' | sort -u | tr '\n' ',') | $(tail -1 "$f")" >> "$out"; }
unit 27 "$C27" || { echo "stopped: unit 27 red" >> "$out"; exit 1; }
( "$D/uilane.sh" "$W" x-175 "$C175" --uikit -derivedDataPath "$D/dd-x-175" -enableCodeCoverage YES "${UIKIT[@]}" ) &
ui=$!
sleep 90
unit 185 "$C185"
wait $ui; summ x-175
unit 175 "$C175"
"$D/uilane.sh" "$W" x-185 "$C185" --uikit -derivedDataPath "$D/dd-x-185" -enableCodeCoverage YES "${UIKIT[@]}"
summ x-185
"$D/router2.sh" "$W" 175 "$C175"; cat "$D/router2-175.txt" >> "$out"
dds=()
for d in dd-u-27 dd-u-185 dd-u-175 dd-x-175 dd-x-185 dd-rr2-175; do dds+=(--dd "$D/$d"); done
(cd "$W" && scripts/coverage-uikit.sh "${dds[@]}") > "$D/coverage.txt" 2>&1
echo "coverage (all files; judge the changed ones): exit $? $(tail -1 "$D/coverage.txt")" >> "$out"
grep -E '^(OK|FAIL) |^  uncovered' "$D/coverage.txt" | grep -E 'ControlClaim\.swift|ControlClaimCore\.swift' >> "$out"
(cd "$W" && scripts/check-uikit-scope.sh) > "$D/scope.txt" 2>&1
echo "scope: exit $? $(tail -1 "$D/scope.txt")" >> "$out"
echo done >> "$out"
