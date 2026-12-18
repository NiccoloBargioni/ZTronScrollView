#!/bin/bash
# ITEM131: the nine suites' one red (NestedPager settle race, red at the base too) alone, 3 iterations, on 27.0 and 18.5 (wt-v2).
S=/private/tmp/claude-501/s/640982767942/scratchpad
P=$S/logs/chain-r.progress; : > "$P"
id() { grep "^$1 " "$S/devices.txt" | cut -d' ' -f2; }
T=(-only-testing:ZTronScrollViewDemoUITests/NestedPagerUITests/testAutomaticVerticalListScrollsAndHorizontalPages -test-iterations 3)
lane() { local w=$1; shift; "$S/uilane.sh" "$w" "$@"; echo "$1 done $(date '+%T') $(tail -1 $S/logs/ui-$1.log)" >> "$P"; sleep 60; }
lane $S/wt-v2 r-27 "$(id 27)" $S/dd-v2 "${T[@]}"
lane $S/wt-v2 r-185 "$(id 185)" $S/dd-v2 "${T[@]}"
echo ALLDONE >> "$P"
