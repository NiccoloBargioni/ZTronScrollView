#!/bin/bash
# asy.sh <udid> <bundle> <tag> <cfg off|E|A|AK> [extra args]: seam lab 12 s pull, 4 s main-thread sample; AsyncRenderer threads + renderOnMainThread / busy main samples
source "$(dirname "$0")/lib.sh"
u=$1; b=$2; T=$3; cfg=$4; shift 4
case $cfg in off) CF=(-ZTronForceRasterDensityOff 1) ;; E) CF=() ;; A) CF=(-ZTronSpikeAsyncEngine 1) ;; AK) CF=(-ZTronSpikeAsyncEngine 1 -ZTronSpikeAsyncKVO 1) ;; esac
O=$G/out/sample; mkdir -p $O
pid=$(xcrun simctl launch --terminate-running-process $u $b -ZTronScreen seamlab -ZTronHeaderBehavior stretch -ZTronSeamHeaderText 1 -ZTronVerifyPara 1 "${CF[@]}" -ZTronSpikePull 360 -ZTronSpikePullDur 12 -ZTronSpikePullHold 1 "$@" | awk '{print $NF}')
sleep 2.5; sample $pid 4 1 -mayDie -file $O/$T.txt >/dev/null 2>&1; xcrun simctl terminate $u $b
a=$(grep -c 'Thread_.*AsyncRenderer' $O/$T.txt); m=$(awk '/Thread_/{n++} n==1' $O/$T.txt | grep 'renderOnMainThread' | head -1 | sed 's/^[ +!:|]*//' | awk '{print $1}')
idle=$(awk '/Thread_/{n++} n==1' $O/$T.txt | grep -m1 'mach_msg2_trap' | sed 's/^[ +!:|]*//' | awk '{print $1}'); tot=$(awk '/Thread_/{n++} n==1' $O/$T.txt | grep -m1 'Thread_' | awk '{print $1}')
echo "$T cfg=$cfg async=$a mainRender=${m:-0} mainBusy=$((tot - ${idle:-0}))/$tot load=$(sysctl -n vm.loadavg | awk '{print $2}')"
