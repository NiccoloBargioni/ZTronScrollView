#!/bin/bash
# usage: fx.sh <worktree> <tag> <lanes: 27|175|27,175> <suite|ALL> [suite...]   build + hosted suites on private clones
F="/Users/admin/Library/Application Support/Claude/side-session-notes/local_f8af3d20-fa63-46a8-9079-ddf859cc4879/m8b-s8-resume/d76-fold"
source "$F/fix-sims.env"
wt=$1; tag=$2; lanes=$3; shift 3
args=(); for s in "$@"; do if [ "$s" = ALL ]; then :; else args+=("-only-testing:ZTronScrollViewTests/$s"); fi; done
out="$F/$tag"; mkdir -p "$out"; rm -f "$out/DONE"
avail=$(df -g / | tail -1 | awk '{print $4}'); [ "$avail" -lt 8 ] && { echo "disk $avail GB" > "$out/ABORT"; touch "$out/DONE"; exit 3; }
cd "$wt" || exit 1
export ZS_SCHEME=ZTronScrollView
for name in ${lanes//,/ }; do
  id=$S27; [ "$name" = 175 ] && id=$S175
  avail=$(df -g / | tail -1 | awk '{print $4}'); [ "$avail" -lt 8 ] && { echo "disk $avail GB" > "$out/ABORT"; break; }
  uptime > "$out/load$name.txt"
  ZS_DEST="platform=iOS Simulator,id=$id" scripts/test.sh -derivedDataPath "$F/dd-fix" "${args[@]}" > "$out/h$name.txt" 2>&1
  echo "rc=$?" >> "$out/h$name.txt"
  uptime >> "$out/load$name.txt"
  xcrun simctl shutdown "$id" >/dev/null 2>&1
done
touch "$out/DONE"
