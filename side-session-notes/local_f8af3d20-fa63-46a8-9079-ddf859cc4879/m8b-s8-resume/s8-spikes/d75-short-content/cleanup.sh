#!/bin/bash
# d75-short-content cleanup: spike worktree, own simulators, derived data (logs kept).
D=/private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-keen-lichterman-cfa1e6/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad/s8/d75-short-content
MAIN=/Users/admin/Documents/ZTronScrollView/.claude/worktrees/keen-lichterman-cfa1e6
for u in 1133411A-ADA6-48FB-9B08-B4B5A02E5F77 208203E4-853B-47F6-B42A-0172BF047D29; do
  xcrun simctl shutdown "$u" 2>/dev/null
  xcrun simctl delete "$u" && echo "deleted sim $u"
done
git -C "$MAIN" worktree remove --force "$D/wt" && echo "removed worktree"
git -C "$MAIN" worktree prune
rm -rf "$D/dd27" && echo "removed dd27"
git -C "$MAIN" worktree list | grep -c d75-short-content
