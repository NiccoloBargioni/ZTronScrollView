#!/bin/bash
# cost5-E seam.sh <kind> <label> <udid> <wt> [--forced]: kind seam = A3 seam rows (cfg suffixes in SFX list, interleaved per row);
# kind flick = 17.5 XCUI flicks field + label, E vs CnoP (no P2/E3/E4) x3. Seam lock then UI lock (gives up after UIWAIT minutes).
source /private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-keen-lichterman-cfa1e6/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad/s8/d76-cost6/cost6-E/env.sh
kind=$1; label=$2; udid=$3; wt=$4; forced=${5:-}
out=$G/out/$label; mkdir -p $out; HELD=()
cleanup() { for l in "${HELD[@]}"; do mine "$l" && rm -rf "$l"; done; [ ${#HELD[@]} -gt 0 ] && prog "released seam/UI locks ($label)"; HELD=(); }
trap 'exit 130' INT TERM
gate
w=0; until mkdir "$LS" 2>/dev/null; do w=$((w+1)); [ $w -gt ${UIWAIT:-1} ] && { echo "seam lock busy $(date +%T)" >> $out/skips.txt; exit 3; }; sleep 60; done
printf "cost5-E %s %s\nstart %s\npid %s\n" "$kind" "$label" "$(date '+%F %T')" "$$" > "$LS/owner"; HELD+=("$LS"); trap cleanup EXIT
w=0; until mkdir "$LU" 2>/dev/null; do w=$((w+1)); [ $w -gt ${UIWAIT:-1} ] && { echo "UI lock busy $(date +%T)" >> $out/skips.txt; exit 3; }; sleep 60; done
printf "cost5-E %s %s udid %s\nstart %s\npid %s\n" "$kind" "$label" "$udid" "$(date '+%F %T')" "$$" > "$LU/owner"; HELD+=("$LU")
prog "took seam + UI locks ($label, load $(load1))"
bootonly $udid
case $kind in
  seam)
    ROWS=(fixed-rest-stretch-pull-text fixed-rest-stretch-pull-text-ctext fixed-rest-stretch-rotate-hold-text-hh120
          fixed-rest-stretch-width-hold-text-hh60 aspect-rest-stretch-pull-refit-appbanner-text aspect-rest-stretch-fling-hold-text)
    [ -n "${ROWS_:-}" ] && ROWS=($ROWS_)
    sfx=""; [ "$forced" = "--forced" ] && sfx="-forced"
    for r in "${ROWS[@]}"; do for c in E off; do
      if [ $c = E ]; then sc="$r-rxexact-rbouter-rfallviewsf-vdr-vfix2-gall-kcut-p2-e3-e4$sfx"; else sc="$r-rxoff$sfx"; fi
      echo "$sc $(date +%T) load $(load1)" >> $out/loads.txt
      ZS_SEAM_DD=$G/ddS-$(basename $wt) ZS_SEAM_TIMEOUT=900 "$wt/scripts/seam/baseline.sh" "$udid" "$out" "$sc" < /dev/null >> $out/baseline.out 2>&1
      echo "$sc done $(date +%T) load $(load1)" >> $out/loads.txt
    done; done ;;
  flick)
    for r in 1 2 3; do for m in E CnoP; do
      if [ $m = E ]; then FA="${ALL[*]} ${KF[*]} ${P2[*]} ${E3[*]} ${E4[*]}"; else FA="${ALL[*]} ${KF[*]}"; fi
      tag=$m-$r
      A="-ZTronHeaderBehavior stretch -ZTronSeamHeaderText 1 -ZTronSeamHeaderExtra field,uilabel $FA -ZTronVerifyFrames 1,16"
      export ZS_SEAM_ARGS="$A" TEST_RUNNER_ZS_SEAM_ARGS="$A"
      echo "flick-$tag $(date +%T) load $(load1)" >> "$out/loads.txt"
      c=$(xcrun simctl get_app_container $udid dev.ztron.ZTronScrollViewDemo data 2>/dev/null); [ -n "$c" ] && rm -f "$c/tmp/vf.log"
      "$wt/scripts/test-demo-ui.sh" "id=$udid" -derivedDataPath "$G/ddS-$(basename $wt)" -collect-test-diagnostics never \
        "-only-testing:ZTronScrollViewDemoUITests/SeamLabUITests/testVerifyFlicks" > "$out/flick-$tag.log" 2>&1 < /dev/null
      echo "flick-$tag exit=$? $(grep -a -E 'Executed' "$out/flick-$tag.log" | head -1) load $(load1)" >> "$out/loads.txt"
      cp "$(xcrun simctl get_app_container $udid dev.ztron.ZTronScrollViewDemo data)/tmp/vf.log" "$out/flick-$tag.vf" 2>/dev/null
    done; done ;;
esac
cleanup; echo "LANE $label DONE $(date +%T)" >> $out/loads.txt
