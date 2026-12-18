#!/bin/bash
# ITEM132: the full unit suite at 957065c (wt-g) on 27.0, 17.5, 18.5, 26.5.
S=/private/tmp/claude-501/s/856592541423/scratchpad
P=$S/logs/chain-unit2.progress; : > "$P"
id() { grep "^$1 " "$S/devices.txt" | cut -d' ' -f2; }
for os in 27 175 185 265; do
  "$S/scripts/unitlane.sh" "$S/wt-g" "full3-$os" "$(id u$os)" "$S/dd-unitg"; echo "full3-$os done $(date '+%T') $(grep -E 'Test run with' $S/logs/unit-full3-$os.log | tail -1)" >> "$P"
done
echo ALLDONE >> "$P"
