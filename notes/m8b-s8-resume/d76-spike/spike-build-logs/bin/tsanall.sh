#!/bin/bash
# tsanall.sh <lane> <udid> <bundle> <forced|pref>: every scenario x {A, APK} under the Thread Sanitizer + Main Thread Checker
source "$(dirname "$0")/lib.sh"
lane=$1; u=$2; b=$3; mode=$4
for sc in pn pf fin ref app tick mrp mrs; do for cfg in A APK; do
  TX=""; [ "$mode" = forced ] && TX="-ZTronForceAllFallbacks"
  TX="$TX" bin/tsan.sh $u $b ts-$lane-$sc-$cfg $cfg $sc mtc >> $G/res/tsan-$lane.txt
done; done
