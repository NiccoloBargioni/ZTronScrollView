#!/bin/bash
# cap.sh <udid> <bundle> <label> <cfg> <pull pt> [extra args]: lossless PNG 3.4 s into a pull hold (pull at 1 s over 1 s, hold 3 s)
source "$(dirname "$0")/lib.sh"
u=$1; b=$2; label=$3; cfg=$4; pull=$5; shift 5
case $cfg in off) CF=(-ZTronForceRasterDensityOff 1) ;; E) CF=() ;; A) CF=(-ZTronSpikeAsyncEngine 1) ;; APK) CF=(-ZTronSpikeAsyncEngine 1 -ZTronSpikeAsyncKeep 1 -ZTronSpikeAsyncKVO 1) ;; esac
mkdir -p $G/cap
xcrun simctl terminate $u $b >/dev/null 2>&1
xcrun simctl launch --terminate-running-process $u $b -ZTronScreen seamlab -ZTronHeaderBehavior stretch -ZTronSeamHeaderText 1 "${CF[@]}" -ZTronSpikePull $pull -ZTronSpikePullDur 1 -ZTronSpikePullHold 3 "$@" > /dev/null
sleep 3.4
xcrun simctl io $u screenshot --type=png $G/cap/$label.png >/dev/null 2>&1
xcrun simctl terminate $u $b >/dev/null 2>&1
