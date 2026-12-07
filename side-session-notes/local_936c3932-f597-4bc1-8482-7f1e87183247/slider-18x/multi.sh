#!/bin/bash
# usage: multi.sh <mode> <label:baseudid>...   (slider step on several runtimes; clone, run ITERS=2 with diag, copy diag, delete clone)
SP=/private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-nifty-dubinsky-277c66/c09224b1-dfc7-4493-9d2b-64c2ae10a05b/scratchpad
mode="$1"; shift
for t in "$@"; do
  label=${t%%:*}; base=${t##*:}
  c=$(xcrun simctl clone "$base" "s18-$label-$mode") || { echo "clone failed $label"; continue; }
  rm -f $SP/diag.log
  TEST_RUNNER_ZS_DIAG=1 ZS_DIAG=1 ITERS=2 $SP/exp.sh "m-$label-$mode" "$c" $SP/dd185 "$mode"
  cp $SP/diag.log "$SP/diagm-$label-$mode.log" 2>/dev/null
  xcrun simctl shutdown "$c" 2>/dev/null; xcrun simctl delete "$c"
done
echo MULTIDONE
