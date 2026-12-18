#!/bin/bash
# ITEM130 gate: the full unit suite on 4 OSes (unit simulators), one at a time, beside the UI lanes, on wt-g.
S=/private/tmp/claude-501/s/412111794035/scratchpad; R=$S/wt-g
P=$S/logs/chain-unit.progress; : > "$P"
id() { grep "^$1 " "$S/devices.txt" | cut -d' ' -f2; }
for os in 27 175 265 185; do
  "$S/unitlane.sh" "$R" "full-$os" "$(id u$os)" "$S/dd-unit"; f=$(grep -o 'full log: .*' $S/logs/unit-full-$os.log | tail -1 | sed 's/full log: //'); echo "full-$os done $(date '+%T') $(tail -1 $S/logs/unit-full-$os.log) $(grep -E 'Test run with' $f | tail -1)" >> "$P"
done
echo ALLDONE >> "$P"
