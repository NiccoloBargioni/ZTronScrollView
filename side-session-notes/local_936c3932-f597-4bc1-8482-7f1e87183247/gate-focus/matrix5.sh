#!/bin/bash
# usage: matrix5.sh <udid> <ddname> <os-label> <gate>:<panmode> ...   (the catch / in-flight / lock set)
S=/private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-ecstatic-ramanujan-bd7af2/3841191a-d6c3-4d45-9d60-c646beb09b07/scratchpad
udid="$1"; ddn="$2"; os="$3"; shift 3
for gp in "$@"; do
  g=${gp%%:*}; pm=${gp##*:}; [ "$pm" = "-" ] && pm=""
  GATE=$g PANMODE=$pm SHOW=14 $S/run.sh "$g-${pm:-def}-$os" preferred $udid $ddn PanUITests/testZZCatchFromGapDoesNotFireButton PanUITests/testCatchDuringDecelerationDoesNotFireButton PanUITests/testPanStartingOnButtonScrollsWithoutFiring PanUITests/testZZTapOnUIKitControlsDuringResizeAnimationIsBlocked PanUITests/testControlsUsable PanUITests/testButtonTapFires 2>&1 | grep -v "^PAN \|^CTL slider"
done
