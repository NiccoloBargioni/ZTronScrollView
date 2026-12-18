#!/bin/bash
# ITEM131 measurement, part 3: native 18.5 and 26.5 (the base ZTron lanes on 17.5 skipped: 27.0's base readouts suffice).
S=/private/tmp/claude-501/s/640982767942/scratchpad
P=$S/logs/chain-m3.progress; : > "$P"
id() { grep "^$1 " "$S/devices.txt" | cut -d' ' -f2; }
U=ZTronScrollViewDemoUITests
T=(-only-testing:$U/UIKitControlsUITests/testM131Velocities)
for t in $(grep -o 'func testM131P[0-9a-z]*' $S/wt-m/Demo/$U/UIKitControlsUITests.swift | cut -d' ' -f2); do T+=(-only-testing:$U/UIKitControlsUITests/$t); done
for t in $(grep -o 'func testM131N[0-9a-z]*' $S/wt-m/Demo/$U/NestedPagerUITests.swift | cut -d' ' -f2); do T+=(-only-testing:$U/NestedPagerUITests/$t); done
echo "tests ${#T[@]}" >> "$P"
lane() { "$S/uilane.sh" "$S/wt-m" "$1" "$(id $2)" "$S/dd-m" "${@:3}" "${T[@]}"; echo "$1 done $(date '+%T') $(tail -1 $S/logs/ui-$1.log)" >> "$P"; }
lane mN-185 185 --native
lane mN-265 265 --native
echo ALLDONE >> "$P"
