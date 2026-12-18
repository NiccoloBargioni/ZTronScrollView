#!/bin/bash
# usage: summ.sh <lane log>   per-test results from the full log the filtered log points at
f=$1; full=$(grep -o 'full log: .*' "$f" | tail -1 | sed 's/full log: //')
echo "== $(basename "$f") $(tail -1 "$f")"
[ -f "$full" ] || { echo "no full log"; exit 0; }
p=$(grep -c -E "Test Case .* passed" "$full"); fl=$(grep -c -E "Test Case .* failed" "$full"); sk=$(grep -c -E "Test Case .* skipped" "$full")
echo "passed $p failed $fl skipped $sk; restarts $(grep -c 'Restarting after' "$full")"
grep -E "Test Case .* failed" "$full" | sed -E 's/.*Test Case .-\[[^ ]+ ([^]]+)\]. failed.*/  FAIL \1/' | sort -u
grep -E "Executed [0-9]+ test" "$full" | tail -1
