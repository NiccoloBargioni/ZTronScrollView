#!/bin/bash
# usage: scripts/seam/record.sh <udid> <label> [lane args...]
# Runs scripts/seam/lane.sh and records the simulator screen for the whole lane (simctl io recordVideo, h264) to
# scripts/seam/out/<label>/rec.mp4, then extracts every frame with its pts to scripts/seam/out/<label>/frames/.
cd "$(dirname "$0")/../.." || exit 1
root="$PWD"
udid="$1"; label="$2"; shift 2
out="$root/scripts/seam/out/$label"
mkdir -p "$out/frames"
"$root/scripts/seam/lane.sh" "$udid" "$label" "$@" &
lane=$!
# Wait for the lane to boot the device, then record until the lane ends.
for _ in $(seq 1 120); do
  xcrun simctl list devices | grep "$udid" | grep -q Booted && break
  sleep 5
done
xcrun simctl io "$udid" recordVideo --codec=h264 --force "$out/rec.mp4" > "$out/rec.log" 2>&1 &
rec=$!
wait "$lane"
kill -INT "$rec"
wait "$rec"
# A 6 px column at x = 10 % of the width (portrait analysis by scripts/seam/video.py --x 0.5).
/opt/homebrew/bin/ffmpeg -loglevel info -i "$out/rec.mp4" -vf "crop=6:ih:trunc(iw*0.1):0,showinfo" -fps_mode passthrough "$out/frames/f%05d.png" \
  2> "$out/frames/showinfo.txt"
echo "RECORD DONE $label" >> "$out/xcodebuild.txt"
