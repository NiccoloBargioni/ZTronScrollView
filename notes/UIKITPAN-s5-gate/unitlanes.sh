#!/bin/bash
# usage: unitlanes.sh <worktree> [coverage]   the claim's unit suites on 18.5 then 27.0 (own derived data per lane).
D="$(cd "$(dirname "$0")" && pwd)"; W=$1; cov=()
[ "$2" = coverage ] && cov=(-enableCodeCoverage YES)
SU=(-only-testing:ZTronScrollViewTests/ControlClaimCoreTests -only-testing:ZTronScrollViewTests/ControlClaimShellTests
    -only-testing:ZTronScrollViewTests/ControlClaimRouteTests -only-testing:ZTronScrollViewTests/SheetDetectorTests
    -only-testing:ZTronScrollViewTests/ReaderTests)
for lane in "185 3C0C5B20-9428-48CF-B4BC-2C43A80110ED" "27 FA1AC2F8-3DEB-446A-B254-37FEA19467B5"; do
  set -- $lane; os=$1; id=$2
  (cd "$W" && ZS_DEST="platform=iOS Simulator,id=$id" scripts/test.sh -derivedDataPath "$D/dd-unit-$os" "${cov[@]}" "${SU[@]}") \
    > "$D/unit-$os.log" 2>&1
  echo "exit $?" >> "$D/unit-$os.log"
  xcrun simctl shutdown "$id" 2>/dev/null
done
