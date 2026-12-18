#!/bin/bash
# ITEM132: the full unit suite at the fixed snapshot (wt-u) on 17.5, 18.5, 26.5 (27.0 ran: 1295 / 1295).
S=/private/tmp/claude-501/s/856592541423/scratchpad
P=$S/logs/chain-unit.progress; : > "$P"
id() { grep "^$1 " "$S/devices.txt" | cut -d' ' -f2; }
for os in 175 185 265; do
  "$S/scripts/unitlane.sh" "$S/wt-u" "full2-$os" "$(id u$os)" "$S/dd-unitu"; echo "full2-$os done $(date '+%T') $(grep -E 'Test run with' $S/logs/unit-full2-$os.log | tail -1)" >> "$P"
done
echo ALLDONE >> "$P"
