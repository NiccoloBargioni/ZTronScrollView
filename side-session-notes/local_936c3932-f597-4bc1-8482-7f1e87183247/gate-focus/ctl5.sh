#!/bin/bash
# usage: ctl5.sh <udid> <ddname> <os-label> <gate>...   testControlsUsable x5 per variant
S=/private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-ecstatic-ramanujan-bd7af2/3841191a-d6c3-4d45-9d60-c646beb09b07/scratchpad
udid="$1"; ddn="$2"; os="$3"; shift 3
for g in "$@"; do
  ITERS=5 GATE=$g SHOW=0 $S/run.sh "ctl-$g-$os" preferred $udid $ddn PanUITests/testControlsUsable 2>&1
done
