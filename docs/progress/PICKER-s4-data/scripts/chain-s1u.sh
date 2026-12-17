#!/bin/bash
# S1 verification, unit part: the whole unit scheme (ZTronScrollView) on 17.5 / 27.0 / 18.5 / 26.5, sequential, from wt-s1
# (created by chain-s1.sh; waits for it), derived data dd-s1u. Unit lanes take no UI lock (one unit lane beside one UI lane).
S=/private/tmp/claude-501/s/817649778206/scratchpad/p4
P=$S/logs/chain-s1u.progress; : > "$P"
id() { grep "^$1 " "$S/devices.txt" | cut -d' ' -f2; }
until [ -d "$S/wt-s1/Sources" ]; do sleep 10; done
for os in 175 27 185 265; do
  "$S/unitlane.sh" "$S/wt-s1" "s1u-$os" "$(id $os)" "$S/dd-s1u"; echo "s1u-$os done $(date '+%T')" >> "$P"
done
echo ALLDONE >> "$P"
