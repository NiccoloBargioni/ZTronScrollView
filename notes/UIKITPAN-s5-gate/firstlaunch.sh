#!/bin/bash
# usage: firstlaunch.sh <worktree>   17.5: the whole claim suite, route A and the representable alternating, two runs each (each
# run installs afresh, so its first test is a first launch). Writes firstlaunch.txt.
D="$(cd "$(dirname "$0")" && pwd)"; W=$1; out="$D/firstlaunch.txt"; : > "$out"
i175=594890C8-E1BE-4113-8856-6C37372144D7
for k in A1 R1 A2 R2; do
  TEST_RUNNER_ZS_CLAIM_ROUTE=${k:0:1} "$D/uilane.sh" "$W" "fl-$k-175" "$i175" -derivedDataPath "$D/dd-ra-175" \
    -only-testing:ZTronScrollViewDemoUITests/ControlClaimUITests -skip-testing:ZTronScrollViewDemoUITests/ControlClaimUITests/testSpikeAncestorCells
  f="$D/ui-fl-$k-175.log"; full=$(grep -o 'full log: [^ ]*' "$f" | tail -1 | cut -d' ' -f3)
  echo "== fl-$k $(grep -E 'Executed [0-9]+ tests' "$full" | tail -1 | sed 's/^[[:space:]]*//' | cut -c1-70) $(tail -1 "$f")" >> "$out"
  grep -E "^Test Case .* failed \(" "$full" | sed -E 's/.*ControlClaimUITests (test[A-Za-z0-9]+).*/  failed \1/' >> "$out"
  grep -E "^Test Case .*started|^CLAIM .*ancestor sH" "$full" | head -2 | sed -E 's/^Test Case .-\[[A-Za-z.]+ (test[A-Za-z0-9]+)\]. started./  first \1/' >> "$out"
done
echo done >> "$out"
