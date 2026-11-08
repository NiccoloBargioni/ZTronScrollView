#!/bin/bash
# SHEET-s5 run 4: pager tracking (P6-P8), the anchorless route hosted at the hit-tested view (full suite) on 17.5 / 27.0 / 18.5,
# the representable route on the new pager cases (27.0 / 18.5), then the rows.
SP=/private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-silly-poitras-7287e7/f86631f8-2852-46df-9381-f98a8fae0da3/scratchpad
cd "$SP" || exit 1
U175=7279872B-2799-489C-8D6F-03B4829B6737; U27=897F9D8D-B10D-4D91-8E22-417A2B9D70AA; U185=F93037B3-616D-40AA-BE35-3FECC8233066
P68=testP6_pagerInSheetLargeTopDown,testP7_pagerInSheetMediumTopDown,testP8_pagerInSheetMediumScrolledDown
P2=testP2_pagerInSheetMediumTopUp; P45=testP4_pagerInSheetMediumStripUp,testP5_pagerInSheetLargeStripDown
HIT="-ZTronSheetProxyRoute anchorless -ZTronSheetAXHost hit"
lane() { echo "LANE $1 begin $(date +%T)" >> results.txt; ./lane2.sh "$@"; echo "LANE $1 end $(date +%T) rc=$?" >> results.txt; }
./sync.sh >> results.txt
lane i10c $U175 "native|||$P68" "proxy|-ZTronSheetProxyRoute anchorless||$P2,$P68" "proxy|$HIT||"
lane ax27 $U27 "native|||$P45,$P68" "proxy|||$P2,$P45,$P68" "proxy|$HIT||"
lane ax185 $U185 "native|||$P45,$P68" "proxy|||$P2,$P45,$P68" "proxy|$HIT||"
echo "RUN4 ITEM10 DONE $(date +%T)" >> results.txt
./rows.sh rows175 $U175
./rows.sh rows27 $U27
./rows.sh rows185 $U185
echo "RUN4 DONE $(date +%T)" >> results.txt
