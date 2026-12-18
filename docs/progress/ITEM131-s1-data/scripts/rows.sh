#!/bin/bash
# usage: rows.sh <lane log>...  the diagonal rows of a verification lane: result and readout per row
for f in "$@"; do
  full=$(grep -o 'full log: .*' "$f" | tail -1 | sed 's/full log: //')
  echo "== $(basename "$f" .log) $(tail -1 "$f" | cut -c1-12)"
  [ -f "$full" ] || { echo "no full log"; continue; }
  grep -E "Test Case .*Diagonal.*(passed|failed)" "$full" | sed -E 's/.*\[ZTronScrollViewDemoUITests\.([A-Za-z]+) ([A-Za-z0-9]+)\]. (passed|failed).*/  \3 \1.\2/'
  grep -E "NESTED diagonal|kind=diag" "$full" | sed -E 's/.*(NESTED diagonal|UICTL wheels topo=pager absorb=. )/  /' | sed -E 's/ pick=.*edits=[0-9.]+//'
done
