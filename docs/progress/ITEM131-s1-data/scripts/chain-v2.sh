#!/bin/bash
# ITEM131 verification (wt-v2 = 0c01d14): the new diagonal rows native and ZTron, then the nine suites (default lane) on 4 OSes,
# then the post-fix sweep (wt-f = 4cdec56 + the measurement probe) on 27.0 and 17.5.
S=/private/tmp/claude-501/s/640982767942/scratchpad
P=$S/logs/chain-v2.progress; : > "$P"
id() { grep "^$1 " "$S/devices.txt" | cut -d' ' -f2; }
U=ZTronScrollViewDemoUITests
ROWS=()
for t in testWheelsPagerFillerDiagonalSlow34Pages testWheelsPagerFillerDiagonalSlow55Scrolls testWheelsPagerFillerDiagonalMedium34Pages \
         testWheelsPagerFillerDiagonalMedium40Scrolls testWheelsPagerFillerDiagonalFast40Scrolls testWheelsPagerFillerDiagonalFast25; do
  ROWS+=(-only-testing:$U/UIKitControlsUITests/$t); done
for t in testDiagonalSlow34OnTheListPages testDiagonalSlow55OnTheListScrolls testDiagonalFast40OnTheListScrolls \
         testDiagonalSlow50OnTheFittedZoomerPages; do ROWS+=(-only-testing:$U/NestedPagerUITests/$t); done
NINE=(); for s in UIKitControls MixedTopology NestedPager Pager Pan ButtonDrag UIKitPan Header ControlClaim; do NINE+=(-only-testing:$U/${s}UITests); done
SWEEP=(-only-testing:$U/UIKitControlsUITests/testM131Velocities)
for t in $(grep -o 'func testM131P[0-9a-z]*' $S/wt-f/Demo/$U/UIKitControlsUITests.swift | cut -d' ' -f2); do SWEEP+=(-only-testing:$U/UIKitControlsUITests/$t); done
for t in $(grep -o 'func testM131N[0-9a-z]*' $S/wt-f/Demo/$U/NestedPagerUITests.swift | cut -d' ' -f2); do SWEEP+=(-only-testing:$U/NestedPagerUITests/$t); done
echo "rows ${#ROWS[@]} nine ${#NINE[@]} sweep ${#SWEEP[@]}" >> "$P"
lane() { local w=$1; shift; "$S/uilane.sh" "$w" "$@"; echo "$1 done $(date '+%T') $(tail -1 $S/logs/ui-$1.log)" >> "$P"; }
lane $S/wt-v2 vN-27 "$(id 27)" $S/dd-v2 --native "${ROWS[@]}"
lane $S/wt-v2 vZ-27 "$(id 27)" $S/dd-v2 "${ROWS[@]}"
lane $S/wt-v2 vN-175 "$(id 175)" $S/dd-v2 --native "${ROWS[@]}"
lane $S/wt-v2 vZ-175 "$(id 175)" $S/dd-v2 "${ROWS[@]}"
lane $S/wt-v2 vN-185 "$(id 185)" $S/dd-v2 --native "${ROWS[@]}"
lane $S/wt-v2 vN-265 "$(id 265)" $S/dd-v2 --native "${ROWS[@]}"
for os in 27 175 185 265; do lane $S/wt-v2 g9-$os "$(id $os)" $S/dd-v2 "${NINE[@]}"; done
lane $S/wt-f mF-27 "$(id 27)" $S/dd-f "${SWEEP[@]}"
lane $S/wt-f mF-175 "$(id 175)" $S/dd-f "${SWEEP[@]}"
echo ALLDONE >> "$P"
