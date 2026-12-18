#!/bin/bash
# usage: m130.sh <lane log>...  the m130 rows of each lane: tag topo slider edits y ox oy and the trace
for f in "$@"; do
  full=$(grep -o 'full log: .*' "$f" | tail -1 | sed 's/full log: //')
  echo "== $(basename "$f" .log) $(tail -1 "$f" | cut -c1-40)"
  [ -f "$full" ] || { echo "no full log"; continue; }
  p=$(grep -c -E "Test Case .* passed" "$full"); fl=$(grep -c -E "Test Case .* failed" "$full"); echo "   passed $p failed $fl"
  grep -E "UICTL m130" "$full" | sed -E 's/.*UICTL m130 //' | awk '{printf "   %-7s %-7s %-10s %-10s %-5s %-6s %-6s %s\n",$1,$2,$3,$4,$5,$7,$8,$10}' | sort -k2,2 -k1,1
done
