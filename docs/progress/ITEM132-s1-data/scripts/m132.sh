#!/bin/bash
# usage: m132.sh <lane log>...  the m132 rows of each lane
for f in "$@"; do
  full=$(grep -o 'full log: .*' "$f" | tail -1 | sed 's/full log: //')
  echo "== $(basename "$f" .log) $(tail -1 "$f" | cut -c1-40)"
  [ -f "$full" ] || { echo "no full log"; continue; }
  p=$(grep -c -E "Test Case .* passed" "$full"); fl=$(grep -c -E "Test Case .* failed" "$full"); echo "   passed $p failed $fl"
  grep -a -E "UICTL m132 " "$full" | sed -E 's/.*UICTL m132 //' | sort -u -t' ' -k1,1 | sort -k2,2 -k1,1
done
