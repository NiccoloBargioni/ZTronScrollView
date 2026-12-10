#!/bin/bash
# runtest.sh <label> <udid> <extra test.sh args...>: one hosted run under the unit lock, with a hard timeout; log in ../logs/<label>.txt
source "$(dirname "$0")/lib.sh"
label=$1; u=$2; shift 2
takelock "$LUNIT" "$label"
trap droplocks EXIT
gate $u
cd "$W" || exit 1
export ZS_DEST="platform=iOS Simulator,id=$u"
( scripts/test.sh "$@" > "$G/logs/$label.txt" 2>&1 ) &
pid=$!
t=$((SECONDS + ${RT_TIMEOUT:-1500}))
done_at=0
until ! kill -0 $pid 2>/dev/null || [ $SECONDS -ge $t ]; do
  sleep 5
  # the run is over once the summary line is printed; xcodebuild may linger after a red run: give it 30 s
  if [ $done_at -eq 0 ] && grep -qaE "^(✔|✘) Test run with|\*\* TEST (SUCCEEDED|FAILED) \*\*" "$(ls -t /var/folders/7y/s6b_jp997bl6j5yw9d17lvfm0000gn/T/ztronscroll-log.* 2>/dev/null | head -1)" 2>/dev/null; then done_at=$SECONDS; fi
  if [ $done_at -ne 0 ] && [ $((SECONDS - done_at)) -ge 60 ]; then break; fi
done
if kill -0 $pid 2>/dev/null; then killtree $pid; echo "TIMEOUT" >> "$G/logs/$label.txt"; fi
L=$(grep -o '/var/folders[^ ]*ztronscroll-log[^ ]*' "$G/logs/$label.txt" | tail -1)
[ -n "$L" ] && cp "$L" "$G/logs/$label.full.txt"
