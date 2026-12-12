#!/bin/bash
S=/private/tmp/claude-501/s/040398301381/scratchpad/s12; B=/private/tmp/claude-501/s/040398301381/scratchpad/s12/c78bin/d100_cost69_bin
export CFG=$B/cfg-c78-n.txt DDCOST=$S/c78g/dd-d100-cost78-Debug COSTWT=$S/d100-cost78 APPS=$S/c78g/apps
cd $S
$B/costlane3.sh 27p iOS-27-0 iPhone-18-Pro $S/c78out 18 35 18 > $S/c78out/27p2.lane.log 2>&1
FORCEDFLAG=--forced $B/costlane3.sh 27f iOS-27-0 iPhone-18-Pro $S/c78out 0 17 18 > $S/c78out/27f.lane.log 2>&1
FORCEDFLAG=--forced $B/costlane3.sh 27f iOS-27-0 iPhone-18-Pro $S/c78out 18 35 18 > $S/c78out/27f2.lane.log 2>&1
echo CHAINDONE >> $S/c78out/chain.done
