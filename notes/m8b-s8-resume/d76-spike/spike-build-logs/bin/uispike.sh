#!/bin/bash
# uispike.sh <lane> <udid> <forced|pref> <cfgs...>: SpikeAsyncUITests.testFingerPulls under the machine-wide UI lock, one run per cfg.
source "$(dirname "$0")/lib.sh"
lane=$1; u=$2; mode=$3; shift 3
export WROOT=$G/wui
takelock "$LUI" "$lane"
trap droplocks EXIT
cd "$WROOT" || exit 1
dd=$G/dd-ui
FF=(); [ "$mode" = forced ] && FF=(--forced)
BID=dev.ztron.ZTronScrollViewDemo
for cfg in "$@"; do
  case $cfg in off) CF="-ZTronForceRasterDensityOff 1" ;; E) CF="" ;; A) CF="-ZTronSpikeAsyncEngine 1" ;; APK) CF="-ZTronSpikeAsyncEngine 1 -ZTronSpikeAsyncKeep 1 -ZTronSpikeAsyncKVO 1" ;; esac
  gate $u
  D="$(xcrun simctl get_app_container $u $BID data 2>/dev/null)"; [ -n "$D" ] && rm -f "$D/tmp/vf.log" "$D/tmp/gapa-ax.log"
  export TEST_RUNNER_ZS_SEAM_ARGS="$CF -ZTronVerifyFrames 0.5,24 -ZTronGapASummary 8,15,22 -ZTronGapADumpFile 1"
  scripts/test-demo-ui.sh "platform=iOS Simulator,id=$u" "${FF[@]}" -derivedDataPath "$dd" -only-testing:ZTronScrollViewDemoUITests/SpikeAsyncUITests > $G/logs/ui-$lane-$cfg.txt 2>&1
  D="$(xcrun simctl get_app_container $u $BID data 2>/dev/null)"
  cp "$D/tmp/vf.log" $G/out/ui-$lane-$cfg.vf 2>/dev/null; cp "$D/tmp/gapa-ax.log" $G/out/ui-$lane-$cfg.gapa 2>/dev/null
  echo "$lane $cfg rc done $(date +%T)" >> $G/res/ui.txt
done
