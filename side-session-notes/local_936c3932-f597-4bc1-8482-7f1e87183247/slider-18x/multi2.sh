#!/bin/bash
# usage: multi2.sh <wt> <dd> <mode> <test> <label:baseudid>...  -- clone per runtime, run <test> ITERS=2, delete the clone
SP=/private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-nifty-dubinsky-277c66/c09224b1-dfc7-4493-9d2b-64c2ae10a05b/scratchpad
wt="$1"; dd="$2"; mode="$3"; test="$4"; shift 4
for t in "$@"; do
  label=${t%%:*}; base=${t##*:}
  c=$(xcrun simctl clone "$base" "s18-$label-m2") || { echo "clone failed $label"; continue; }
  ITERS=${ITERS:-2} $SP/expwt.sh "$wt" "m2-$label-${test##*/}-$mode" "$c" "$dd" "$mode" "$test"
  xcrun simctl shutdown "$c" 2>/dev/null; xcrun simctl delete "$c"
done
echo MULTI2DONE
