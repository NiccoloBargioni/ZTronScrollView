#!/bin/bash
# hold.sh [max seconds]: keeps the machine-wide demo UI lane lock for a run driven by hand (noax.sh), so that no lane of
# this kit and no other session's UI lane starts beside it. Start it as a step of whatever runs the lanes one after another,
# or in the background before the run.
#   COST_HAND_STATE   a directory for the marker files (required; noax.sh reads the same one)
# It writes <state>/hold.started once it holds the lock and ends when <state>/hold.release exists or the time is up (default
# 1500 s). Then, whatever happened, it shuts down and deletes the device named in <state>/hold.udid and gives the lock back.
# It removes nothing else: the deleted device's log folder under ~/Library/Logs/CoreSimulator stays.
K="$(cd "$(dirname "$0")/.." && pwd)"
REPO="$(git -C "$K" rev-parse --show-toplevel)" || exit 1
. "$K/lib.sh"
S="${COST_HAND_STATE:?set COST_HAND_STATE to a directory for the marker files}"
mkdir -p "$S" || exit 1
L="$UILOCK"
max=${1:-1500}
rm -f "$S/hold.release" "$S/hold.started"
date "+hold start %m-%d %H:%M:%S max $max s, lock $L"
t=0; locked=0
while [ $t -lt "$max" ] && [ ! -e "$S/hold.release" ]; do
  if [ $locked = 0 ] && mkdir "$L" 2>/dev/null; then
    printf 'label %s\npid %s\nstart %s\n' "ztron-cost107 hand-driven run (noax)" "$$" "$(date '+%F %T')" > "$L/owner"
    locked=1; date +%s > "$S/hold.started"; date "+UI lane lock taken %H:%M:%S after $t s"
  fi
  sleep 5; t=$((t + 5))
done
date "+hold end %m-%d %H:%M:%S after $t s (locked $locked)"
if [ -s "$S/hold.udid" ]; then
  u=$(cat "$S/hold.udid")
  xcrun simctl shutdown "$u" 2>&1 | head -2
  xcrun simctl delete "$u" 2>&1 | head -2
  mv "$S/hold.udid" "$S/hold.udid.done.$$"
  echo "device $u shut down and deleted $(date '+%H:%M:%S')"
fi
if [ $locked = 1 ] && [ "$(grep -ao 'pid [0-9]*' "$L/owner" 2>/dev/null | head -1)" = "pid $$" ]; then
  rm -f "$L/owner"; rmdir "$L" && echo "UI lane lock given back $(date '+%H:%M:%S')"
fi
rm -f "$S/hold.started" "$S/hold.release"
