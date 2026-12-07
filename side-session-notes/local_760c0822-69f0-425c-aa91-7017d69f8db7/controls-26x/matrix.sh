#!/bin/bash
# usage: matrix.sh <tag> <test-target> <label:udid>...   runs preferred (ddA) and forced (ddB) of each OS in parallel, one OS after the other
SP=/private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-competent-engelbart-ce0375/37cb43c2-d4c2-4e6b-94d0-75b8f5e3dbc4/scratchpad
tag="$1"; target="$2"; shift 2
for t in "$@"; do
  label=${t%%:*}; udid=${t##*:}
  for i in 1 2 3 4 5 6 7 8; do l=$(uptime | sed 's/.*load averages: //' | awk '{print int($1)}'); [ "$l" -lt 200 ] && break; sleep 15; done
  $SP/lane.sh "$tag$label" "$udid" ddA preferred $target > "$SP/out/lane-$tag$label-pref.txt" 2>&1 &
  sleep 4
  $SP/lane.sh "$tag$label" "$udid" ddB forced $target > "$SP/out/lane-$tag$label-forced.txt" 2>&1 &
  wait
done
echo MATRIXDONE | tee -a $SP/results.txt
