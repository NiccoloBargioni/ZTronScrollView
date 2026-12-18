#!/bin/bash
# ITEM132 measurement round 2 (native only): the off-axis cutoff of one-axis views, a vertical inner, 2D at 600, a flick.
S=/private/tmp/claude-501/s/856592541423/scratchpad; R=$S/wt-m2
P=$S/logs/chain-m2.progress; : > "$P"
id() { grep "^$1 " "$S/devices.txt" | cut -d' ' -f2; }
U=ZTronScrollViewDemoUITests/UIKitControlsUITests
T=()
for r in W60 W62 W65 W67 W70 W75 W80 W65m G60 G62 G65 G67 G70 VN34 VN56 VN18 B18m B34m V9flick; do T+=(-only-testing:$U/testM132$r); done
for os in 27 265 175 185; do
  "$S/scripts/uilane.sh" "$R" "m2N-$os" "$(id $os)" "$S/dd-m2" --native "${T[@]}"; echo "m2N-$os done $(date '+%T')" >> "$P"
done
echo ALLDONE >> "$P"
