#!/bin/bash
# SHEET-s5 after run7: our refresher with UIKit's control kept and the inset written only while idle, on 27.0, 18.5 and 17.5.
SP=/private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-silly-poitras-7287e7/f86631f8-2852-46df-9381-f98a8fae0da3/scratchpad
cd "$SP" || exit 1
while pgrep -f "scratchpad/run[4567].sh" >/dev/null; do sleep 20; done
U175=7279872B-2799-489C-8D6F-03B4829B6737; U27=897F9D8D-B10D-4D91-8E22-417A2B9D70AA; U185=F93037B3-616D-40AA-BE35-3FECC8233066
REF=testR1_refreshableMediumTopDown,testR2_refreshableLargeTopDown,testA1_mediumTopDown
C="proxy|-ZTronSheetProxyRefresh -ZTronSheetOurRefresher -ZTronSheetRefresherKeep -ZTronSheetIdleInset||$REF"
lane() { echo "LANE $1 begin $(date +%T)" >> results.txt; ./lane2.sh "$@"; echo "LANE $1 end $(date +%T) rc=$?" >> results.txt; }
./sync.sh >> results.txt
lane i27 $U27 "$C"
lane i185 $U185 "$C"
lane i175 $U175 "$C"
echo "RUN8 DONE $(date +%T)" >> results.txt
exit 0
