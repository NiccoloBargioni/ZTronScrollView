#!/bin/bash
# usage: w103.sh <worktree> [build|nobuild]   D103's P2 detents on 17.5 without XCUI (so without the UI-lane lock): the demo
# built into dd-w1 (a failed build stops the run), launched by simctl with -ZTronW1Probe, each launch's "ZTRON-W1" lines (NSLog,
# read back with log show) into w1-<name>.txt; one instance at a time (w103.lock). Writes w103.txt (the sheetState lines).
D="$(cd "$(dirname "$0")" && pwd)"; W=$1; out="$D/w103.txt"
mkdir "$D/w103.lock" 2>/dev/null || { echo "w103 already running" >&2; exit 2; }
trap 'rm -rf "$D/w103.lock"' EXIT
: > "$out"
id=594890C8-E1BE-4113-8856-6C37372144D7
if [ "$2" != nobuild ]; then
  (cd "$W" && ZS_SCHEME=ZTronScrollViewDemo scripts/build.sh -project Demo/ZTronScrollViewDemo.xcodeproj \
    -derivedDataPath "$D/dd-w1" ARCHS=arm64) > "$D/w1-build.log" 2>&1
  rc=$?; echo "build exit $rc" >> "$out"
  [ $rc -eq 0 ] || exit 1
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
run q-plain$k "${base[@]}"
run q-claim$k "${base[@]}" -ZTronSheetUIKitPanN
run q-picker$k "${base[@]}" -ZTronPickersAbsorb
run q-both$k "${base[@]}" -ZTronSheetUIKitPanN -ZTronPickersAbsorb
run q-plainOverlay$k "${base[@]}" -ZTronOverlayWindow
run q-claimOverlay$k "${base[@]}" -ZTronSheetUIKitPanN -ZTronOverlayWindow
run q-pickerOverlay$k "${base[@]}" -ZTronPickersAbsorb -ZTronOverlayWindow
run q-bothOverlay$k "${base[@]}" -ZTronSheetUIKitPanN -ZTronPickersAbsorb -ZTronOverlayWindow
done
xcrun simctl shutdown "$id" 2>/dev/null
for f in "$D"/w1-q-*.txt; do echo "$(basename "$f" .txt): $(grep -o 'sheetState.*' "$f")" >> "$out"; done
echo done >> "$out"
