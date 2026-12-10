#!/bin/bash
# tsan.sh <udid> <bundle> <label> <cfg> <scenario> [mtc]: the demo built with the Thread Sanitizer, one scenario; report lines to out/<label>.log
# mtc: also the Main Thread Checker (DYLD_INSERT_LIBRARIES of libMainThreadChecker through SIMCTL_CHILD_).
source "$(dirname "$0")/lib.sh"
u=$1; b=$2; label=$3; cfg=$4; sc=$5; mtc=$6
case $cfg in E) CF=() ;; A) CF=(-ZTronSpikeAsyncEngine 1) ;; APK) CF=(-ZTronSpikeAsyncEngine 1 -ZTronSpikeAsyncKeep 1 -ZTronSpikeAsyncKVO 1) ;; AK) CF=(-ZTronSpikeAsyncEngine 1 -ZTronSpikeAsyncKVO 1) ;; esac
COM=(-ZTronScreen seamlab -ZTronHeaderBehavior stretch -ZTronSeamHeaderText 1)
case $sc in
  pn) X=(-ZTronSpikePull 120 -ZTronSpikePullDur 1 -ZTronSpikePullHold 1); W=15 ;;
  pf) X=(-ZTronSpikePull 120 -ZTronSpikePullDur 0.3 -ZTronSpikePullHold 1); W=15 ;;
  fin) X=(-ZTronP2Steps 8,20,0.0166,3); W=15 ;;
  ref) X=(-ZTronSeamRefresh 2.5 -ZTronSpikePull 120 -ZTronSpikePullDur 0.5 -ZTronSpikePullHold 3); W=15 ;;
  app) X=(-ZTronSpikePull 120 -ZTronSpikePullDur 1 -ZTronSpikePullHold 4 -ZTronSpikeTextAppear 0.8); W=15 ;;
  tick) X=(-ZTronSpikePull 120 -ZTronSpikePullDur 1 -ZTronSpikePullHold 4 -ZTronSpikeTextTick 0.4); W=15 ;;
  mrp) X=(-ZTronSpikePull 120 -ZTronSpikePullDur 1 -ZTronSpikePullHold 4 -ZTronSeamStretchSwitch 3,0.5); W=15 ;;
  mrs) X=(-ZTronSpikePull 120 -ZTronSpikePullDur 1 -ZTronSpikePullHold 4 -ZTronSeamStretchContent size -ZTronSeamStretchSwitch 3,0.5); W=15 ;;
esac
export SIMCTL_CHILD_TSAN_OPTIONS="halt_on_error=0 report_signal_unsafe=0 second_deadlock_stack=1"
M=(); [ "$mtc" = mtc ] && export SIMCTL_CHILD_DYLD_INSERT_LIBRARIES=/Applications/Xcode.app/Contents/Developer/usr/lib/libMainThreadChecker.dylib
mkdir -p $G/out
xcrun simctl terminate $u $b >/dev/null 2>&1
xcrun simctl launch --console-pty --terminate-running-process $u $b "${COM[@]}" "${CF[@]}" "${X[@]}" -ZTronVerifyFrames 0.5,$((W-1)) -ZTronGapASummary ${SUMT:-5,9} $TX > $G/out/$label.log 2>&1 &
lp=$!
sleep $W
xcrun simctl terminate $u $b >/dev/null 2>&1; sleep 0.5; kill $lp 2>/dev/null; wait $lp 2>/dev/null
n=$(grep -ac "ThreadSanitizer" $G/out/$label.log); m=$(grep -aci "Main Thread Checker" $G/out/$label.log)
echo "$label cfg=$cfg sc=$sc tsanReports=$n mtcReports=$m $(grep -a '^VF SUMMARY' $G/out/$label.log | sed 's/VF SUMMARY //' | cut -c1-80) $(grep -a 'GAPA summary' $G/out/$label.log | sed 's/.*ASYNC/ASYNC/' | cut -c1-60)"
