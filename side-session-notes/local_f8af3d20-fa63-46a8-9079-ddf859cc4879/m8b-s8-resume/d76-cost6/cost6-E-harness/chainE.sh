#!/bin/bash
# cost6-E chainE.sh: after chain D: 17.5 reg a6 a8 a7 st a5, then item-53 row alone x3
source /private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-keen-lichterman-cfa1e6/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad/s8/d76-cost6/cost6-E/env.sh
while kill -0 15548 2>/dev/null; do sleep 20; done
BX=$BP.ed E4TOK=fast,restskip,tickcache,bridgewarm SECS="a6 a8 a7 st a5" bash $G/bin/reg.sh $U175 175b > $G/logs/reg-175b.out 2>&1
echo "reg175b done $(date +%T)"
for k in 1 2 3; do bash $G/bin/unit.sh alone175-$k $U175 $G/w "HeaderFittingContentTests/aResizeOpenedDuringARowsAnimationKeepsItsCurve(path:turn:)" > $G/logs/unit-alone175-$k.out 2>&1; done
echo "alone175 done $(date +%T)"
