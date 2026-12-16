#!/bin/bash
# run99.sh <udid> <tag> <launch flags...>: one launch, no XCUI; prints the ZT99 lines of this launch
SCR=/private/tmp/claude-501/s/777179534631/scratchpad
id=$1; tag=$2; shift 2
t0=$(date '+%Y-%m-%d %H:%M:%S')
xcrun simctl launch --terminate-running-process "$id" dev.ztron.ZTronScrollViewDemo -ZTronScreen sheet -ZTronSheetAutoPresent "$@" >/dev/null 2>&1 || { echo "launch failed"; exit 1; }
sleep 9
xcrun simctl spawn "$id" log show --start "$t0" --predicate 'eventMessage CONTAINS "ZT99"' --style compact 2>/dev/null | sed -n 's/^.*ZT99 //p' > "$SCR/log99-$tag.txt"
echo "##### $tag: $* ($(wc -l < "$SCR/log99-$tag.txt" | tr -d ' ') lines)"
