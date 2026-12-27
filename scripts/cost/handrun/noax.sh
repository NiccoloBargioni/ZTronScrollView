#!/bin/bash
# noax.sh: a cost run driven by hand, WITHOUT an accessibility client (design 2.17). XCUI is a client, so no lane of the kit
# can measure this. Here the app is started by simctl with the UI test's own arguments and the touches come from the
# simulator's HID: the desktop app's simulator tool, action touch_path, never its inspect or read_screen, which read the
# accessibility tree. Only while hold.sh holds the UI lane lock (one simulator at a time on this Mac).
#   COST_HAND_STATE    the directory hold.sh was given (required)
#   COST_HAND_APPS     the directory with R.app (default <state>/apps, what `run.sh --keep` leaves)
#   COST_HAND_RUNTIME / COST_HAND_DEVTYPE   default iOS-27-0 / iPhone-18-Pro (17.5's lane: iOS-17-5 / iPhone-15-Pro)
#   NOAX_MAX / NOAX_GESTURES   the meter's longest window in seconds (75) and the number of drags that end it (3)
#
#   noax.sh prep                       a private simulator, made as lane.sh makes a lane's; the app installed
#   noax.sh args <suite> <cell>        the cell's own arguments from the kit's config (no bundle id, no sampler)
#   noax.sh run <suite> <cell> <rep>   launch that cell as <cell>-n3-<rep>-t1 (append -ZTronCostSample 4000 by `launch`)
#   noax.sh launch <label> <args...>   label = <cell>-<program>-<rep>-t1
#   noax.sh calm                       the host's idle share and load, three readings
#   noax.sh log                        what the meter has written so far (runs, touch marks, the AX line)
#   noax.sh collect <dir> <lane>       the meter's log and the samples to <dir>/raw/<lane>1-b0.*, as a lane leaves them
#   noax.sh table <dir> <lane> <pairs> the phase table of what was collected (pool.py, phases.py; minpairs 1)
#   noax.sh end                        the app stopped and the hold released (hold.sh deletes the device)
# A run is valid for this purpose only if its log says `AX start=1 end=1` (no accessibility image loaded).
K="$(cd "$(dirname "$0")/.." && pwd)"
S="${COST_HAND_STATE:?set COST_HAND_STATE to the directory hold.sh was given}"
APPS="${COST_HAND_APPS:-$S/apps}"
BID="${COST_HAND_BID:-dev.ztron.cost.R}"
RT="${COST_HAND_RUNTIME:-iOS-27-0}"; DT="${COST_HAND_DEVTYPE:-iPhone-18-Pro}"
CFG="${COST_HAND_CFG:-$K/configs/cells-s0.txt}"
set -u
udid() { cat "$S/hold.udid" 2>/dev/null; }
logf() { ls "$HOME/Library/Developer/CoreSimulator/Devices/$(udid)/data/Containers/Data/Application/"*/tmp/busy.log 2>/dev/null | head -1; }
ax() { xcrun simctl spawn "$(udid)" defaults read com.apple.Accessibility ApplicationAccessibilityEnabled 2>&1; }
case "${1:-}" in
prep)
  [ -e "$S/hold.started" ] || { echo "noax: the UI lane lock is not held by hold.sh (no $S/hold.started)"; exit 2; }
  [ -s "$S/hold.udid" ] && { echo "noax: a device exists already: $(udid)"; exit 2; }
  [ -d "$APPS/${BID##*.}.app" ] || { echo "noax: no $APPS/${BID##*.}.app"; exit 2; }
  u=$(xcrun simctl create "ztron-cost-noax" "com.apple.CoreSimulator.SimDeviceType.$DT" "com.apple.CoreSimulator.SimRuntime.$RT") || exit 3
  echo "$u" > "$S/hold.udid"; echo "CREATED $u $RT / $DT $(date +%T)"
  xcrun simctl boot "$u" >/dev/null 2>&1; xcrun simctl bootstatus "$u" -b >/dev/null 2>&1
  xcrun simctl ui "$u" appearance light >/dev/null 2>&1
  xcrun simctl spawn "$u" defaults write com.apple.Accessibility ApplicationAccessibilityEnabled -bool false >/dev/null 2>&1
  echo "DEVICE $u appearance $(xcrun simctl ui "$u" appearance) ax $(ax) boot $(date +%T)"
  xcrun simctl install "$u" "$APPS/${BID##*.}.app" && echo "installed ${BID##*.}.app $(date +%T)"
  ;;
args)
  grep "^$2|$3|" "$CFG" | head -1 | cut -d'|' -f4 | sed 's/@bid=[^ ]* //; s/ -ZTronCostSample [0-9]*//'
  ;;
run)
  a=$(bash "$0" args "$2" "$3"); [ -n "$a" ] || { echo "no such cell $2|$3 in $CFG"; exit 1; }
  # shellcheck disable=SC2086
  bash "$0" launch "$3-n3-$4-t1" $a
  ;;
launch)
  label=$2; shift 2
  xcrun simctl terminate "$(udid)" "$BID" >/dev/null 2>&1
  xcrun simctl launch "$(udid)" "$BID" -ZTronScreen shortContent -ZTronD100Busy "1.5,${NOAX_MAX:-75},1.4,${NOAX_GESTURES:-3}" -ZTronCostLabel "$label" -ZTronCostNoProbe 1 "$@"
  echo "launched $label $(date +%T) ax $(ax) load $(sysctl -n vm.loadavg | awk '{print $2}')"
  ;;
calm)
  for i in 1 2 3; do echo "idle $(iostat -n 0 -c 2 -w 1 2>/dev/null | awk 'NR > 1 && $3 ~ /^[0-9]+$/ {v = $3} END {print v}') load $(sysctl -n vm.loadavg | awk '{print $2}') $(date +%T)"; done
  ;;
log)
  f=$(logf); [ -n "$f" ] || { echo "no busy.log yet"; exit 0; }
  awk '/^RUN /{r=$2; print} /^TOUCH /{t[r]++} /^BUSY /{b[r]++} /^AX |^NOTE |^LOAD /{print "   " $0} END{for (k in b) print "rows " k " " b[k] " touches " t[k]}' "$f" | cut -c1-260
  ;;
collect)
  d=$2/raw; lane=$3; mkdir -p "$d"; f=$(logf); [ -n "$f" ] || { echo "no busy.log"; exit 1; }
  cp "$f" "$d/${lane}1-b0.busy.log" && : > "$d/${lane}1-b0.full.log" && echo "copied $(grep -c '^RUN ' "$d/${lane}1-b0.busy.log") runs to $d"
  sd=$(dirname "$f")/samples
  if ls "$sd"/*.zsmp >/dev/null 2>&1; then
    mkdir -p "$d/${lane}1-b0.samples" && cp "$sd"/*.zsmp "$d/${lane}1-b0.samples/" && gzip -f "$d/${lane}1-b0.samples/"*.zsmp && echo "samples: $(ls "$d/${lane}1-b0.samples" | wc -l)"
  fi
  ;;
table)
  python3 -B "$K/pool.py" "$2/raw" "$3" "${3}1" && rm -f "$2/rows-$3.tsv.gz" && \
    python3 -B "$K/phases.py" --rows "$2/rows-$3.tsv.gz" --cells --cadence "$2/raw/pool" "$3" "$4" 1 > "$2/phases-$3.txt"
  echo "rc $? $(wc -l < "$2/phases-$3.txt") lines in $2/phases-$3.txt"
  ;;
end)
  u=$(udid); [ -n "$u" ] && xcrun simctl terminate "$u" "$BID" >/dev/null 2>&1
  touch "$S/hold.release"; echo "released $(date +%T) (hold.sh deletes the device)"
  ;;
*) echo "usage: noax.sh prep | args <suite> <cell> | run <suite> <cell> <rep> | launch <label> <args...> | calm | log | collect <dir> <lane> | table <dir> <lane> <pairs> | end"; exit 2;;
esac
