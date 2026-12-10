#!/bin/bash
# cost5-E ui.sh <label> <udid> <wtdir> <only-testing...>: demo UI tests under the machine-wide UI lock; waits UIWAIT minutes (default 1) then gives up (rc 3).
source /private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-keen-lichterman-cfa1e6/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad/s8/d76-cost6/cost6-E/env.sh
label=$1; udid=$2; wt=$3; shift 3; OT=(); for x in "$@"; do OT+=("-only-testing:$x"); done
out=$G/out/ui-$label; mkdir -p $out; HELD=""
cleanup() { if [ -n "$HELD" ]; then mine "$LU" && rm -rf "$LU"; prog "released UI lock ($label)"; HELD=""; fi; }
trap 'exit 130' INT TERM
gate; w=0; until mkdir "$LU" 2>/dev/null; do w=$((w+1)); [ $w -gt ${UIWAIT:-1} ] && { echo "UI lock busy $(date +%T): $(head -1 $LU/owner 2>/dev/null)" >> $out/skips.txt; exit 3; }; sleep 60; done
printf "cost5-E ui %s udid %s\nstart %s\npid %s\n" "$label" "$udid" "$(date '+%F %T')" "$$" > "$LU/owner"; HELD=1; trap cleanup EXIT; prog "took UI lock ($label, load $(load1))"
bootonly $udid
echo "start $(date +%T) load $(load1)" >> $out/loads.txt
(cd $wt && scripts/test-demo-ui.sh "platform=iOS Simulator,id=$udid" -derivedDataPath "$G/ddUI-$(basename $wt)" "${OT[@]}" -collect-test-diagnostics never) > $out/test-$(date +%H%M%S).log 2>&1 < /dev/null
echo "rc=$? $(date +%T) load $(load1)" >> $out/loads.txt
cleanup
