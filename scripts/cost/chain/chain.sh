#!/bin/bash
# chain.sh: Stage 0's remaining suites, one run.sh at a time (never two). Steps are read from $S/chain.queue, one per line
# (`<name> <command>`), the first line popped before each step, so the queue can be edited between steps (write a new file and
# mv it in place). Each run's out/ is moved to out-<name>. Stop: touch $S/chain.stop (no further step starts), then
# kill -TERM "$(cat $S/run.pid)" (the running lane cleans up its own device).
S=/private/tmp/claude-501/s/518981355033/scratchpad/s0
W=/Users/admin/Documents/ZTronScrollView/.claude/worktrees/d100-item106
cd "$W" || exit 1
echo $$ > "$S/chain.pid"
export COST_IDLEMIN=20
while :; do
  [ -e "$S/chain.stop" ] && { echo "=== chain.stop found $(date '+%m-%d %H:%M:%S')"; break; }
  line=$(head -1 "$S/chain.queue" 2>/dev/null); [ -n "$line" ] || break
  tail -n +2 "$S/chain.queue" > "$S/chain.queue.tmp" && mv "$S/chain.queue.tmp" "$S/chain.queue"
  name=${line%% *}; cmd=${line#* }
  [ -e "$S/out-$name" ] && { echo "=== $name skipped: out-$name exists"; continue; }
  [ -e "$S/out" ] && { echo "=== $name: $S/out exists, the chain stops"; exit 3; }
  echo "=== $name start $(date '+%m-%d %H:%M:%S'): $cmd"
  bash -c "exec $cmd" > "$S/chain-$name.log" 2>&1 &
  echo $! > "$S/run.pid"
  wait $!; rc=$?
  echo "=== $name end $(date '+%m-%d %H:%M:%S') rc=$rc"
  [ -d "$S/out" ] && mv "$S/out" "$S/out-$name"
  sleep 120
done
echo "=== chain done $(date '+%m-%d %H:%M:%S')"
