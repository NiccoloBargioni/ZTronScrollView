#!/bin/bash
# usage: [DDP=ddA DDF=ddB] matrix.sh <tag> <label:udid>...   whole demo UI suite, preferred (DDP) and forced (DDF) of each OS in parallel, one OS after the other, tree $SP/wtm
SP=/private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-sharp-banach-dadf23/e38f44ae-2249-4580-846c-96f5c5be9943/scratchpad
tag="$1"; shift
for t in "$@"; do
  label=${t%%:*}; udid=${t##*:}
  WT=$SP/wtm $SP/lane.sh "$tag$label" "$udid" "${DDP:-ddA}" preferred > "$SP/out/lane-$tag$label-pref.txt" 2>&1 &
  sleep 5
  WT=$SP/wtm $SP/lane.sh "$tag$label" "$udid" "${DDF:-ddB}" forced > "$SP/out/lane-$tag$label-forced.txt" 2>&1 &
  wait
done
echo MATRIX-$tag-DONE >> $SP/results.txt
