#!/bin/bash
# usage: w1spike.sh <worktree> [build|nobuild]   §10.5 W1 on 17.5: demo built into dd-w1, launched by simctl (no XCUI, no lane
# lock), each launch's "ZTRON-W1" lines into w1-<name>.txt. Writes w1spike.txt.
D="$(cd "$(dirname "$0")" && pwd)"; W=$1; out="$D/w1spike2.txt"; : > "$out"
id=594890C8-E1BE-4113-8856-6C37372144D7
if [ "$2" != nobuild ]; then
  (cd "$W" && ZS_SCHEME=ZTronScrollViewDemo scripts/build.sh -project Demo/ZTronScrollViewDemo.xcodeproj \
    -derivedDataPath "$D/dd-w1" ARCHS=arm64) > "$D/w1-build.log" 2>&1
  echo "build exit $?" >> "$out"
fi
app="$D/dd-w1/Build/Products/Debug-iphonesimulator/ZTronScrollViewDemo.app"
[ -d "$app" ] || { echo "no app" >> "$out"; exit 1; }
xcrun simctl boot "$id" 2>/dev/null; xcrun simctl bootstatus "$id" -b >/dev/null 2>&1
xcrun simctl install "$id" "$app"; echo "install exit $?" >> "$out"
run() {
  name=$1; shift
  t0=$(date '+%Y-%m-%d %H:%M:%S')
  xcrun simctl launch --terminate-running-process "$id" dev.ztron.ZTronScrollViewDemo "$@" > /dev/null 2>&1
  sleep 12
  xcrun simctl spawn "$id" log show --start "$t0" --predicate 'eventMessage CONTAINS "ZTRON-W1"' --style compact \
    | grep -o 'ZTRON-W1.*' > "$D/w1-$name.txt" 2>&1
  echo "== $name: $(wc -l < "$D/w1-$name.txt") lines" >> "$out"
  xcrun simctl terminate "$id" dev.ztron.ZTronScrollViewDemo 2>/dev/null
}
base=(-ZTronScreen sheet -ZTronSheetAutoPresent -ZTronW1Probe -ZTronSheetContent pager)
for k in 1 2; do
run p2plain$k "${base[@]}"
run p2claim$k "${base[@]}" -ZTronSheetUIKitPanN
run p2picker$k "${base[@]}" -ZTronPickersAbsorb
run p2both$k "${base[@]}" -ZTronSheetUIKitPanN -ZTronPickersAbsorb
done
xcrun simctl shutdown "$id" 2>/dev/null
for f in "$D"/w1-p2*.txt; do echo "$(basename "$f"): $(grep -o 'sheetState.*' "$f")" >> "$out"; done
echo done >> "$out"
