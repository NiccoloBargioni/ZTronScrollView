#!/bin/bash
# usage: probe.sh <lane log>  each m130 row: tag topo slider edits y ox and the probe's items (hit view, b0 / m1 own states)
for f in "$@"; do
  full=$(grep -o 'full log: .*' "$f" | tail -1 | sed 's/full log: //')
  echo "== $(basename "$f" .log) passed $(grep -c 'Test Case .* passed' "$full") failed $(grep -c 'Test Case .* failed' "$full")"
  # pair each "UICTL m130" line with the Info line printed just before it
  awk '/UICTL info/ {info=$0} /UICTL m130 tag=[a-zA-Z]/ {sub(/.*UICTL m130 /,""); split($0,a," "); t=info; sub(/.*tr=/,"",t); gsub(/,gc[0-9]:[^,]*|,hc[0-9]:[^,]*|probe[0-9.]*@0,?/,"",t); print "  " a[1], a[2], a[3], a[4], a[5], a[7]; print "      " t}' "$full"
done
