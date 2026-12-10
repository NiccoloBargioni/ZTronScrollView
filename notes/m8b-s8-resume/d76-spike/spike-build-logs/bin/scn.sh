#!/bin/bash
# scn.sh <udid> <bundle> <label> <speed n|f|L|M> <cfg off|E|A|AK> [extra args...]: one animated pull cycle with the frame checker; prints the summary lines.
source "$(dirname "$0")/lib.sh"
u=$1; b=$2; label=$3; sp=$4; cfg=$5; shift 5
COM=(-ZTronScreen seamlab -ZTronHeaderBehavior stretch -ZTronSeamHeaderText 1)
case $sp in
  n) PA=(-ZTronSpikePullDur 1 -ZTronSpikePullHold 1 -ZTronSpikePullDelay 1); VFA=0.5,4.5; W=6.5 ;;
  f) PA=(-ZTronSpikePullDur 0.3 -ZTronSpikePullHold 1 -ZTronSpikePullDelay 1); VFA=0.5,3.5; W=5 ;;
  L) PA=(-ZTronSpikePullDur 1 -ZTronSpikePullHold 1 -ZTronSpikePullDelay 4); VFA=3.5,7.5; W=9 ;;
  M) PA=(-ZTronSpikePullDur 0.3 -ZTronSpikePullHold 1 -ZTronSpikePullDelay 4); VFA=3.5,6.5; W=8 ;;
esac
case $cfg in
  off) CF=(-ZTronForceRasterDensityOff 1) ;;
  E) CF=() ;;
  A) CF=(-ZTronSpikeAsyncEngine 1) ;;
  AK) CF=(-ZTronSpikeAsyncEngine 1 -ZTronSpikeAsyncKVO 1) ;;
esac
bin/run.sh $u $b $label $W "${COM[@]}" "${CF[@]}" -ZTronSpikePull ${PULL:-120} "${PA[@]}" -ZTronVerifyFrames $VFA -ZTronGapASummary ${SUMT:-3,$(python3 -c "print($W-0.5)")} "$@"
grep -a "^VF SUMMARY" $G/out/$label.log
grep -a "GAPA summary" $G/out/$label.log | sed 's/.*ASYNC/ASYNC/' | tail -1 | cut -c1-330
