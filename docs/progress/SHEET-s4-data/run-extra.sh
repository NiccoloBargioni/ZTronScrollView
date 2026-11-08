#!/bin/bash
# SHEET-s4 follow-up: 17.5 pager detents with the proxy's pan left in place / on the window; B3 flick repeats on 18.0 and 18.6.
SP=/private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView/bbfce098-96ae-4e5a-a1bc-b2c7c5868285/scratchpad
cd "$SP" || exit 1
P=testP1_pagerInSheetSwipe,testP2_pagerInSheetMediumTopUp
lane() { echo "LANE $1 begin $(date +%T)" >> results.txt; ./lane.sh "$@"; echo "LANE $1 end $(date +%T) rc=$?" >> results.txt; sleep 60; }
lane r175x 7279872B-2799-489C-8D6F-03B4829B6737 "proxy|-ZTronSheetProxyHost self||$P" "proxy|-ZTronSheetProxyHost window||$P" "uikitPan|-ZTronSheetUKRel requireFail||testP2_pagerInSheetMediumTopUp"
XARGS="-test-iterations 3" lane r180x B9402E05-2202-46BE-841D-CEE5CFA422B6 "native|||testB3_largeScrolledFlickDown" "proxy|||testB3_largeScrolledFlickDown"
XARGS="-test-iterations 3" lane r186x C4BF18DC-8F0C-4315-83C1-8DEE20E43083 "native|||testB3_largeScrolledFlickDown" "proxy|||testB3_largeScrolledFlickDown"
echo "EXTRA DONE $(date +%T)" >> results.txt
