G=/private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-keen-lichterman-cfa1e6/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad/s8/d76-cost6/cost6-E
NOTES="/Users/admin/Library/Application Support/Claude/side-session-notes/local_f8af3d20-fa63-46a8-9079-ddf859cc4879/m8b-s8-resume/d76-cost6"
S8=/private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-keen-lichterman-cfa1e6/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad/s8
MAIN=/Users/admin/Documents/ZTronScrollView/.claude/worktrees/keen-lichterman-cfa1e6
LU="/Users/admin/Documents/ZTronScrollView/.git/ztron-ui-lane.lock"
LS=$S8/seam.lock; LUNIT=$S8/unit.lock; LC=$S8/cost.lock
BP=dev.ztron.ZTronScrollViewDemo.s6e
prog() { echo "cost6-E $(date '+%F %T') $*" >> "$NOTES/PROGRESS.md"; }
load1() { sysctl -n vm.loadavg | awk '{print $2}'; }
gate() { until [ $(ps -A | wc -l) -lt 3300 ] && [ $(sysctl -n vm.loadavg | awk '{print int($2)}') -lt ${GATE_LOAD:-300} ] && [ $(df -g /private/tmp | tail -1 | awk '{print $4}') -ge 8 ]; do sleep 60; done; }
COM=(-ZTronHeaderBehavior stretch -ZTronSeamHeaderText 1)
DES=(-ZTronSpikeRaster exact -ZTronSpikeRasterBound outer -ZTronSpikeRasterForeign allviewsf -ZTronVerifyDesignRules 1)
FIX2=("${DES[@]}" -ZTronVerifyDesignGravity 0 -ZTronVerifyPlatWatch 2 -ZTronVerifyPlatNeedsDisplay 1 -ZTronVerifyPlatSkipImageCSF 1)
ALL=("${FIX2[@]}" -ZTronGapA repE -ZTronGapCRestoreNil 1 -ZTronGapCWarm 2)
KF=(-ZTronCostFast 1 -ZTronCostLazyDebug 1 -ZTronCostNoFade 1)
P2=(-ZTronP2Gate 2 -ZTronP2RB raise)
E3=(-ZTronE3 gate,objckvo)
E4=(-ZTronE4 fast,restskip,tickcache,bridgewarm)
HOLD=(-ZTronSeamHold 1 -ZTronSeamHoldProbe 0)
[ -f $G/sims.env ] && source $G/sims.env
lock() { local L="$1" what="$2"; until mkdir "$L" 2>/dev/null; do sleep 75; done; printf 'cost6-E %s\nstart %s\npid %s\n' "$what" "$(date '+%F %T')" "$$" > "$L/owner"; }
mine() { [ "$(sed -n 3p "$1/owner" 2>/dev/null)" = "pid $$" ]; }
devlock() { until mkdir $G/dev.lock 2>/dev/null; do sleep 1; done; }
devunlock() { rmdir $G/dev.lock 2>/dev/null; }
bootonly() { local u=$1; for o in $U175 $U27; do [ "$o" != "$u" ] && xcrun simctl shutdown $o >/dev/null 2>&1; done; gate; xcrun simctl boot $u >/dev/null 2>&1; xcrun simctl bootstatus $u -b >/dev/null 2>&1; xcrun simctl ui $u appearance light; xcrun simctl spawn $u defaults write com.apple.Accessibility ApplicationAccessibilityEnabled -bool false >/dev/null 2>&1; }
