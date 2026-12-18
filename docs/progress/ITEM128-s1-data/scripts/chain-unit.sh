#!/bin/bash
# ITEM128-s1: the full unit suite on 4 OSes (unit clones), one at a time, beside the UI lanes.
S=/private/tmp/claude-501/s/412111794035/scratchpad; R=/Users/admin/Documents/ZTronScrollView/.claude/worktrees/distracted-hofstadter-30bf67
P=$S/logs/chain-unit.progress; : > "$P"
id() { grep "^$1 " "$S/devices-unit.txt" | cut -d' ' -f2; }
for os in 27 175 265 185; do
  "$S/unitlane.sh" "$R" "full-$os" "$(id $os)" "$S/dd-unit"; echo "full-$os done $(date '+%T') $(tail -1 $S/logs/unit-full-$os.log)" >> "$P"
done
echo ALLDONE >> "$P"
