#!/bin/bash
# usage: lane.sh <name> <udid> <derived-data-path>
# One simulator lane: demo UI suite on the preferred path, then on the forced path (-ZTronForceAllFallbacks),
# through scripts/test-demo-ui.sh only. Outputs: <scratchpad>/ui-<name>/{preferred,forced}.out + progress.txt
name="$1"; udid="$2"; dd="$3"
repo=/Users/admin/Documents/ZTronScrollView/.claude/worktrees/awesome-stonebraker-4fe43f
out=/private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-awesome-stonebraker-4fe43f/ff3c079d-787c-4ea8-aa7f-66032776c5e4/scratchpad/ui-$name
mkdir -p "$out"
cd "$repo" || exit 1
dest="platform=iOS Simulator,id=$udid"
for mode in preferred forced; do
  args=()
  [ "$mode" = forced ] && args=(--forced)
  echo "$(date +%H:%M:%S) $name $mode start (HEAD $(git rev-parse --short HEAD))" | tee -a "$out/progress.txt"
  scripts/test-demo-ui.sh "$dest" "${args[@]}" -derivedDataPath "$dd" >"$out/$mode.out" 2>&1
  rc=$?
  echo "$(date +%H:%M:%S) $name $mode done rc=$rc" | tee -a "$out/progress.txt"
done
