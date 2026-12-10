#!/bin/bash
# cost6-E chain27.sh: after the hosted 27 run (pid $1): X6 (boundary-slot attribution), then B2-27pD (decisive 27.0 p D batch; cfgs from $CF27)
source /private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-keen-lichterman-cfa1e6/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad/s8/d76-cost6/cost6-E/env.sh
while kill -0 $1 2>/dev/null; do sleep 15; done
export NB=$BP.ed EB=$BP.ed LANE=27pD
bash $G/bin/plane.sh $U27 X6-27pD 6 "n f M" "offK E Ebs Eb0" > $G/logs/X6-27pD.out 2>&1
echo "X6 done $(date +%T)"
