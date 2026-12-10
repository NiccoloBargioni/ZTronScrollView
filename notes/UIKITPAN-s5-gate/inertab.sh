#!/bin/bash
# usage: inertab.sh <worktree>   17.5: §3.6's ancestor cells with the claim inert (fails at touch-down), representable and
# route A, 2 iterations each; then the page-step cost test. Writes inertab.txt.
D="$(cd "$(dirname "$0")" && pwd)"; W=$1; out="$D/inertab.txt"; : > "$out"
T=-only-testing:ZTronScrollViewDemoUITests/ControlClaimUITests/testSpikeAncestorCells
i175=594890C8-E1BE-4113-8856-6C37372144D7
TEST_RUNNER_ZS_CLAIM_INERT=1 TEST_RUNNER_ZS_CLAIM_ROUTE=R "$D/uilane.sh" "$W" "in-R-175" "$i175" -derivedDataPath "$D/dd-in-175" -test-iterations 2 "$T"
TEST_RUNNER_ZS_CLAIM_INERT=1 TEST_RUNNER_ZS_CLAIM_ROUTE=A "$D/uilane.sh" "$W" "in-A-175" "$i175" -derivedDataPath "$D/dd-in-175" -test-iterations 2 "$T"
for n in in-R-175 in-A-175; do
  f="$D/ui-$n.log"; full=$(grep -o 'full log: [^ ]*' "$f" | tail -1 | cut -d' ' -f3)
  echo "== $n $(grep -E 'Executed [0-9]+ tests' "$full" | tail -1 | sed 's/^[[:space:]]*//') $(tail -1 "$f")" >> "$out"
  grep -E "^Test Case .* failed \(|error: -\[" "$full" | cut -c1-260 >> "$out"
  grep -E "^CLAIM " "$full" >> "$out"
done
echo done >> "$out"
