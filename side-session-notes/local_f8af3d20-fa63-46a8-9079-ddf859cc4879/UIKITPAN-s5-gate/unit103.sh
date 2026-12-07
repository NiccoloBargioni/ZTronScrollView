#!/bin/bash
# usage: unit103.sh <worktree> <os: 175|185|27> [coverage]   D103's touched unit suites on one private clone.
D="$(cd "$(dirname "$0")" && pwd)"; W=$1; os=$2; cov=()
[ "$3" = coverage ] && cov=(-enableCodeCoverage YES)
case $os in 175) id=594890C8-E1BE-4113-8856-6C37372144D7;; 185) id=3C0C5B20-9428-48CF-B4BC-2C43A80110ED;;
  27) id=FA1AC2F8-3DEB-446A-B254-37FEA19467B5;; esac
SU=()
for s in ControlClaimCoreTests ControlClaimShellTests ControlClaimRouteTests ControlClaimDeclineTests SheetDetectorTests \
  PickerProbeRouteTests PickerDeclineTests PickerProbeRuleTests PickerAbsorbModifierTests UIKitObserverShellTests \
  UIKitPanShellTests ReaderTests; do SU+=(-only-testing:ZTronScrollViewTests/$s); done
(cd "$W" && ZS_DEST="platform=iOS Simulator,id=$id" scripts/test.sh -derivedDataPath "$D/dd-unit-$os" "${cov[@]}" "${SU[@]}") \
  > "$D/u103-$os.log" 2>&1
echo "exit $?" >> "$D/u103-$os.log"
xcrun simctl shutdown "$id" 2>/dev/null
tail -4 "$D/u103-$os.log" | cut -c1-300
