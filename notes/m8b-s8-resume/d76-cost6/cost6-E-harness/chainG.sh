#!/bin/bash
# cost6-E chainG.sh: after chain F's alone runs, if its batch still waits for the cost lock: stop it, re-run A5 (17.5) x2, then the batch
source /private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-keen-lichterman-cfa1e6/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad/s8/d76-cost6/cost6-E/env.sh
export NB=$BP.ed EB=$BP.ed
until grep -q 'alone175 done' $G/logs/chainF.out; do sleep 10; done; sleep 5
if grep -q 'cost6-E' $G/../../cost.lock/owner 2>/dev/null; then echo "batch already running: no A5 re-run $(date +%T)"; exit 0; fi
for p in $(pgrep -P 53795); do pkill -TERM -P $p; kill $p; done; kill 53795; sleep 3
for k in 2 3; do BX=$BP.ed E4TOK=fast,restskip,tickcache,bridgewarm SECS="a5" bash $G/bin/reg.sh $U175 175-a5r$k > $G/logs/reg-175-a5r$k.out 2>&1; done
echo "a5 re-runs done $(date +%T)"
LANE=175D PAIRS="offK:E NT:E" bash $G/bin/plane.sh $U175 B1-175D 17 "n f L M" "NT offK E" > $G/logs/B1-175D.out 2>&1
echo "B1-175D done $(date +%T)"
