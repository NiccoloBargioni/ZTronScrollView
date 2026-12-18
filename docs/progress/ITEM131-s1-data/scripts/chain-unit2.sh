#!/bin/bash
# ITEM131: the full unit suite on 4 OSes (niced, private unit simulators, one at a time), from wt-v2 (d1e3f5f).
S=/private/tmp/claude-501/s/640982767942/scratchpad
P=$S/logs/chain-unit2.progress; : > "$P"
id() { grep "^$1 " "$S/devices.txt" | cut -d' ' -f2; }
for os in 27 175 185 265; do
  "$S/unitlane.sh" "$S/wt-v2" "final-$os" "$(id u$os)" "$S/dd-uv2"
  echo "final-$os done $(date '+%T') $(tail -1 $S/logs/unit-final-$os.log)" >> "$P"
done
echo ALLDONE >> "$P"
