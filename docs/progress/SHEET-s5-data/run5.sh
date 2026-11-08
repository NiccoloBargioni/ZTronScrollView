#!/bin/bash
# SHEET-s5 17.5 follow-ups after run4: controls with the proxy cancelling, Q2 with the popped-scroller harness, Z1 alone,
# the nested proxy tree (tree / tree0), the occlusion mark that does not claim the touch (press2).
SP=/private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-silly-poitras-7287e7/f86631f8-2852-46df-9381-f98a8fae0da3/scratchpad
cd "$SP" || exit 1
while pgrep -f "scratchpad/run4.sh" >/dev/null; do sleep 20; done
U175=7279872B-2799-489C-8D6F-03B4829B6737
label=f175; px=""; . ./rows-cfgs.sh
lane() { echo "LANE $1 begin $(date +%T)" >> results.txt; ./lane2.sh "$@"; echo "LANE $1 end $(date +%T) rc=$?" >> results.txt; }
./sync.sh >> results.txt
lane f175 $U175 \
  "proxy|-ZTronSheetProxyCancel||$K,$R/testQ2_pushThenEdgeBack" \
  "native|||$R/testQ2_pushThenEdgeBack" \
  "proxy|||$R/testQ2_pushThenEdgeBack,$R/testZ1_pinch" \
  "proxy|-ZTronSheetNest zz -ZTronSheetNestTree tree||$G" \
  "proxy|-ZTronSheetNest zz -ZTronSheetNestTree tree0||$G" \
  "proxy|-ZTronSheetOcclusion press2||$O,$OCC"
echo "RUN5 DONE $(date +%T)" >> results.txt
exit 0
