#!/bin/bash
# usage: matrix103.sh <worktree>   (D103: fresh names, prefix n)   the whole demo UI suite (preferred, --forced) + the --uikit subset on 17.5 / 18.5 / 26.5 / 27.0,
# each run under the machine-wide lock (uilane.sh), with coverage, own derived data. Writes matrix103-summary.txt.
D="$(cd "$(dirname "$0")" && pwd)"; W=$1
UIKIT=(-only-testing:ZTronScrollViewDemoUITests/UIKitObserverUITests -only-testing:ZTronScrollViewDemoUITests/PanUITests
       -only-testing:ZTronScrollViewDemoUITests/ZoomUITests -only-testing:ZTronScrollViewDemoUITests/UIKitPanUITests
       -only-testing:ZTronScrollViewDemoUITests/ControlClaimUITests -only-testing:ZTronScrollViewDemoUITests/UIKitControlsUITests)
lanes=("175 594890C8-E1BE-4113-8856-6C37372144D7" "185 3C0C5B20-9428-48CF-B4BC-2C43A80110ED"
       "265 4B43FD9D-B62E-4ACE-97E0-B9B3E4C0E3C2" "27 FA1AC2F8-3DEB-446A-B254-37FEA19467B5")
for lane in "${lanes[@]}"; do
  set -- $lane; os=$1; id=$2
  "$D/uilane.sh" "$W" "nmx-$os" "$id" -derivedDataPath "$D/dd-nmx-$os" -enableCodeCoverage YES
  "$D/uilane.sh" "$W" "nmxf-$os" "$id" --forced -derivedDataPath "$D/dd-nmxf-$os" -enableCodeCoverage YES
  "$D/uilane.sh" "$W" "nmxu-$os" "$id" --uikit -derivedDataPath "$D/dd-nmxu-$os" -enableCodeCoverage YES "${UIKIT[@]}"
  for n in nmx nmxf nmxu; do
    f="$D/ui-$n-$os.log"; full=$(grep -o 'full log: [^ ]*' "$f" | tail -1 | cut -d' ' -f3)
    printf '%s-%s: %s | %s | %s\n' "$n" "$os" "$(grep -E 'Executed [0-9]+ tests' "$full" | tail -1 | sed 's/^[[:space:]]*//')" \
      "$(grep -E "^Test Case .* failed \(" "$full" | sed -E 's/.*\.([A-Za-z]+ test[A-Za-z0-9_]+).*/\1/' | sort -u | tr '\n' ',')" \
      "$(tail -1 "$f")" >> "$D/matrix103-summary.txt"
    cp "$full" "$D/full-$n-$os.log" 2>/dev/null
  done
done
echo done >> "$D/matrix103-summary.txt"
