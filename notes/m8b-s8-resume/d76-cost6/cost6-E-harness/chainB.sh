#!/bin/bash
# cost6-E chainB.sh <unit-pid>: after hosted full27: P2 release diagnostic (trace + P2 log, f, 2 reps), B1-27fD, then the 17.5 chain
source /private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-keen-lichterman-cfa1e6/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad/s8/d76-cost6/cost6-E/env.sh
while kill -0 $1 2>/dev/null; do sleep 15; done
echo "full27 done $(date +%T)"
bash $G/bin/unit.sh alone27 $U27 $G/w "HeaderFittingContentTests/aFollowingHeaderGrowsAndShrinksWithItsContent(path:change:)" > $G/logs/unit-alone27.out 2>&1
echo "alone27 done $(date +%T)"
export NB=$BP.ed EB=$BP.ed
bash $G/bin/tb.sh $U27 T2-27pD 2 "f M" "E" -ZTronP2Log 1 > $G/logs/T2-27pD.out 2>&1
echo "T2 done $(date +%T)"
FORCED=1 LANE=27fD PAIRS="offK:E NT:E" bash $G/bin/plane.sh $U27 B1-27fD 17 "n f L M" "NT off offK E" > $G/logs/B1-27fD.out 2>&1
echo "B1-27fD done $(date +%T)"
bash $G/bin/chain175.sh 999999 > $G/logs/chain175.out 2>&1
echo "chain175 done $(date +%T)"
