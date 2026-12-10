#!/bin/bash
# usage: ui.sh <tag> <lane...>   lanes: 27 | 175 | 27f ; holds the machine-wide UI lane lock for the whole run
F="/Users/admin/Library/Application Support/Claude/side-session-notes/local_f8af3d20-fa63-46a8-9079-ddf859cc4879/m8b-s8-resume/d76-fold"
R=${ZS_REPO:-/Users/admin/Documents/ZTronScrollView/.claude/worktrees/keen-lichterman-cfa1e6}
source "$F/fold-sims.env"
tag=$1; shift
out="$F/$tag"; mkdir -p "$out"
LOCK="$(git -C "$R" rev-parse --path-format=absolute --git-common-dir)/ztron-ui-lane.lock"
until mkdir "$LOCK" 2>/dev/null; do
  echo "$(date '+%T') lock held: $(cat "$LOCK/owner" 2>/dev/null)" >> "$out/lockwait.txt"; /bin/sleep 30
done
echo "d76-fold builder (keen-lichterman-cfa1e6) pid $$ $(date '+%F %T')" > "$LOCK/owner"
trap 'rm -rf "$LOCK"' EXIT
SUITES=(-only-testing:ZTronScrollViewDemoUITests/InteractionGateUITests -only-testing:ZTronScrollViewDemoUITests/HeaderUITests
        -only-testing:ZTronScrollViewDemoUITests/PanUITests -only-testing:ZTronScrollViewDemoUITests/ContentOverlayUITests)
[ -n "$ZS_UI_SUITES" ] && SUITES=($ZS_UI_SUITES)
cd "$R"
for lane in "$@"; do
  case $lane in 27) id=$S27; fl=();; 175) id=$S175; fl=();; 27f) id=$S27; fl=(--forced);; esac
  while [ "$(ps -A | wc -l)" -ge 3300 ]; do /bin/sleep 30; done
  avail=$(df -g / | tail -1 | awk '{print $4}'); [ "$avail" -lt 8 ] && { echo "disk $avail GB" > "$out/ABORT"; exit 3; }
  echo "$(date '+%T') lane $lane start procs $(ps -A | wc -l) load $(uptime | sed 's/.*averages: //')" >> "$out/lanes.txt"
  scripts/test-demo-ui.sh "platform=iOS Simulator,id=$id" "${fl[@]}" -derivedDataPath "$F/${ZS_DD:-dd-ui}" "${SUITES[@]}" > "$out/u$lane.txt" 2>&1
  echo "rc=$?" >> "$out/u$lane.txt"
  echo "$(date '+%T') lane $lane end" >> "$out/lanes.txt"
  xcrun simctl shutdown "$id" >/dev/null 2>&1; /bin/sleep 20
done
touch "$out/DONE"
