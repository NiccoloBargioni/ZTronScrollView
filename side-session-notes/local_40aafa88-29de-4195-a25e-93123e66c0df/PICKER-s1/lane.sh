#!/bin/bash
# usage: lane.sh <tag> <udid> <dd-name> <lane flags (quoted, e.g. "--picker")> <only-testing...>
# One demo UI lane under the machine-wide ztron-ui-lane.lock: boot the private clone, run, shut it down, release.
SP=/private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-gallant-rubin-fc758d/49a4885d-bb15-468d-9ba1-6d1e1e5413a9/scratchpad
WT=/Users/admin/Documents/ZTronScrollView/.claude/worktrees/gallant-rubin-fc758d
tag="$1"; udid="$2"; dd="$3"; flags="$4"; shift 4
LOCK="$(cd "$WT" && git rev-parse --git-common-dir)/ztron-ui-lane.lock"
until mkdir "$LOCK" 2>/dev/null; do sleep 60; done
trap 'rm -rf "$LOCK"; xcrun simctl shutdown "$udid" >/dev/null 2>&1' EXIT
echo "PICKER-s1 (gallant-rubin-fc758d) lane $tag on $udid since $(date)" > "$LOCK/owner"
xcrun simctl boot "$udid" >/dev/null 2>&1; xcrun simctl bootstatus "$udid" -b >/dev/null 2>&1
only=(); for t in "$@"; do only+=("-only-testing:ZTronScrollViewDemoUITests/$t"); done
echo "START $tag $(date) load=$(uptime | sed 's/.*averages: //')"
# shellcheck disable=SC2086
"$WT/scripts/test-demo-ui.sh" "platform=iOS Simulator,id=$udid" $flags -derivedDataPath "$SP/$dd" \
  -collect-test-diagnostics never "${only[@]}" > "$SP/$tag.full.log" 2>&1
rc=$?
full=$(sed -n 's/.*full log: //p' "$SP/$tag.full.log" | tail -1); cp "$full" "$SP/$tag.raw.log" 2>/dev/null
grep -E "Test Case .*(passed|failed)|Restarting after|Executed [0-9]+ test|error:|UICTL info|UICTL measure|XCTExpectFailure|expected failure" "$SP/$tag.raw.log" > "$SP/$tag.sum.log"
echo "DONE $tag rc=$rc $(date) passed=$(grep -c "' passed" "$SP/$tag.sum.log") failed=$(grep -c "' failed" "$SP/$tag.sum.log")"
