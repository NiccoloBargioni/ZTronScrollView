#!/bin/bash
# usage: queue.sh <queue-file> [max-concurrent=3] [stagger-seconds=170]
# Each line of the queue file: <label> <base-udid> <dd-name> <mode> [targets...]   (env WT / PAN inherited from this script's environment)
# Starts lane-v7.sh for each line in order, never more than <max> lane-v7 processes at once (any queue), 170 s between two starts.
SP=/private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-sweet-payne-efd027/60b1bb3c-eb05-4b5d-a77f-8d8f0d0c9534/scratchpad
q="$1"; max=${2:-3}; stagger=${3:-170}
while read -r line; do
  [ -z "$line" ] && continue
  case "$line" in \#*) continue;; esac
  while [ "$(pgrep -f '^/bin/bash ./lane-v7.sh' | wc -l | tr -d ' ')" -ge "$max" ]; do sleep 20; done
  echo "QUEUE start: $line $(date +%T)" >> $SP/results.txt
  ( cd $SP && ./lane-v7.sh $line ) &
  sleep "$stagger"
done < "$q"
wait
echo "QUEUE $q done $(date +%T)" >> $SP/results.txt
