#!/bin/bash
# cost6-E chainA.sh: B2-27pD (NT off offK E, 17 reps + top-up), hosted full 27 on the final tree, B1-27fD (forced, NT off offK E)
source /private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-keen-lichterman-cfa1e6/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad/s8/d76-cost6/cost6-E/env.sh
export NB=$BP.ed EB=$BP.ed
LANE=27pD PAIRS="offK:E NT:E" bash $G/bin/plane.sh $U27 B2-27pD 17 "n f L M" "NT off offK E" > $G/logs/B2-27pD.out 2>&1
echo "B2 done $(date +%T)"
bash $G/bin/unit.sh full27 $U27 $G/w > $G/logs/unit-full27.out 2>&1
echo "full27 done $(date +%T)"
FORCED=1 LANE=27fD PAIRS="offK:E NT:E" bash $G/bin/plane.sh $U27 B1-27fD 17 "n f L M" "NT off offK E" > $G/logs/B1-27fD.out 2>&1
echo "B1-27fD done $(date +%T)"
