#!/bin/bash
# usage: hosted.sh <tag> <suite> [suite...]   (build + hosted suites on 27.0 then 17.5, private clones)
F="/Users/admin/Library/Application Support/Claude/side-session-notes/local_f8af3d20-fa63-46a8-9079-ddf859cc4879/m8b-s8-resume/d76-fold"
R=/Users/admin/Documents/ZTronScrollView/.claude/worktrees/keen-lichterman-cfa1e6
source "$F/fold-sims.env"
tag=$1; shift
args=(); for s in "$@"; do if [ "$s" = ALL ]; then args+=("-only-testing:ZTronScrollViewTests"); else args+=("-only-testing:ZTronScrollViewTests/$s"); fi; done
out="$F/$tag"; mkdir -p "$out"
avail=$(df -g / | tail -1 | awk '{print $4}'); [ "$avail" -lt 8 ] && { echo "disk $avail GB" > "$out/ABORT"; exit 3; }
cd "$R"
export ZS_SCHEME=ZTronScrollView
scripts/build.sh -derivedDataPath "$F/dd-host" > "$out/build.txt" 2>&1; echo "build rc=$?" >> "$out/build.txt"
for lane in 27:$S27 175:$S175; do
  name=${lane%%:*}; id=${lane#*:}
  avail=$(df -g / | tail -1 | awk '{print $4}'); [ "$avail" -lt 8 ] && { echo "disk $avail GB" > "$out/ABORT"; exit 3; }
  ZS_DEST="platform=iOS Simulator,id=$id" scripts/test.sh -derivedDataPath "$F/dd-host" "${args[@]}" > "$out/h$name.txt" 2>&1
  echo "rc=$?" >> "$out/h$name.txt"
  xcrun simctl shutdown "$id" >/dev/null 2>&1
done
touch "$out/DONE"
