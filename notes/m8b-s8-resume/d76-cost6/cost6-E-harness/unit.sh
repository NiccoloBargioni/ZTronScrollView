#!/bin/bash
# cost5-E unit.sh <label> <udid> <wtdir> [only-testing suites...]: hosted ZTronScrollViewTests under the unit lock (own derived data, no diagnostics).
source /private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-keen-lichterman-cfa1e6/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad/s8/d76-cost6/cost6-E/env.sh
label=$1; udid=$2; wt=$3; shift 3
out=$G/out/unit-$label; mkdir -p $out; HELD=""
cleanup() { if [ -n "$HELD" ]; then mine "$LUNIT" && rm -rf "$LUNIT"; prog "released unit lock ($label)"; HELD=""; fi; }
trap 'exit 130' INT TERM
OT=(); for x in "$@"; do OT+=("-only-testing:ZTronScrollViewTests/$x"); done
gate; lock "$LUNIT" "unit $label udid $udid"; HELD=1; trap cleanup EXIT; prog "took unit lock ($label, load $(load1))"
bootonly $udid
echo "start $(date +%T) load $(load1)" >> $out/loads.txt
(cd $wt && ZS_DEST="id=$udid" scripts/test.sh -derivedDataPath "$G/ddU-$(basename $wt)" -collect-test-diagnostics never -resultBundlePath "$out/r-$(date +%H%M%S).xcresult" "${OT[@]}") > "$out/test-$(date +%H%M%S).log" 2>&1 < /dev/null
echo "rc=$? $(date +%T) load $(load1)" >> $out/loads.txt
cleanup
