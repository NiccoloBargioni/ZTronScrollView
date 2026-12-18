#!/bin/bash
# ITEM132 measurement: the m132 rows, native then ZTron (default lane), 27.0, 17.5, 18.5, 26.5. Worktree wt-m = 849c4dc + the rows.
S=/private/tmp/claude-501/s/856592541423/scratchpad; R=$S/wt-m
P=$S/logs/chain-m.progress; : > "$P"
id() { grep "^$1 " "$S/devices.txt" | cut -d' ' -f2; }
U=ZTronScrollViewDemoUITests/UIKitControlsUITests
T=()
for r in V90 V56 V45 V34 V18 V9 V34m V34f V18f V56f H0 H34 H56 H72 H34f H56f N56 N34 P56 P34 C34 C56 C34f B45 B34 B18 B9 B34f B18f; do
  T+=(-only-testing:$U/testM132$r); done
for os in 27 175 185 265; do
  "$S/scripts/uilane.sh" "$R" "mN-$os" "$(id $os)" "$S/dd-m" --native "${T[@]}"; echo "mN-$os done $(date '+%T')" >> "$P"
  "$S/scripts/uilane.sh" "$R" "mZ-$os" "$(id $os)" "$S/dd-m" "${T[@]}"; echo "mZ-$os done $(date '+%T')" >> "$P"
done
echo ALLDONE >> "$P"
