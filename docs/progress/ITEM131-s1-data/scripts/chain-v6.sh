#!/bin/bash
# ITEM131 gate, rest: the nine suites on 26.5 (wt-v2 = 686311d, the final rows), then the post-fix sweep with the probe on 27.0.
S=/private/tmp/claude-501/s/640982767942/scratchpad
P=$S/logs/chain-v6.progress; : > "$P"
id() { grep "^$1 " "$S/devices.txt" | cut -d' ' -f2; }
U=ZTronScrollViewDemoUITests
NINE=(); for s in UIKitControls MixedTopology NestedPager Pager Pan ButtonDrag UIKitPan Header ControlClaim; do NINE+=(-only-testing:$U/${s}UITests); done
SWEEP=(-only-testing:$U/UIKitControlsUITests/testM131Velocities)
for t in $(grep -o 'func testM131P[0-9a-z]*' $S/wt-f/Demo/$U/UIKitControlsUITests.swift | cut -d' ' -f2); do SWEEP+=(-only-testing:$U/UIKitControlsUITests/$t); done
for t in $(grep -o 'func testM131N[0-9a-z]*' $S/wt-f/Demo/$U/NestedPagerUITests.swift | cut -d' ' -f2); do SWEEP+=(-only-testing:$U/NestedPagerUITests/$t); done
lane() { local w=$1; shift; "$S/uilane.sh" "$w" "$@"; echo "$1 done $(date '+%T') $(tail -1 $S/logs/ui-$1.log)" >> "$P"; sleep 60; }
lane $S/wt-v2 g9-265 "$(id 265)" $S/dd-v2 "${NINE[@]}"
lane $S/wt-f mF-27 "$(id 27)" $S/dd-f "${SWEEP[@]}"
echo ALLDONE >> "$P"
