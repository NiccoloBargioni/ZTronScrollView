#!/bin/bash
# d100-rest-expanded UI lane: uilane2.sh <label> <runtime e.g. iOS-27-0> <devtype e.g. iPhone-18-Pro> <forced 0|1> <outdir> <only-testing...>
# SEAM=1: takes the seam lock before the UI lock. Takes the ONE machine-wide UI lane lock, creates a private d100- device
# (booted, light), runs scripts/test-demo-ui.sh, deletes the device, releases the locks (trap on EXIT INT TERM).
source "/Users/admin/Library/Application Support/Claude/side-session-notes/local_f8af3d20-fa63-46a8-9079-ddf859cc4879/m8b-s8-resume/d100/rex-bin/lib.sh"
label="$1"; rt="$2"; dt="$3"; forced="$4"; out="$5"; shift 5
DD="${DDUI:-$G/dd-ui}"
mkdir -p "$out"; log="$out/$label.log"; st="$out/$label.status"; : > "$st"
udid=""
cleanup() { rmdev "$udid"; droplocks; echo "RELEASED $(date +%T)" >> "$st"; }
trap cleanup EXIT
trap 'exit 130' INT TERM
echo "WAITLOCK $(date +%T)" >> "$st"
[ "${SEAM:-0}" = 1 ] && takelock "$LSEAM" "seam lane $label"
takelock "$LUI" "ui lane $label (d100-fitting-scroll)"
echo "LOCKED $(date +%T) load $(load1)" >> "$st"
read -r udid appearance < <(mkdev "d100r2-rex-$label" "$dt" "$rt")
[ -n "$udid" ] || { echo "ABORT create" >> "$st"; exit 4; }
echo "DEVICE $udid appearance $appearance" >> "$st"
args=(); for t in "$@"; do args+=("-only-testing:$t"); done
f=""; [ "$forced" = "1" ] && f="--forced"
xcrun simctl status_bar "$udid" override --time 9:41 --batteryState charged --batteryLevel 100 --cellularBars 4 --wifiBars 3 >/dev/null 2>&1
gate "$udid"
cd "${TREE:-$W}" || exit 5
TEST_RUNNER_ZS_SHOT_DIR="${SHOT:-}" ZS_SHOT_DIR="${SHOT:-}" scripts/test-demo-ui.sh "id=$udid" $f -derivedDataPath "$DD" -collect-test-diagnostics never ${XARGS:-} "${args[@]}" > "$log" 2>&1
echo "RC $? $(date +%T) load $(load1) sha $(git -C "$W" rev-parse --short HEAD)" >> "$st"
full=$(grep -o 'full log: .*' "$log" | tail -1 | sed 's/full log: //')
[ -n "$full" ] && [ -f "$full" ] && mv "$full" "$out/$label.full.log"
grep -aE "Test Case .*(passed|failed)|Executed|error:|Restarting|SHORT " "$out/$label.full.log" > "$out/$label.summary" 2>/dev/null
echo DONE >> "$st"
