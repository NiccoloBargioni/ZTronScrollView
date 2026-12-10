#!/bin/bash
# hosted.sh <label> <tree> <udid> <dd> <test args...>: unit lock, gate, scripts/test.sh on the private device; full log kept under $G/out/hosted/<label>.log
source "/Users/admin/Library/Application Support/Claude/side-session-notes/local_f8af3d20-fa63-46a8-9079-ddf859cc4879/m8b-s8-resume/d100/cost69/bin/lib.sh"
label=$1; tree=$2; udid=$3; dd=$4; shift 4
mkdir -p $G/out/hosted
trap 'droplocks' EXIT
gate "$udid"
takelock "$LUNIT" "hosted $label"; prog "lock taken unit.lock ($label) load $(load1)"
gate "$udid"
( cd "$tree" && ZS_DEST="platform=iOS Simulator,id=$udid" scripts/test.sh -derivedDataPath "$dd" "$@" ) > $G/out/hosted/$label.out 2>&1
rc=$?
full=$(grep -a -o 'full log: .*' $G/out/hosted/$label.out | tail -1 | sed 's/full log: //'); [ -n "$full" ] && [ -f "$full" ] && cp "$full" $G/out/hosted/$label.full.log
prog "hosted $label (rc $rc): $(grep -a 'Test run with\|Executed [0-9]* test' $G/out/hosted/$label.out | tail -1)"
droplocks; prog "lock released unit.lock ($label)"
exit $rc
