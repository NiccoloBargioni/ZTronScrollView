#!/bin/bash
# The coverage gate again on 017ca6b (wt-c), after the drag-callback check.
S=/private/tmp/claude-501/s/412111794035/scratchpad
until grep -q ALLDONE "$S/logs/chain-t.progress" 2>/dev/null; do sleep 30; done
"$S/covlane-c.sh" c3
echo "cov-c3 done $(date '+%T') $(tail -1 $S/logs/cov-c3.log) $(grep -E '^coverage-uikit:' $S/logs/cov-c3.log | tail -1)" > "$S/logs/chain-c3.progress"
