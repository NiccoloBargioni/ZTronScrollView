#!/bin/bash
# Copies the worktree (no .git) to lanewt, with the source commit and a dirty marker in .lanehead.
SP=/private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-silly-poitras-7287e7/f86631f8-2852-46df-9381-f98a8fae0da3/scratchpad
SRC=/Users/admin/Documents/ZTronScrollView/.claude/worktrees/silly-poitras-7287e7
mkdir -p "$SP/lanewt"
rsync -a --delete --exclude .git --exclude .build --exclude '*.xcresult' "$SRC/" "$SP/lanewt/"
h=$(git -C "$SRC" rev-parse --short HEAD); d=$(git -C "$SRC" status --porcelain | grep -c .)
echo "$h+$d" > "$SP/lanewt/.lanehead"
echo "synced $(cat "$SP/lanewt/.lanehead")"
