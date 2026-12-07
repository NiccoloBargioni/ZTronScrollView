#!/bin/bash
# usage: lane.sh <label> <base-udid> <tree> <dd-name> <config>...     config = preferred|forced[:<pan mode>][+uikit]
# env: ONLY="MixedTopologyUITests ..." (default MixedTopologyUITests), ITERS=n, KEEP=1, EXTRA="...", FRESH=<simctl device type id,runtime id>
# clones <base-udid> (or creates a fresh device with FRESH) to a private device, runs every config in sequence with its own
# derived data, appends a summary to results.txt, deletes the device.
SP=/private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-confident-babbage-6acfe7/fa872122-d45a-4bd6-b99a-57425fc0baf5/scratchpad
label="$1"; base="$2"; tree="$3"; dd="$SP/$4"; shift 4
[ "$tree" = base ] && tree="$SP/wt-base"
[ "$tree" = main ] && tree="/Users/admin/Documents/ZTronScrollView/.claude/worktrees/confident-babbage-6acfe7"
ONLY=${ONLY:-MixedTopologyUITests}
only=(); [ "$ONLY" != ALL ] && for t in $ONLY; do only+=("-only-testing:ZTronScrollViewDemoUITests/$t"); done
it="${ITERS:-1}"; iterflag=(); [ "$it" != 1 ] && iterflag=(-test-iterations "$it")
if [ -n "$FRESH" ]; then
  c=$(xcrun simctl create "dbg-s6-$label" ${FRESH%%,*} ${FRESH##*,}) || { echo "create failed $label" | tee -a $SP/results.txt; exit 1; }
else
  c=$(xcrun simctl clone "$base" "dbg-s6-$label") || { echo "clone failed $label" | tee -a $SP/results.txt; exit 1; }
fi
echo "$(date +%T) $label device $c" >> $SP/results.txt
if [ -n "$PRE_APP" ]; then
  xcrun simctl boot "$c" 2>&1 | head -2; xcrun simctl bootstatus "$c" -b >/dev/null 2>&1
  for a in $PRE_APP; do xcrun simctl install "$c" "$a" 2>&1 | head -2; done
  echo "$(date +%T) $label pre-installed: $PRE_APP" >> $SP/results.txt
fi
cd "$tree" || exit 1
for cfg in "$@"; do
  pmin=""; case "$cfg" in *@*) pmin="${cfg##*@}"; cfg="${cfg%@*}";; esac
  mode="${cfg%%:*}"; rest="${cfg#*:}"; [ "$rest" = "$cfg" ] && rest=""
  pan="${rest%%+*}"; extraflag=""; case "$rest" in *+uikit*) extraflag="--uikit";; esac
  flags=""; case "$mode" in forced) flags="--forced";; esac
  name="$label-$mode${pan:+-$pan}${extraflag:+-uikit}${pmin:+-min$pmin}"
  TEST_RUNNER_ZS_PAN_MIN=${pmin:-} ZS_PAN_MIN=${pmin:-} TEST_RUNNER_ZS_TAG=${pmin:+min$pmin} TEST_RUNNER_ZS_PAN_MODE=${pan:-} ZS_PAN_MODE=${pan:-} scripts/test-demo-ui.sh "platform=iOS Simulator,id=$c" $flags $extraflag -derivedDataPath "$dd" -collect-test-diagnostics never \
    "${only[@]}" "${iterflag[@]}" $EXTRA > "$SP/out/$name.out" 2>&1
  full=$(sed -n 's/.*full log: //p' "$SP/out/$name.out" | tail -1)
  {
  echo "$(date +%T) $name head=$(git -C $tree rev-parse --short HEAD) load=$(uptime | sed 's/.*load averages: //') log=$full"
  grep -E "Executed [0-9]+ tests?, with" "$full" | tail -1
  if [ "$ONLY" = ALL ]; then grep -E "^Test Case .* (passed|failed|skipped)" "$full" | sed -E "s/Test Case .-\[ZTronScrollViewDemoUITests\.//; s/\]. (passed|failed|skipped) \(([0-9.]+) seconds\)\./ \1 \2s/" | awk '{c[$NF=="" ? "x" : $(NF-1)]++} END{for(k in c) print "   ", c[k], k}'; grep -E "^Test Case .* failed" "$full" | sed -E "s/Test Case .-\[ZTronScrollViewDemoUITests\.//; s/\]. failed.*//" | sort | uniq -c; else grep -E "^Test Case .* (passed|failed|skipped)" "$full" | sed -E "s/Test Case .-\[ZTronScrollViewDemoUITests\.//; s/\]. (passed|failed|skipped) \(([0-9.]+) seconds\)\./ \1 \2s/" | sort | uniq -c; fi
  grep -hE ' error: ' "$full" | sed -E 's/^.*ZTronScrollViewDemoUITests\///' | cut -c1-300 | sort | uniq -c | head -12
  grep -hE "^(MIXED|MIXV|UICTL|PROBE) " "$full" | head -60
  } | tee -a "$SP/results.txt"
done
[ -z "$KEEP" ] && { xcrun simctl shutdown "$c" 2>/dev/null; xcrun simctl delete "$c"; } || echo "kept clone $c" | tee -a $SP/results.txt
echo "$(date +%T) $label LANE DONE" >> $SP/results.txt
