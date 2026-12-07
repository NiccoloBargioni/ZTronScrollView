#!/bin/bash
# usage: rev-run.sh <worktree> <tag> <suite>   reviewer hosted probe on the private 27.0 clone
F="/Users/admin/Library/Application Support/Claude/side-session-notes/local_f8af3d20-fa63-46a8-9079-ddf859cc4879/m8b-s8-resume/d76-fold"
source "$F/rev-sims.env"
wt=$1; tag=$2; suite=$3; out="$F/rev-$tag"; mkdir -p "$out"
avail=$(df -g / | tail -1 | awk '{print $4}'); [ "$avail" -lt 8 ] && { echo "disk $avail GB" > "$out/ABORT"; exit 3; }
cd "$wt" || exit 1
export ZS_SCHEME=ZTronScrollView
ZS_DEST="platform=iOS Simulator,id=$REV27" scripts/test.sh -derivedDataPath "$F/dd-rev" "-only-testing:ZTronScrollViewTests/$suite" > "$out/h27.txt" 2>&1
echo "rc=$?" >> "$out/h27.txt"
xcrun simctl shutdown "$REV27" >/dev/null 2>&1
touch "$out/DONE"
