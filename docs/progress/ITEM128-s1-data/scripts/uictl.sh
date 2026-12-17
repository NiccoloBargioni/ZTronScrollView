#!/bin/bash
# usage: uictl.sh <lane log>...   the per-row UICTL lines (wheels record + info) of each lane, from its full log
for f in "$@"; do
  full=$(grep -o 'full log: .*' "$f" | tail -1 | sed 's/full log: //')
  echo "== $(basename "$f") $(tail -1 "$f")"
  [ -f "$full" ] || { echo "no full log"; continue; }
  grep -E "Test Case .*(started|passed|failed)|UICTL (wheels|info)" "$full" | grep -v "^\s*$" \
    | sed -E 's/.*Test Case .-\[[^ ]+ ([^]]+)\]. (started|passed|failed).*/-- \1 \2/; s/.*(UICTL (wheels|info).*)/  \1/' | grep -v " started$"
done
