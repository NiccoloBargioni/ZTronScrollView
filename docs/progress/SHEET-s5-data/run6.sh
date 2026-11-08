#!/bin/bash
# SHEET-s5 more 17.5 follow-ups after run5: where ours starts the scaling header, our refresher with UIKit's control kept.
SP=/private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-silly-poitras-7287e7/f86631f8-2852-46df-9381-f98a8fae0da3/scratchpad
cd "$SP" || exit 1
while pgrep -f "scratchpad/run[45].sh" >/dev/null; do sleep 20; done
U175=7279872B-2799-489C-8D6F-03B4829B6737
label=f175b; px=""; . ./rows-cfgs.sh
lane() { echo "LANE $1 begin $(date +%T)" >> results.txt; ./lane2.sh "$@"; echo "LANE $1 end $(date +%T) rc=$?" >> results.txt; }
./sync.sh >> results.txt
lane f175b $U175 \
  "ours|||$H" \
  "proxy|-ZTronSheetProxyRefresh -ZTronSheetOurRefresher -ZTronSheetRefresherKeep||$REF,testA1_mediumTopDown"
echo "RUN6 DONE $(date +%T)" >> results.txt
exit 0
