#!/bin/bash
# S0 verification (PICKER-default-on.md §5 S0): usage chain-s0.sh <commit> "<space-separated wheel test names>" "<absorbing test names>"
# 1. native baseline lane, wheel rows, 17.5 / 18.5 / 26.5 / 27.0 (the oracle: pick 2, date 2026-05-15, y = ox = oy = 0)
# 2. default lane, the whole UIKitControlsUITests, the same 4 OSes (0 unexpected failures)
# 3. sabotage: the decline broken on purpose (PanCoordinator.pickerAbsorbs returns false), absorbing rows on 18.5: they must fail
# Runs from detached worktrees (wt-s0, wt-sab) so the session's worktree stays free for the next builder. UI lanes one at a time
# under the machine-wide lock (uilane.sh).
S=/private/tmp/claude-501/s/817649778206/scratchpad/p4
R=/Users/admin/Documents/ZTronScrollView
C=$1; WHEELS=($2); ABSORB=($3)
P=$S/logs/chain-s0.progress; : > "$P"
id() { grep "^$1 " "$S/devices-ui.txt" | cut -d' ' -f2; }
only() { local out=(); for t in "$@"; do out+=("-only-testing:ZTronScrollViewDemoUITests/UIKitControlsUITests/$t"); done; echo "${out[@]}"; }

git -C "$R" worktree add --detach "$S/wt-s0" "$C" >> "$P" 2>&1 || { echo "wt-s0 failed" >> "$P"; exit 1; }
git -C "$R" worktree add --detach "$S/wt-sab" "$C" >> "$P" 2>&1 || { echo "wt-sab failed" >> "$P"; exit 1; }
F=$S/wt-sab/Sources/ZTronScrollView/Gesture/PanCoordinator.swift
perl -0pi -e 's/(    private func pickerAbsorbs\(_ incoming: PanEvent\) -> Bool \{\n)/$1        if ProcessInfo.processInfo.environment["ZS_NEVER_SET"] == nil { return false } \/\/ S0 SABOTAGE, never committed\n/' "$F"
grep -c "S0 SABOTAGE" "$F" >> "$P"

for os in 175 185 265 27; do
  "$S/uilane.sh" "$S/wt-s0" "s0n-$os" "$(id $os)" "$S/dd-s0" --native $(only "${WHEELS[@]}")
  echo "s0n-$os done $(date '+%T')" >> "$P"
done
for os in 175 185 265 27; do
  "$S/uilane.sh" "$S/wt-s0" "s0d-$os" "$(id $os)" "$S/dd-s0" -only-testing:ZTronScrollViewDemoUITests/UIKitControlsUITests
  echo "s0d-$os done $(date '+%T')" >> "$P"
done
"$S/uilane.sh" "$S/wt-sab" "s0sab-185" "$(id 185)" "$S/dd-sab" $(only "${ABSORB[@]}")
echo "s0sab-185 done $(date '+%T')" >> "$P"
echo ALLDONE >> "$P"
