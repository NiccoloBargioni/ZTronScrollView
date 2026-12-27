#!/bin/bash
# pe-build7.sh (a chain step, so no lane runs beside it): build the Debug and Release apps with the eighth set of floor
# pages (B1w with the scroller's frame given by a clear element, B1bc: the layout-blind move committed at the lift,
# Zs / Zn: the library with its content inside a scroll view that cannot scroll, alone and shielded; B1zb / B1zc: B1z's
# scroll view moved by an effect that layout ignores; B1ue / B1ul: two more bounds for UIKit-moved rows; suite rowsbg3)
# into s0b and, only if both builds succeed and both binaries carry it, put them in place of s0/apps' D.app and R.app
# (the previous ones go to s0/apps-old7). On any failure the old apps stay and the chain GOES ON without the lanes
# that need the new pages: an out-<name> directory with a SKIPPED note makes chain.sh pass over a step, and an unknown
# floor kind falls back to B1 without a word, so those lanes must not run on the old apps. Nothing of s0/wt-D or
# s0/dd-D is touched.
S=/private/tmp/claude-501/s/518981355033/scratchpad
W=/Users/admin/Documents/ZTronScrollView/.claude/worktrees/d100-item106
NEED="rowsbg327p rowsbg3175"
cd "$W" || exit 1
skip() { echo "pe-build7: $1: the old apps stay, the chain goes on without: $NEED"
  for n in $NEED; do mkdir -p "$S/s0/out-$n" && echo "pe-build7: $1" > "$S/s0/out-$n/SKIPPED"; done; exit 0; }
date '+pe-build7 start %m-%d %H:%M:%S'
[ -e "$S/s0/apps-old7" ] && skip "s0/apps-old7 exists already"
# The overlay first, alone (seconds), against the library's module of the last build: a page that does not compile
# must not cost a build.
O="$W/scripts/cost/harness/overlay/Demo/ZTronScrollViewDemo"
xcrun -sdk iphonesimulator swiftc -typecheck -swift-version 6 -strict-concurrency=complete -target arm64-apple-ios15.0-simulator \
  -I "$S/s0/dd-D/Build/Products/Debug-iphonesimulator" \
  "$S/tc/stubs2.swift" "$O/CostRows.swift" "$O/CostFloorScreens.swift" "$O/D100CostMeter.swift" "$O/CostSampler.swift" \
  "$O/CostLibraryScreens.swift" > "$S/tc/tc-pebuild7.log" 2>&1; rc=$?
date "+pe-build7 typecheck rc=$rc %m-%d %H:%M:%S"; head -40 "$S/tc/tc-pebuild7.log"
[ $rc = 0 ] || skip "the overlay does not typecheck (see $S/tc/tc-pebuild7.log)"
scripts/cost/run.sh -S floor2 --build-only -o "$S/s0b"; rc=$?
date "+pe-build7 built rc=$rc %m-%d %H:%M:%S"
[ $rc = 0 ] || skip "build failed (see $S/s0b/apps/build-*.log)"
for a in D R; do
  [ -d "$S/s0b/apps/$a.app" ] && [ -d "$S/s0b/apps/$a.app.dSYM" ] || skip "no $a.app or no dSYM in s0b"
  # keys of 16 bytes or more: shorter literals are inline, not in the binary's strings
  for k in cost.floor.pinch floor.variant.body floor.hosted.size floor.chain.body floor.space.content floor.chain.mask \
           floor.library.mask floor.scrolled.content floor.scroll.range floor.edge.gestures floor.library.hidden floor.inert.scroll floor.safearea.consumed floor.layout.blind \
           floor.library.insets floor.scroll.driver floor.scroller.mark floor.shield.scroll floor.uikit.move floor.group.absent l0i=; do
    grep -rqa "$k" "$S/s0b/apps/$a.app" || skip "$a.app does not carry $k"
  done
done
mkdir "$S/s0/apps-old7" || skip "cannot make s0/apps-old7"
back() { for a in D R; do for x in "$a.app" "$a.app.dSYM"; do
  [ -e "$S/s0/apps-old7/$x" ] || continue
  [ -e "$S/s0/apps/$x" ] && mv "$S/s0/apps/$x" "$S/s0b/failed7-$x.$$"
  mv "$S/s0/apps-old7/$x" "$S/s0/apps/$x"; done; done; rmdir "$S/s0/apps-old7" 2>/dev/null; echo "old apps put back"; }
for a in D R; do for x in "$a.app" "$a.app.dSYM"; do
  mv "$S/s0/apps/$x" "$S/s0/apps-old7/$x" && cp -R "$S/s0b/apps/$x" "$S/s0/apps/$x" || { echo "swap of $x failed"; back; skip "swap failed"; }
done; done
echo "pe-build7: new apps in place $(date '+%m-%d %H:%M:%S')"
ls -la "$S/s0/apps" "$S/s0/apps-old7"
