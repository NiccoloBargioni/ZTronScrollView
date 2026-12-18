#!/bin/bash
# ITEM128-s1: ChromeLeafTests' per-frame test, branch (R) vs base (wt-base), interleaved, 27.0 and 26.5 unit clones.
S=/private/tmp/claude-501/s/412111794035/scratchpad; R=/Users/admin/Documents/ZTronScrollView/.claude/worktrees/distracted-hofstadter-30bf67
P=$S/logs/chain-chrome.progress; : > "$P"
id() { grep "^$1 " "$S/devices-unit.txt" | cut -d' ' -f2; }
T=-only-testing:ZTronScrollViewTests/ChromeLeafTests
for i in 1 2 3; do
  for os in 27 265; do
    "$S/unitlane.sh" "$R" "chr-r-$os-$i" "$(id $os)" "$S/dd-unit" $T; echo "chr-r-$os-$i $(grep -E 'Test run with' $S/logs/unit-chr-r-$os-$i.log | head -1)" >> "$P"
    "$S/unitlane.sh" "$S/wt-base" "chr-b-$os-$i" "$(id $os)" "$S/dd-unit-base" $T; echo "chr-b-$os-$i $(grep -E 'Test run with' $S/logs/unit-chr-b-$os-$i.log | head -1)" >> "$P"
  done
done
echo ALLDONE >> "$P"
