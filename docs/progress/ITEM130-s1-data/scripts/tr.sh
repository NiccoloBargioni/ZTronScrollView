#!/bin/bash
# usage: tr.sh <lane log>  per slider row: the wheels line, then the trace's drag callbacks and touch/slider events only
f=$1; full=$(grep -o 'full log: .*' "$f" | tail -1 | sed 's/full log: //')
echo "== $(basename $f .log) passed $(grep -c 'Test Case .* passed' $full) failed $(grep -c 'Test Case .* failed' $full)"
awk '/UICTL info/ {info=$0} /UICTL wheels/ {w=$0; sub(/.*UICTL wheels /,"",w); t=info; sub(/.*tr=/,"",t); sub(/ xr=.*/,"",t); n=split(t,a,","); out=""; for(i=1;i<=n;i++){ if (a[i] ~ /^(i[BWEDS]|o[BWEDS]|ni[TIDAZ]|no[TIDAZ]|tE|uD|uU|uX|s\+|s-|g0B|g1B|hs:|hi:)/) out=out (out==""?"":",") a[i] } print "  " w; print "      " out}' $full
