#!/bin/bash
# run.sh <udid> <bundle> <label> <waitsec> [launch args...]: launch the demo, wait, copy vf.log, print the console to logs/<label>.log
source "$(dirname "$0")/lib.sh"
u=$1; b=$2; label=$3; w=$4; shift 4
mkdir -p $G/out
xcrun simctl terminate $u $b >/dev/null 2>&1
D="$(xcrun simctl get_app_container $u $b data)"
rm -f "$D/tmp/vf.log" "$D/tmp/busy.log"
xcrun simctl launch --console-pty --terminate-running-process $u $b "$@" > $G/out/$label.log 2>&1 &
lp=$!
sleep $w
cp "$D/tmp/vf.log" $G/out/$label.vf 2>/dev/null
cp "$D/tmp/busy.log" $G/out/$label.busy 2>/dev/null
xcrun simctl terminate $u $b >/dev/null 2>&1; sleep 0.5; kill $lp 2>/dev/null; wait $lp 2>/dev/null
