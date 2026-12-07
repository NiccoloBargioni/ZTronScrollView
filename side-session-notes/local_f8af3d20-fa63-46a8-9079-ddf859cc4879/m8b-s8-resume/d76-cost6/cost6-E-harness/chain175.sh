#!/bin/bash
# cost6-E chain175.sh <after-pid>: boot 17.5 (shut 27), install, B1-175D batch, hosted full175, reg rows (a1 a2 a4 x3 tags a6 a7 a8 st)
source /private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-keen-lichterman-cfa1e6/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad/s8/d76-cost6/cost6-E/env.sh
while kill -0 $1 2>/dev/null; do sleep 15; done
bootonly $U175; xcrun simctl install $U175 $G/apps/Ed.app; xcrun simctl install $U175 $G/apps/Er.app
xcrun simctl spawn $U175 defaults read com.apple.Accessibility ApplicationAccessibilityEnabled > $G/logs/a11y175.txt 2>&1
prog "booted 17.5 $U175 (27.0 shut down), Ed/Er installed"
export NB=$BP.ed EB=$BP.ed
LANE=175D PAIRS="offK:E NT:E" bash $G/bin/plane.sh $U175 B1-175D 17 "n f L M" "NT off offK E" > $G/logs/B1-175D.out 2>&1
echo "B1-175D done $(date +%T)"
bash $G/bin/unit.sh full175 $U175 $G/w > $G/logs/unit-full175.out 2>&1
echo "full175 done $(date +%T)"
BX=$BP.ed E4TOK=fast,restskip,tickcache,bridgewarm SECS="a4 a1 a2" bash $G/bin/reg.sh $U175 175 > $G/logs/reg-175.out 2>&1
for k in 2 3 4 5 6; do BX=$BP.ed E4TOK=fast,restskip,tickcache,bridgewarm SECS="a4" bash $G/bin/reg.sh $U175 175-a4r$k >> $G/logs/reg-175.out 2>&1; done
BX=$BP.ed E4TOK=fast,restskip,tickcache,bridgewarm SECS="a6 a8 a7 st a5" bash $G/bin/reg.sh $U175 175 >> $G/logs/reg-175.out 2>&1
echo "reg175 done $(date +%T)"
