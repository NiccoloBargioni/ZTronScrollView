#!/bin/bash
# bat.sh <lane> <udid> <bundle> "<cfgs>" "<scenarios>" [forced]: scenario battery; results/<lane>.txt gets one block per scenario x cfg.
source "$(dirname "$0")/lib.sh"
lane=$1; u=$2; b=$3; cfgs=$4; scns=$5; forced=$6
mkdir -p $G/res $G/out
R=$G/res/$lane.txt
COM=(-ZTronScreen seamlab -ZTronHeaderBehavior stretch -ZTronSeamHeaderText 1)
FF=(); [ "$forced" = forced ] && FF=(-ZTronForceAllFallbacks)
run() { # label wait vf args...
  local label=$1 w=$2 vf=$3; shift 3
  bin/run.sh $u $b $label $w "${COM[@]}" "${FF[@]}" "${CF[@]}" -ZTronVerifyFrames $vf -ZTronGapASummary $SUMT "$@"
  {
    echo "--- $lane $label ($(date +%T) load $(sysctl -n vm.loadavg | awk '{print $2}'))"
    python3 -I bin/stale.py $G/out/$label.vf
    grep -a "^VF SUMMARY" $G/out/$label.log
    grep -a "S2COUNT" $G/out/$label.log | sed 's/S2COUNT //' | cut -c1-260
    grep -a "GAPA summary" $G/out/$label.log | sed 's/.*ASYNC/ASYNC/' | tail -1 | cut -c1-300
  } >> $R
}
for sc in $scns; do
  for cfg in $cfgs; do
    case $cfg in off) CF=(-ZTronForceRasterDensityOff 1) ;; E) CF=() ;; A) CF=(-ZTronSpikeAsyncEngine 1) ;; AK) CF=(-ZTronSpikeAsyncEngine 1 -ZTronSpikeAsyncKVO 1) ;; AR) CF=(-ZTronSpikeAsyncEngine 1 -ZTronSpikeAsyncRecorded 1) ;;
      AP) CF=(-ZTronSpikeAsyncEngine 1 -ZTronSpikeAsyncKeep 1) ;;
      APK) CF=(-ZTronSpikeAsyncEngine 1 -ZTronSpikeAsyncKeep 1 -ZTronSpikeAsyncKVO 1) ;; esac
    L=$lane-$sc-$cfg
    CNT=(-ZTronS2Counters 0.8,2.5,4.5,7)
    case $sc in
      pn)  SUMT=2.6,7; run $L 8.5 0.5,7 "${CNT[@]}" -ZTronSpikePull 120 -ZTronSpikePullDur 1 -ZTronSpikePullHold 1 ;;
      pf)  SUMT=2.6,6; run $L 8 0.5,6.5 "${CNT[@]}" -ZTronSpikePull 120 -ZTronSpikePullDur 0.3 -ZTronSpikePullHold 1 ;;
      pL)  SUMT=5.6,9; run $L 11.5 3.5,10 "${CNT[@]}" -ZTronSpikePull 120 -ZTronSpikePullDur 1 -ZTronSpikePullHold 1 -ZTronSpikePullDelay 4 ;;
      pM)  SUMT=5.6,8; run $L 10.5 3.5,9 "${CNT[@]}" -ZTronSpikePull 120 -ZTronSpikePullDur 0.3 -ZTronSpikePullHold 1 -ZTronSpikePullDelay 4 ;;
      p25) SUMT=2.6,7; run $L 8.5 0.5,7 "${CNT[@]}" -ZTronSpikePull 360 -ZTronSpikePullDur 1 -ZTronSpikePullHold 1 ;;
      fin) SUMT=3,6.5; run $L 8 1,7 "${CNT[@]}" -ZTronP2Steps 8,20,0.0166,3 ;;
      ref) SUMT=3,7; run $L 9 0.5,8 "${CNT[@]}" -ZTronSeamRefresh 2.5 -ZTronSpikePull 120 -ZTronSpikePullDur 0.5 -ZTronSpikePullHold 3 ;;
      app) SUMT=3,7; run $L 9 0.5,8 "${CNT[@]}" -ZTronSpikePull 120 -ZTronSpikePullDur 1 -ZTronSpikePullHold 4 -ZTronSpikeTextAppear 0.8 ;;
      tick) SUMT=3,7; run $L 9 0.5,8 "${CNT[@]}" -ZTronSpikePull 120 -ZTronSpikePullDur 1 -ZTronSpikePullHold 4 -ZTronSpikeTextTick 0.4 ;;
      mrp) SUMT=3,7; run $L 9 0.5,8 "${CNT[@]}" -ZTronSpikePull 120 -ZTronSpikePullDur 1 -ZTronSpikePullHold 4 -ZTronSeamStretchSwitch 3,0.5 ;;
      mrs) SUMT=3,7; run $L 9 0.5,8 "${CNT[@]}" -ZTronSpikePull 120 -ZTronSpikePullDur 1 -ZTronSpikePullHold 4 -ZTronSeamStretchContent size -ZTronSeamStretchSwitch 3,0.5 ;;
      rest) SUMT=2,6; run $L 8 0.5,7 "${CNT[@]}" ;;
    esac
  done
done
