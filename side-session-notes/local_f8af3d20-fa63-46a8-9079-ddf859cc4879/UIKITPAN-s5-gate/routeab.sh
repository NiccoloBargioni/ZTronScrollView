#!/bin/bash
# usage: routeab.sh <worktree>   route A against the representable: §3.6's ancestor cells on 17.5 (3 iterations each), then
# on 18.5 the whole claim suite with route A forced and the ancestor cells both ways (2 iterations). Writes routeab.txt.
D="$(cd "$(dirname "$0")" && pwd)"; W=$1; out="$D/routeab.txt"; : > "$out"
T=-only-testing:ZTronScrollViewDemoUITests/ControlClaimUITests/testSpikeAncestorCells
i175=594890C8-E1BE-4113-8856-6C37372144D7; i185=3C0C5B20-9428-48CF-B4BC-2C43A80110ED
TEST_RUNNER_ZS_CLAIM_ROUTE=A "$D/uilane.sh" "$W" "ab-A-175" "$i175" -derivedDataPath "$D/dd-ra-175" -test-iterations 3 "$T"
TEST_RUNNER_ZS_CLAIM_ROUTE=R "$D/uilane.sh" "$W" "ab-R-175" "$i175" -derivedDataPath "$D/dd-ra-175" -test-iterations 3 "$T"
TEST_RUNNER_ZS_CLAIM_ROUTE=A "$D/uilane.sh" "$W" "ab-Aall-185" "$i185" -derivedDataPath "$D/dd-ra-185" -only-testing:ZTronScrollViewDemoUITests/ControlClaimUITests
TEST_RUNNER_ZS_CLAIM_ROUTE=R "$D/uilane.sh" "$W" "ab-R-185" "$i185" -derivedDataPath "$D/dd-ra-185" -test-iterations 2 "$T"
for n in ab-A-175 ab-R-175 ab-Aall-185 ab-R-185; do
  f="$D/ui-$n.log"; full=$(grep -o 'full log: [^ ]*' "$f" | tail -1 | cut -d' ' -f3)
  echo "== $n $(grep -E 'Executed [0-9]+ tests' "$full" | tail -1 | sed 's/^[[:space:]]*//') $(tail -1 "$f")" >> "$out"
  grep -E "^Test Case .* failed \(|error: -\[" "$full" | cut -c1-260 >> "$out"
  grep -E "^CLAIM " "$full" >> "$out"
  grep -E "^CLAIMINFO " "$full" | grep -oE "(sH|tH|tHfast|sV|sD30|sD60|cH|tTap|sHfast) .* ra=[0-9]+ rt=[0-9]+ ri=[0-9]+ rn=[0-9]+ tipS=[0-9]+ tipV=[0-9]+ tipN=[0-9]+ mv=[0-9]+ ram=[0-9]+" | sed -E 's/phase=.*claimed=[0-9]+ //' >> "$out"
done
echo done >> "$out"
