#!/bin/bash
# ITEM131 measurement, part 2: the native nested-pager rows on 27.0 (mN-27 ran them before the element-query fix).
S=/private/tmp/claude-501/s/640982767942/scratchpad
P=$S/logs/chain-m2.progress; : > "$P"
id() { grep "^$1 " "$S/devices.txt" | cut -d' ' -f2; }
U=ZTronScrollViewDemoUITests
T=()
for t in $(grep -o 'func testM131N[0-9a-z]*' $S/wt-m/Demo/$U/NestedPagerUITests.swift | cut -d' ' -f2); do T+=(-only-testing:$U/NestedPagerUITests/$t); done
echo "tests ${#T[@]}" >> "$P"
lane() { "$S/uilane.sh" "$S/wt-m" "$1" "$(id $2)" "$S/dd-m" "${@:3}" "${T[@]}"; echo "$1 done $(date '+%T') $(tail -1 $S/logs/ui-$1.log)" >> "$P"; }
lane mN2-27 27 --native
echo ALLDONE >> "$P"
