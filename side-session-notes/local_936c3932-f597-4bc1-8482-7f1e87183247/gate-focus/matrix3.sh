#!/bin/bash
# usage: matrix3.sh <udid> <ddname> <os-label> <gate>:<panmode> ...   (panmode "-" = default)
S=/private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-ecstatic-ramanujan-bd7af2/3841191a-d6c3-4d45-9d60-c646beb09b07/scratchpad
udid="$1"; ddn="$2"; os="$3"; shift 3
for gp in "$@"; do
  g=${gp%%:*}; pm=${gp##*:}; [ "$pm" = "-" ] && pm=""
  GATE=$g PANMODE=$pm SHOW=14 $S/run.sh "$g-${pm:-def}-$os" preferred $udid $ddn PanUITests/testZZTapOnUIKitControlsDuringResizeAnimationIsBlocked PanUITests/testCatchDuringDecelerationDoesNotFireButton PanUITests/testPanStartingOnButtonScrollsWithoutFiring PanUITests/testButtonTapFires PanUITests/testControlsUsable PanUITests/testVerticalDragOnSliderScrolls PanUITests/testZZDragWhileFocusedKeepsKeyboard PanUITests/testZZFlingWhileFocusedKeepsKeyboard PanUITests/testZZAnimatedScrollWhileFocusedKeepsKeyboard 2>&1 | grep -v "^PAN \|^CTL slider"
done
