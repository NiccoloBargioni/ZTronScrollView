#!/bin/bash
# SHEET-s4 resume driver: lanes one after another (each lane takes the machine-wide UI lock per config).
SP=/private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView/bbfce098-96ae-4e5a-a1bc-b2c7c5868285/scratchpad
cd "$SP" || exit 1
S=$(cat subset.txt)
N=testN1_navMediumTopDown,testN2_navLargeScrolledDown,testN3_navMediumTopUp
R=testR1_refreshableMediumTopDown,testR2_refreshableLargeTopDown,testA1_mediumTopDown
lane() { echo "LANE $1 begin $(date +%T)" >> results.txt; ./lane.sh "$@"; echo "LANE $1 end $(date +%T) rc=$?" >> results.txt; sleep 60; }
lane r185a F93037B3-616D-40AA-BE35-3FECC8233066 "proxy|||" "native|||"
lane r27e 897F9D8D-B10D-4D91-8E22-417A2B9D70AA "ours|||" "native|||$N" "proxy|||$N,testX3_popoverAtRest,$S" \
  "proxy|-ZTronSheetProxyRefresh||$R" "maskTop|||$S" "uikitPan|-ZTronSheetUKRel requireFail||$S"
lane r175e 7279872B-2799-489C-8D6F-03B4829B6737 "ours|||" "native|||$N" "proxy|||$N,testX3_popoverAtRest" \
  "proxy|-ZTronSheetProxyRefresh||$R" "maskTop|||$S" "uikitPan|-ZTronSheetUKRel requireFail||$S"
lane r185b F93037B3-616D-40AA-BE35-3FECC8233066 "ours|||" "ours||gesture|$S,testI1_pagerInlineSwipe,testP3_pagerInSheetScrolledDown" \
  "proxy|-ZTronSheetProxyRefresh||$R" "maskTop|||$S" "uikitPan|-ZTronSheetUKRel requireFail||$S"
lane r265 A1C587D6-9D5F-45CD-8013-69C39FE7DCB2 "proxy|||" "native|||" "ours|||"
lane r180 B9402E05-2202-46BE-841D-CEE5CFA422B6 "proxy|||" "native|||"
lane r186 C4BF18DC-8F0C-4315-83C1-8DEE20E43083 "proxy|||" "native|||"
echo "ALL DONE $(date +%T)" >> results.txt
