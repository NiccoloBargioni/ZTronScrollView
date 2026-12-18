#!/bin/bash
# After the gate: the gate's red rows alone, 3 runs each, at the fix (wt-g, 28a527d) and at D118's base (wt-b, e7b69ed).
S=/private/tmp/claude-501/s/412111794035/scratchpad
P=$S/logs/chain-r.progress; : > "$P"
until grep -q ALLDONE "$S/logs/chain-g.progress" 2>/dev/null; do sleep 60; done
id() { grep "^$1 " "$S/devices.txt" | cut -d' ' -f2; }
ROWS=$(cat "$S/rerun-rows.txt" 2>/dev/null)
[ -z "$ROWS" ] && { echo "no rows" >> "$P"; echo ALLDONE >> "$P"; exit 0; }
T=(); for r in $ROWS; do T+=(-only-testing:ZTronScrollViewDemoUITests/$r); done
for os in 27 185; do
  for i in 1 2 3; do
    "$S/uilane.sh" "$S/wt-g" "rF-$os-$i" "$(id $os)" "$S/dd-g" "${T[@]}"; echo "rF-$os-$i done $(date '+%T')" >> "$P"
    "$S/uilane.sh" "$S/wt-b" "rB-$os-$i" "$(id $os)" "$S/dd-b" "${T[@]}"; echo "rB-$os-$i done $(date '+%T')" >> "$P"
  done
done
echo ALLDONE >> "$P"
