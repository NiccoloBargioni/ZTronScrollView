#!/bin/bash
# ITEM131 measurement: pager diagonals (controls pager, nested pager pages 0 and 1), native and ZTron (849c4dc + probe).
S=/private/tmp/claude-501/s/640982767942/scratchpad
P=$S/logs/chain-m.progress; : > "$P"
id() { grep "^$1 " "$S/devices.txt" | cut -d' ' -f2; }
U=ZTronScrollViewDemoUITests
T=(-only-testing:$U/UIKitControlsUITests/testM131Velocities)
for t in $(grep -o 'func testM131P[0-9a-z]*' $S/wt-m/Demo/$U/UIKitControlsUITests.swift | cut -d' ' -f2); do T+=(-only-testing:$U/UIKitControlsUITests/$t); done
for t in $(grep -o 'func testM131N[0-9a-z]*' $S/wt-m/Demo/$U/NestedPagerUITests.swift | cut -d' ' -f2); do T+=(-only-testing:$U/NestedPagerUITests/$t); done
echo "tests ${#T[@]}" >> "$P"
lane() { "$S/uilane.sh" "$S/wt-m" "$1" "$(id $2)" "$S/dd-m" "${@:3}" "${T[@]}"; echo "$1 done $(date '+%T') $(tail -1 $S/logs/ui-$1.log)" >> "$P"; }
lane mN-27 27 --native
lane mZ-27 27
lane mN-175 175 --native
lane mZ-175 175
lane mN-185 185 --native
lane mN-265 265 --native
echo ALLDONE >> "$P"
