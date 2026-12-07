#!/bin/bash
# d100-ui2 diagnostic UI lane: diaglane.sh <label> <runtime> <devtype> <forced 0|1> <outdir> <worktree> <derived data> <only-testing...>
# As uilane3.sh (UI lane lock, private d100- device, XARGS before the tests), from a scratch worktree; before the device
# is deleted the demo's tmp/diag.log (the -ZTronDiag body-run log) is copied to <outdir>/<label>.diag.log.
source "/Users/admin/Library/Application Support/Claude/side-session-notes/local_f8af3d20-fa63-46a8-9079-ddf859cc4879/m8b-s8-resume/d100/bin2/lib.sh"
label="$1"; rt="$2"; dt="$3"; forced="$4"; out="$5"; wt="$6"; DD="$7"; shift 7
mkdir -p "$out"; log="$out/$label.log"; st="$out/$label.status"; : > "$st"
udid=""
cleanup() {
  if [ -n "$udid" ]; then
    D="$(xcrun simctl get_app_container "$udid" dev.ztron.ZTronScrollViewDemo data 2>/dev/null)"
    [ -n "$D" ] && [ -f "$D/tmp/diag.log" ] && cp "$D/tmp/diag.log" "$out/$label.diag.log"
  fi
  rmdev "$udid"; droplocks; echo "RELEASED $(date +%T)" >> "$st"
}
trap cleanup EXIT
trap 'exit 130' INT TERM
echo "WAITLOCK $(date +%T)" >> "$st"
takelock "$LUI" "ui lane $label (scratch diagnostics)"
echo "LOCKED $(date +%T) load $(load1)" >> "$st"
read -r udid appearance < <(mkdev "d100-$label" "$dt" "$rt")
[ -n "$udid" ] || { echo "ABORT create" >> "$st"; exit 4; }
echo "DEVICE $udid appearance $appearance" >> "$st"
args=(); for t in "$@"; do args+=("-only-testing:$t"); done
f=""; [ "$forced" = "1" ] && f="--forced"
gate "$udid"
cd "$wt" || exit 5
scripts/test-demo-ui.sh "id=$udid" $f -derivedDataPath "$DD" -collect-test-diagnostics never ${XARGS:-} "${args[@]}" > "$log" 2>&1
echo "RC $? $(date +%T) load $(load1) sha $(git -C "$wt" rev-parse --short HEAD)+scratch" >> "$st"
full=$(grep -o 'full log: .*' "$log" | tail -1 | sed 's/full log: //')
[ -n "$full" ] && [ -f "$full" ] && mv "$full" "$out/$label.full.log"
grep -aE "Test Case .*(passed|failed)|Executed|error:|Restarting|SHORT " "$out/$label.full.log" > "$out/$label.summary" 2>/dev/null
echo DONE >> "$st"
