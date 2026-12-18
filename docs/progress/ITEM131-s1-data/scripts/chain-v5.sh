#!/bin/bash
# ITEM131: the post-fix sweep with the probe (wt-f) on 18.5 first (ZTron's medium 34° row scrolled the page there: which sample
# did it decide on?), then 27.0; the nine suites on 26.5 wait for the diagnosis.
S=/private/tmp/claude-501/s/640982767942/scratchpad
P=$S/logs/chain-v5.progress; : > "$P"
id() { grep "^$1 " "$S/devices.txt" | cut -d' ' -f2; }
U=ZTronScrollViewDemoUITests
SWEEP=(-only-testing:$U/UIKitControlsUITests/testM131Velocities)
for t in $(grep -o 'func testM131P[0-9a-z]*' $S/wt-f/Demo/$U/UIKitControlsUITests.swift | cut -d' ' -f2); do SWEEP+=(-only-testing:$U/UIKitControlsUITests/$t); done
for t in $(grep -o 'func testM131N[0-9a-z]*' $S/wt-f/Demo/$U/NestedPagerUITests.swift | cut -d' ' -f2); do SWEEP+=(-only-testing:$U/NestedPagerUITests/$t); done
lane() { local w=$1; shift; "$S/uilane.sh" "$w" "$@"; echo "$1 done $(date '+%T') $(tail -1 $S/logs/ui-$1.log)" >> "$P"; sleep 60; }
lane $S/wt-f mF-185 "$(id 185)" $S/dd-f "${SWEEP[@]}"
echo ALLDONE >> "$P"
