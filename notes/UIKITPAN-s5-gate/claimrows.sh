#!/bin/bash
# usage: claimrows.sh <worktree> <tag>   ControlClaimUITests (all, once) + the 30° row x3 on 17.5 then 18.5, each under the lock.
# Writes claimrows-<tag>.txt: per run the executed line, failures and the CLAIM lines.
D="$(cd "$(dirname "$0")" && pwd)"; W=$1; tag=$2; out="$D/claimrows-$tag.txt"; : > "$out"
for lane in "175 594890C8-E1BE-4113-8856-6C37372144D7" "185 3C0C5B20-9428-48CF-B4BC-2C43A80110ED"; do
  set -- $lane; os=$1; id=$2; dd="$D/dd-cr-$os"
  "$D/uilane.sh" "$W" "cr-all-$tag-$os" "$id" -derivedDataPath "$dd" -only-testing:ZTronScrollViewDemoUITests/ControlClaimUITests
  "$D/uilane.sh" "$W" "cr-d30-$tag-$os" "$id" -derivedDataPath "$dd" -test-iterations 3 \
    -only-testing:ZTronScrollViewDemoUITests/ControlClaimUITests/testPageSlider30DegreeDrag
  for n in cr-all cr-d30; do
    f="$D/ui-$n-$tag-$os.log"; full=$(grep -o 'full log: [^ ]*' "$f" | tail -1 | cut -d' ' -f3)
    echo "== $n-$os $(grep -E 'Executed [0-9]+ tests' "$full" | tail -1 | sed 's/^[[:space:]]*//') $(tail -1 "$f")" >> "$out"
    grep -E "^Test Case .* failed \(|error: -\[" "$full" | cut -c1-300 >> "$out"
    grep -o "CLAIM .*" "$full" >> "$out"
  done
done
echo done >> "$out"
